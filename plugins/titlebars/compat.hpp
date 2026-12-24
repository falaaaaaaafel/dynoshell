// Everything that differs between the Hyprland versions DynoShell supports
// (0.55, 0.56 and 0.57) is in this file, so titlebars.cpp reads the same for all
// of them. build.sh passes DYNO_HYPR: 55, 56 or 57.
#pragma once

#define WLR_USE_UNSTABLE

#ifndef DYNO_HYPR
#error "Build with -DDYNO_HYPR=55, 56 or 57 (build.sh does)."
#endif

#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/Compositor.hpp>
#include <hyprland/src/config/ConfigValue.hpp>
#include <hyprland/src/desktop/rule/windowRule/WindowRuleApplicator.hpp>
#include <hyprland/src/desktop/state/FocusState.hpp>
#include <hyprland/src/desktop/view/WLSurface.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/layout/LayoutManager.hpp>
#include <hyprland/src/layout/supplementary/DragController.hpp>
#include <hyprland/src/layout/target/Target.hpp>
#include <hyprland/src/managers/eventLoop/EventLoopManager.hpp>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/protocols/ServerDecorationKDE.hpp>
#include <hyprland/src/protocols/XDGDecoration.hpp>
#include <hyprland/src/protocols/XDGShell.hpp>
#include <hyprland/src/protocols/core/Compositor.hpp>
#include <hyprland/src/render/OpenGL.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/render/decorations/IHyprWindowDecoration.hpp>
#include <hyprland/src/render/pass/PassElement.hpp>
#include <hyprland/src/xwayland/XSurface.hpp>
#include <hyprland/src/xwayland/XWayland.hpp>

#if DYNO_HYPR >= 57
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/view/window/WindowMetadata.hpp>
#include <hyprland/src/desktop/view/window/WindowPresentation.hpp>
#include <hyprland/src/desktop/view/window/X11Backend.hpp>
#include <hyprland/src/ipc/s1/S1.hpp>
#include <hyprland/src/ipc/s2/S2.hpp>
#else
#include <hyprland/src/debug/HyprCtl.hpp>
#include <hyprland/src/desktop/view/Window.hpp>
#include <hyprland/src/managers/EventManager.hpp>
#endif

#if DYNO_HYPR >= 56
#include <hyprland/src/desktop/state/ViewHitTester.hpp>
#include <hyprland/src/desktop/state/ViewState.hpp>
#include <hyprland/src/desktop/state/WindowState.hpp>
#include <hyprland/src/managers/fullscreen/FullscreenController.hpp>
#endif

#include <functional>
#include <string>

namespace Compat {
    using namespace Render;
    using namespace Render::GL;

    // ---- private members of protocols that have no question to ask -----------
    // An explicit instantiation may name a private member; the friend hands the
    // pointer out. No macro tricks, and a renamed member is an error while
    // building, not a crash while running.
    template <typename Tag, typename Tag::Type Member>
    struct Expose {
        friend typename Tag::Type memberOf(Tag) {
            return Member;
        }
    };
#define DYNO_EXPOSE(tag, type, owner, member)                                                                                                                                      \
    struct tag {                                                                                                                                                                   \
        using Type = type owner::*;                                                                                                                                                \
        friend Type memberOf(tag);                                                                                                                                                 \
    };                                                                                                                                                                             \
    template struct Expose<tag, &owner::member>;

    using XdgDecorations = std::unordered_map<wl_resource*, UP<CXDGDecoration>>;
    using KdeDecorations = std::vector<UP<CServerDecorationKDE>>;
    DYNO_EXPOSE(XdgDecorationsTag, XdgDecorations, CXDGDecorationProtocol, m_decorations)
    DYNO_EXPOSE(KdeDecorationsTag, KdeDecorations, CServerDecorationKDEProtocol, m_decos)
    DYNO_EXPOSE(ToplevelResourceTag, SP<CXdgToplevel>, CXDGToplevelResource, m_resource)
#if DYNO_HYPR >= 57
    DYNO_EXPOSE(X11SurfaceTag, WP<CXWaylandSurface>, Desktop::View::CX11Backend, m_xwaylandSurface)
#endif
#ifndef NO_XWAYLAND
    struct XcbTag {
        using Type = xcb_connection_t* (CXWM::*)();
        friend Type memberOf(XcbTag);
    };
    template struct Expose<XcbTag, &CXWM::getConnection>;
#endif

    // The app's side of a Wayland window; empty for X11.
    inline SP<CXdgToplevel> toplevelOf(PHLWINDOW w) {
        const auto SURFACE  = w->wlSurface() ? w->wlSurface()->resource() : nullptr;
        const auto ROLE     = SURFACE ? dynamicPointerCast<CXDGSurfaceRole>(SURFACE->m_role) : nullptr;
        const auto TOPLEVEL = ROLE && ROLE->m_xdgSurface ? ROLE->m_xdgSurface->m_toplevel.lock() : nullptr;
        return TOPLEVEL ? TOPLEVEL.get()->*memberOf(ToplevelResourceTag{}) : nullptr;
    }

    // Hyprland tells apps that it can maximise a window, not that it can
    // minimise one, and GTK 4 then greys that button out. With DynoShell it can.
    // The protocol wants a configure after it; the next one (each change of the
    // focus sends one) is enough, and an empty one would take an app's focus.
    inline void tellMinimise(PHLWINDOW w, bool can) {
        const auto TOPLEVEL = toplevelOf(w);
        if (!TOPLEVEL || TOPLEVEL->version() < 5)
            return;

        wl_array all;
        wl_array_init(&all);
        for (const uint32_t ONE : {XDG_TOPLEVEL_WM_CAPABILITIES_FULLSCREEN, XDG_TOPLEVEL_WM_CAPABILITIES_MAXIMIZE, XDG_TOPLEVEL_WM_CAPABILITIES_MINIMIZE}) {
            if (ONE != XDG_TOPLEVEL_WM_CAPABILITIES_MINIMIZE || can)
                *static_cast<uint32_t*>(wl_array_add(&all, sizeof(uint32_t))) = ONE;
        }
        TOPLEVEL->sendWmCapabilities(&all);
        wl_array_release(&all);
    }

    // ---- windows -------------------------------------------------------------
    inline std::vector<PHLWINDOW> windows() {
#if DYNO_HYPR >= 56
        return Desktop::windowState()->windows();
#else
        return g_pCompositor->m_windows;
#endif
    }

    inline std::string address(PHLWINDOW w) {
        return std::format("0x{:x}", reinterpret_cast<uintptr_t>(w.get()));
    }

#if DYNO_HYPR >= 57
    inline std::string title(PHLWINDOW w) { return w->metadata().title(); }
    inline std::string windowClass(PHLWINDOW w) { return w->metadata().appID(); }
    inline float       rounding(PHLWINDOW w) { return w->presentation().rounding(); }
    inline float       roundingPower(PHLWINDOW w) { return w->presentation().roundingPower(); }
    inline Vector2D    floatingOffset(PHLWINDOW w) { return w->presentation().floatingOffset(); }
    inline bool        pinned(PHLWINDOW w) { return !!(w->m_state & Desktop::View::WINDOW_STATE_PINNED); }
    inline bool        floating(PHLWINDOW w) { return w->isFloating(); }
    inline bool        noBorder(PHLWINDOW w) { return w->backend().traits().suggestsNoBorder || w->backend().traits().overrideRedirect; }
    inline SP<CXWaylandSurface> x11Surface(PHLWINDOW w) {
        auto* backend = dynamic_cast<Desktop::View::CX11Backend*>(&w->backend());
        return backend ? (backend->*memberOf(X11SurfaceTag{})).lock() : nullptr;
    }
#else
    inline std::string title(PHLWINDOW w) { return w->m_title; }
    inline std::string windowClass(PHLWINDOW w) { return w->m_class; }
    inline float       rounding(PHLWINDOW w) { return w->rounding(); }
    inline float       roundingPower(PHLWINDOW w) { return w->roundingPower(); }
    inline Vector2D    floatingOffset(PHLWINDOW w) { return w->m_floatingOffset; }
    inline bool        pinned(PHLWINDOW w) { return w->m_pinned; }
    inline bool        floating(PHLWINDOW w) { return w->m_isFloating; }
    inline bool        noBorder(PHLWINDOW w) { return w->m_X11DoesntWantBorders || w->isX11OverrideRedirect(); }
    inline SP<CXWaylandSurface> x11Surface(PHLWINDOW w) { return w->m_isX11 ? w->m_xwaylandSurface.lock() : nullptr; }
#endif

    // Calls `then` when the app asks to be minimised: its own yellow button, or
    // a menu of its own. Hyprland gets to know and does nothing with it.
    inline CHyprSignalListener onMinimiseRequest(PHLWINDOW w, std::function<void()> then) {
#if DYNO_HYPR >= 57
        return w->backend().m_events.stateRequest.listen([then](const Desktop::View::SBackendStateRequest& request) {
            if (request.minimized.value_or(false))
                then();
        });
#else
        if (const auto X11 = x11Surface(w); X11) {
            return X11->m_events.stateChanged.listen([then, ref = WP<CXWaylandSurface>{X11}] {
                // Nobody else takes the request away again.
                if (ref && std::exchange(ref->m_state.requestsMinimize, std::nullopt).value_or(false))
                    then();
            });
        }
        const auto SURFACE  = w->m_xdgSurface.lock();
        const auto TOPLEVEL = SURFACE ? SURFACE->m_toplevel.lock() : nullptr;
        if (!TOPLEVEL)
            return nullptr;
        return TOPLEVEL->m_events.stateChanged.listen([then, ref = WP<CXDGToplevelResource>{TOPLEVEL}] {
            if (ref && ref->m_state.requestsMinimize.value_or(false))
                then();
        });
#endif
    }

    // Where the window itself is drawn right now, without its decorations.
    inline CBox box(PHLWINDOW w) {
#if DYNO_HYPR >= 56
        const auto POS  = w->position(Desktop::View::IGeometric::GEOMETRIC_CURRENT);
        const auto SIZE = w->size(Desktop::View::IGeometric::GEOMETRIC_CURRENT);
#else
        const auto POS  = w->m_realPosition->value();
        const auto SIZE = w->m_realSize->value();
#endif
        return {POS.x, POS.y, SIZE.x, SIZE.y};
    }

    inline bool fullscreen(PHLWINDOW w) {
#if DYNO_HYPR >= 56
        return Fullscreen::controller()->isFullscreen(w, Fullscreen::FSMODE_FULLSCREEN);
#else
        return w->isEffectiveInternalFSMode(FSMODE_FULLSCREEN);
#endif
    }

    inline PHLWINDOW windowAt(const Vector2D& pos) {
        constexpr auto PROPS = Desktop::View::ALLOW_FLOATING | Desktop::View::RESERVED_EXTENTS | Desktop::View::INPUT_EXTENTS;
#if DYNO_HYPR >= 56
        return Desktop::viewState()->hitTest().windowAt(pos, PROPS);
#else
        return g_pCompositor->vectorToWindowUnified(pos, PROPS);
#endif
    }

    inline void focusAndRaise(PHLWINDOW w) {
        if (Desktop::focusState()->window() != w)
            Desktop::focusState()->fullWindowFocus(w, Desktop::FOCUS_REASON_CLICK);
        if (!floating(w))
            return;
#if DYNO_HYPR >= 56
        Desktop::windowState()->raise(w);
#else
        g_pCompositor->changeWindowZOrder(w, true);
#endif
    }

    // The window's top edge follows the pointer until the button is let go.
    inline void resizeFromTop(PHLWINDOW w) {
#if DYNO_HYPR >= 56
        g_layoutManager->beginDragTarget(w->layoutTarget(), MBIND_RESIZE, Layout::CORNER_TOP);
#else
        g_layoutManager->beginDragTarget(w->layoutTarget(), MBIND_RESIZE);
#endif
    }

    // ---- Hyprland's sockets --------------------------------------------------
    inline void postEvent(const std::string& name, const std::string& data) {
#if DYNO_HYPR >= 57
        IPC::Socket2::sock()->postEvent({.event = name, .data = data});
#else
        g_pEventManager->postEvent(SHyprIPCEvent{.event = name, .data = data});
#endif
    }

    inline void registerCommand(HANDLE handle, const std::string& name, std::function<std::string(const std::string&)> answer) {
#if DYNO_HYPR >= 57
        HyprlandAPI::registerHyprCtlCommand(handle,
                                            IPC::Socket1::SCommand{.name    = name,
                                                                   .match   = IPC::Socket1::COMMAND_MATCH_PREFIX,
                                                                   .handler = [answer](const IPC::Socket1::SRequest& request) { return IPC::Socket1::SResponse(answer(request.command)); }});
#else
        HyprlandAPI::registerHyprCtlCommand(
            handle, SHyprCtlCommand{.name = name, .exact = false, .fn = [answer](eHyprCtlOutputFormat, std::string request) { return answer(request); }});
#endif
    }

    // ---- drawing -------------------------------------------------------------
#if DYNO_HYPR >= 57
    using Frame = CRenderContext&;
#define DYNO_FRAME_ONLY Render::CRenderContext& frame
#define DYNO_FRAME_AND  Render::CRenderContext& frame,
#define DYNO_FRAME_END  , const Render::SWindowRenderPresentation&
    inline PHLMONITOR monitorOf(Frame frame) { return frame.m_data.pMonitor.lock(); }
    inline void       addToPass(Frame frame, UP<IPassElement>&& element) { IHyprRenderer::addPassElement(frame, std::move(element)); }
    inline void       clearPass(const char* name) { g_pHyprRenderer->context().m_pass.removeAllOfType(name); }
    inline void       rect(Frame frame, const CBox& box, const CHyprColor& color, const CHyprOpenGLImpl::SRectRenderData& data) { g_pHyprOpenGL->renderRect(frame, box, color, data); }
    inline void       texture(Frame frame, SP<ITexture> tex, const CBox& box, float alpha) { g_pHyprOpenGL->renderTexture(frame, tex, box, {.a = alpha}); }
    inline void       scissor(Frame frame, const CBox& box) { g_pHyprOpenGL->scissor(frame, box); }
    inline void       noScissor(Frame frame) { g_pHyprOpenGL->scissor(frame, nullptr); }
#else
    struct NoFrame {};
    using Frame = NoFrame;
#define DYNO_FRAME_ONLY
#define DYNO_FRAME_AND
#define DYNO_FRAME_END
    inline constexpr NoFrame frame;
    inline PHLMONITOR        monitorOf(Frame) { return g_pHyprRenderer->m_renderData.pMonitor.lock(); }
    inline void              addToPass(Frame, UP<IPassElement>&& element) {
#if DYNO_HYPR >= 56
        g_pHyprRenderer->addPassElement(std::move(element));
#else
        g_pHyprRenderer->m_renderPass.add(std::move(element));
#endif
    }
    inline void clearPass(const char* name) { g_pHyprRenderer->m_renderPass.removeAllOfType(name); }
    inline void rect(Frame, const CBox& box, const CHyprColor& color, const CHyprOpenGLImpl::SRectRenderData& data) { g_pHyprOpenGL->renderRect(box, color, data); }
    inline void texture(Frame, SP<ITexture> tex, const CBox& box, float alpha) { g_pHyprOpenGL->renderTexture(tex, box, {.a = alpha}); }
    inline void scissor(Frame, const CBox& box) { g_pHyprOpenGL->scissor(box); }
    inline void noScissor(Frame) { g_pHyprOpenGL->scissor(nullptr); }
#endif
}
