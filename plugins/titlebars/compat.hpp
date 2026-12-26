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
#include <hyprland/src/config/shared/animation/AnimationTree.hpp>
#include <hyprland/src/desktop/rule/windowRule/WindowRuleApplicator.hpp>
#include <hyprland/src/desktop/state/FocusState.hpp>
#include <hyprland/src/desktop/view/WLSurface.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/layout/LayoutManager.hpp>
#include <hyprland/src/layout/supplementary/DragController.hpp>
#include <hyprland/src/layout/target/Target.hpp>
#include <hyprland/src/managers/eventLoop/EventLoopManager.hpp>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/managers/SeatManager.hpp>
#include <hyprland/src/protocols/CursorShape.hpp>
#include <hyprland/src/protocols/ServerDecorationKDE.hpp>
#include <hyprland/src/protocols/XDGDecoration.hpp>
#include <hyprland/src/protocols/XDGShell.hpp>
#include <hyprland/src/protocols/core/Compositor.hpp>
#include <hyprland/src/render/OpenGL.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/render/decorations/IHyprWindowDecoration.hpp>
#include <hyprland/src/render/pass/Pass.hpp>
#include <hyprland/src/render/pass/PassElement.hpp>
#include <hyprland/src/render/pass/SurfacePassElement.hpp>
#include <hyprland/src/xwayland/XSurface.hpp>
#include <hyprland/src/xwayland/XWayland.hpp>

#if DYNO_HYPR >= 56
#include <hyprland/src/pointer/cursor/CursorShapeOverrideController.hpp>
#else
#include <hyprland/src/managers/cursor/CursorShapeOverrideController.hpp>
#endif

#if DYNO_HYPR >= 57
#include <hyprland/src/config/ConfigManager.hpp>
#include <hyprland/src/desktop/view/LayerSurface.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/view/window/WindowMetadata.hpp>
#include <hyprland/src/desktop/view/window/WindowPresentation.hpp>
#include <hyprland/src/desktop/view/window/X11Backend.hpp>
#include <hyprland/src/ipc/s1/S1.hpp>
#include <hyprland/src/ipc/s2/S2.hpp>
#include <hyprland/src/render/decorations/CHyprDropShadowDecoration.hpp>
#include <hyprland/src/render/decorations/CHyprInnerGlowDecoration.hpp>
#include <hyprland/src/render/pass/InnerGlowPassElement.hpp>
#include <hyprland/src/render/pass/ShadowPassElement.hpp>
#include <hyprland/src/render/pass/TransformedWindowPassElement.hpp>
#else
#include <hyprland/src/debug/HyprCtl.hpp>
#include <hyprland/src/desktop/view/Window.hpp>
#include <hyprland/src/managers/EventManager.hpp>
#endif

#if DYNO_HYPR >= 56
#include <hyprland/src/animation/AnimationManager.hpp>
#include <hyprland/src/desktop/state/ViewHitTester.hpp>
#include <hyprland/src/desktop/state/ViewState.hpp>
#include <hyprland/src/desktop/state/WindowState.hpp>
#include <hyprland/src/managers/fullscreen/FullscreenController.hpp>
#else
#include <hyprland/src/managers/animation/AnimationManager.hpp>
#endif

#include <algorithm>
#include <functional>
#include <memory>
#include <string>
#include <unordered_map>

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
    DYNO_EXPOSE(CursorTakenTag, bool, CInputManager, m_cursorImageOverridden)
    DYNO_EXPOSE(ToplevelResourceTag, SP<CXdgToplevel>, CXDGToplevelResource, m_resource)
#if DYNO_HYPR >= 57
    DYNO_EXPOSE(X11SurfaceTag, WP<CXWaylandSurface>, Desktop::View::CX11Backend, m_xwaylandSurface)
    DYNO_EXPOSE(MovesTag, bool, Hyprutils::Animation::CBaseAnimatedVariable, m_bIsBeingAnimated)
    DYNO_EXPOSE(ShadowColoursTag, CAnimatedDecorationGradient, CHyprDropShadowDecoration, m_gradient)
    DYNO_EXPOSE(GlowColoursTag, CAnimatedDecorationGradient, CHyprInnerGlowDecoration, m_gradient)
    // The one of two with this name that fades from one colour to another.
    struct ShadowTag {
        using Type = void (CHyprDropShadowDecoration::*)(CRenderContext&, const CBox&, int, float, int, const Config::CGradientValueData&, const Config::CGradientValueData&, float,
                                                         float, const SWindowRenderPresentation&);
        friend Type memberOf(ShadowTag);
    };
    template struct Expose<ShadowTag, &CHyprDropShadowDecoration::drawShadowInternal>;
#endif
#ifndef NO_XWAYLAND
    struct XcbTag {
        using Type = xcb_connection_t* (CXWM::*)();
        friend Type memberOf(XcbTag);
    };
    template struct Expose<XcbTag, &CXWM::getConnection>;
#endif

    // The elements of a pass are of a private type, so that one is left to the compiler.
    inline auto& elementsOf(CRenderPass& pass);
    template <auto Member>
    struct ExposeElements {
        friend inline auto& elementsOf(CRenderPass& pass) {
            return pass.*Member;
        }
    };
    template struct ExposeElements<&CRenderPass::m_passElements>;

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

    // Takes a decoration off a window that is out of sight or closing (an app in
    // the tray, a terminal behind the app it started). Hyprland 0.55 and 0.56 put
    // that off until the window is seen again; when the plugin is on its way out,
    // the code of the decoration is gone by then, and Hyprland would crash.
    inline void takeOffUnseen(PHLWINDOW w, IHyprWindowDecoration* deco) {
#if DYNO_HYPR < 57
        if (w->m_isMapped && !w->isHidden())
            return;
        g_pDecorationPositioner->uncacheDecoration(deco);
        std::erase(w->m_decosToRemove, deco);
        std::erase_if(w->m_windowDecorations, [deco](const auto& own) { return own.get() == deco; });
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

    // Says when Hyprland wants a cursor of its own, as in a drag, and when that ends.
#if DYNO_HYPR >= 56
    inline auto& cursorOverride() { return Pointer::Cursor::overrideController; }
#else
    inline auto& cursorOverride() { return Cursor::overrideController; }
#endif

    // Whether nothing moves the window over the screen now.
    inline bool atRest(PHLWINDOW w) {
#if DYNO_HYPR >= 56
        const bool MOVES = w->positionAnimation()->isBeingAnimated() || w->sizeAnimation()->isBeingAnimated();
#else
        const bool MOVES = w->m_realPosition->isBeingAnimated() || w->m_realSize->isBeingAnimated();
#endif
        return !MOVES && !(w->m_workspace && w->m_workspace->m_renderOffset->isBeingAnimated());
    }

    // Whether HyprGlass, a plugin of someone else, looks after this window.
    inline bool hasGlass(PHLWINDOW w) {
#if DYNO_HYPR >= 57
        const auto DECORATIONS = w->presentation().decorations();
#else
        const auto& DECORATIONS = w->m_windowDecorations;
#endif
        return std::ranges::any_of(DECORATIONS, [](const auto& one) { return one && one->getDisplayName() == "HyprGlass"; });
    }

    // HyprGlass draws a pane of glass behind a window and turns Hyprland's own
    // blur off there, as `hyprctl setprop` would. The pane ends at the window:
    // what is drawn beside it still needs a blur.
    inline bool glassed(PHLWINDOW w) {
        const auto& NO_BLUR = w->m_ruleApplicator->noBlur();
        return NO_BLUR.hasValue() && NO_BLUR.getPriority() == Desktop::Types::PRIORITY_SET_PROP && NO_BLUR.value() && hasGlass(w);
    }

#if DYNO_HYPR >= 57
    // HyprGlass leaves the pane out only because the window is solid now, and nothing of the glass
    // would show. That comes and goes with the focus, where windows without it are see-through.
    inline bool glassRests(PHLWINDOW w) {
        if (!hasGlass(w) || !w->presentation().opaque() || w->m_ruleApplicator->m_tagKeeper.isTagged("hyprglass_disabled"))
            return false;
        // Asked for each time: the option goes when HyprGlass does.
        const auto ON = Config::mgr()->getConfigValue("plugin:hyprglass:enabled");
        return ON.dataptr && *ON.dataptr && ON.type && *ON.type == typeid(Config::BOOL) && *static_cast<const Config::BOOL*>(*ON.dataptr);
    }
#endif

    // Whether nothing may be blurred behind the window: a rule of the person.
    inline bool noBlur(PHLWINDOW w) {
        auto rule = w->m_ruleApplicator->noBlur();
        if (glassed(w))
            rule.unset(Desktop::Types::PRIORITY_SET_PROP);
        return rule.valueOrDefault();
    }

    // The name HyprGlass gives its pane in the list of what is drawn. It takes them out by this name
    // before its code goes, so what stands in for one has the same name.
    constexpr const char* PASS_GLASS = "CGlassPassElement";

#if DYNO_HYPR >= 57
    // HyprGlass asks Hyprland where the window is each time it draws, and leaves room in its own
    // code for a plugin that answers something else meanwhile. While this lives the window reaches
    // higher up, by its bar. `anew`: it also counts as moving, so HyprGlass looks again at what is
    // behind it, and not at the picture it kept. Nothing hears of either, and both are put back.
    class Taller {
      public:
        Taller(PHLWINDOW w, double by, bool anew) :
            m_window(w), m_position(w->positionAnimation()->value()), m_size(w->sizeAnimation()->value()), m_moves(moves()) {
            w->positionAnimation()->value().y -= by;
            w->sizeAnimation()->value().y += by;
            moves() = m_moves || anew;
        }
        ~Taller() {
            m_window->positionAnimation()->value() = m_position;
            m_window->sizeAnimation()->value()     = m_size;
            moves()                                = m_moves;
        }
        Taller(const Taller&)            = delete;
        Taller& operator=(const Taller&) = delete;

      private:
        bool& moves() const {
            return static_cast<Hyprutils::Animation::CBaseAnimatedVariable&>(*m_window->positionAnimation()).*memberOf(MovesTag{});
        }

        PHLWINDOW m_window;
        Vector2D  m_position, m_size;
        bool      m_moves;
    };

    // A window that wobbles, or leaves a trail, has a list of its own inside the list.
    inline void nested(IPassElement& element, const std::function<void(UP<IPassElement>&)>& look) {
        if (element.type() != EK_TRANSFORMED_WINDOW)
            return;
        if (auto* pass = static_cast<CTransformedWindowPassElement&>(element).m_data.pass.get(); pass) {
            for (auto& entry : elementsOf(*pass))
                look(entry.element);
        }
    }

    // Hyprland blurs behind such a window as a whole, in the shape it bends into. `by`: how much
    // higher that shape is, in pixels of the screen. `wanted`: also if the app itself is solid.
    inline void blurHigher(IPassElement& element, double by, bool wanted) {
        if (element.type() != EK_TRANSFORMED_WINDOW)
            return;
        auto& data = static_cast<CTransformedWindowPassElement&>(element).m_data;
        data.blurBox.y -= by;
        data.blurBox.h += by;
        if (wanted && !data.blur)
            data.blur = data.blurUsesLive = true;
    }

    // As CHyprDropShadowDecoration::render() does it. The window is cut out of its shadow, and only
    // for that it reaches up by its bar: the size of the shadow has the bar in it already.
    inline void drawShadow(CRenderContext& frame, const CShadowPassElement& element, PHLWINDOW w, double by) {
        const auto& DATA    = element.m_data;
        const auto  DECO    = DATA.deco.lock();
        const auto  MONITOR = frame.m_data.pMonitor.lock();
        if (!DECO || !MONITOR)
            return;
        const auto SHADOW = DECO->getRenderData(frame, MONITOR, DATA.a, DATA.presentation);
        if (!SHADOW.valid)
            return;
        g_pHyprOpenGL->scissor(frame, nullptr);
        const auto                       COLOURS = (DECO.get()->*memberOf(ShadowColoursTag{})).renderState();
        const Config::CGradientValueData NONE;
        {
            const Taller MEANWHILE(w, by, false);
            const double SCALE = MONITOR->m_scale;
            (DECO.get()->*memberOf(ShadowTag{}))(frame, SHADOW.fullBox, SHADOW.rounding * SCALE, SHADOW.roundingPower, SHADOW.size * SCALE,
                                                 COLOURS.transitioning ? COLOURS.previous : COLOURS.current, COLOURS.transitioning ? COLOURS.current : NONE,
                                                 COLOURS.transitioning ? COLOURS.progress : 0.F, DATA.a, DATA.presentation);
        }
        DECO->reposition(frame);
    }

    // The glow inside the edge of the window, which is the edge of its bar at the top. Gives the
    // colours it had: Hyprland draws the window anew when they change, and not the bar.
    using GlowColours = CAnimatedDecorationGradient::SRenderState;
    inline std::optional<GlowColours> drawGlow(CRenderContext& frame, UP<IPassElement>& element, PHLWINDOW w, double by) {
        const auto DECO = static_cast<CInnerGlowPassElement*>(element.get())->m_data.deco.lock();
        if (!DECO)
            return {};
        {
            const Taller MEANWHILE(w, by, false);
            DECO->updateWindow(w); // it draws where it saw the window last
            g_pHyprRenderer->draw(frame, element, frame.m_data.damage.copy());
        }
        DECO->updateWindow(w);
        return (DECO.get()->*memberOf(GlowColoursTag{})).renderState();
    }
    inline bool same(const GlowColours& a, const GlowColours& b) {
        return a.current == b.current && a.transitioning == b.transitioning && (!a.transitioning || (a.previous == b.previous && a.progress == b.progress));
    }

    // Calls `then` with the place on the desktop of whatever an app or a panel has just drawn anew,
    // and with the window it is, if it is one. Not for what is out of sight, nor for panels above
    // all windows: those are never behind one.
    class ChangeWatcher {
        static constexpr uint32_t LAYER_TOP = 2; // background, bottom, top, overlay

      public:
        void start(std::function<void(PHLWINDOW, const CBox&)> then) {
            m_then = std::move(then);
            // Popups and what is inside a window come through the first, an X11 window only gets
            // its surface later.
            m_created = Event::bus()->m_events.view.create.listen([this](const PHLVIEW& view) { watch(view ? view->resource() : nullptr); });
            m_opened  = Event::bus()->m_events.window.open.listen([this](PHLWINDOW w) { watch(w ? w->resource() : nullptr); });
            if (PROTO::compositor)
                PROTO::compositor->forEachSurface([this](SP<CWLSurfaceResource> surface) { watch(surface); });
        }

        void stop() {
            m_created.reset();
            m_opened.reset();
            m_watched.clear();
        }

        // Asked first: most of the time nobody wants to know.
        std::function<bool()> m_wanted;

      private:
        struct Watched {
            CHyprSignalListener commit, destroy;
        };

        void watch(SP<CWLSurfaceResource> surface) {
            if (!surface || m_watched.contains(surface.get()))
                return;
            auto& one   = m_watched[surface.get()];
            one.commit  = surface->m_events.commit.listen([this, ref = WP<CWLSurfaceResource>{surface}] { changed(ref.lock()); });
            // Whoever calls these two holds on to them for as long as that takes.
            one.destroy = surface->m_events.destroy.listen([this, key = surface.get()] { m_watched.erase(key); });
        }

        void changed(SP<CWLSurfaceResource> surface) {
            if (!surface || !surface->m_current.updated.bits.damage || !m_wanted || !m_wanted())
                return;
            const auto OURS = Desktop::View::CWLSurface::fromResource(surface);
            const auto VIEW = OURS ? OURS->view() : nullptr;
            if (!VIEW)
                return;
            const auto WINDOW = Desktop::View::CWindow::fromView(VIEW);
            if (WINDOW && (!validMapped(WINDOW) || WINDOW->isHidden() || (WINDOW->m_workspace && !WINDOW->m_workspace->visible())))
                return;
            if (const auto PANEL = Desktop::View::CLayerSurface::fromView(VIEW); PANEL && PANEL->m_layer >= LAYER_TOP)
                return;
            const auto BOX = OURS->getSurfaceBoxGlobal();
            if (!BOX)
                return;
            // Asking takes the changes away, and Hyprland draws only what it finds there. An app that opens its
            // window again on the same surface is heard here first, so they are put back.
            auto&         now    = surface->m_current;
            const CRegion ASKED  = now.damage;
            const CRegion BUFFER = now.bufferDamage;
            CRegion       damage = OURS->computeDamage(BOX);
            now.damage           = ASKED;
            now.bufferDamage     = BUFFER;
            // Hyprland may have used it up already: all of it, then.
            if (damage.empty())
                damage = CRegion(CBox{0, 0, BOX->w, BOX->h});
            m_then(WINDOW, damage.translate(BOX->pos()).getExtents());
        }

        std::function<void(PHLWINDOW, const CBox&)>      m_then;
        CHyprSignalListener                              m_created, m_opened;
        std::unordered_map<CWLSurfaceResource*, Watched> m_watched;
    };
#endif
    // The HyprGlass for 0.55 and 0.56 has not been tried with a bar in its pane: there the bar
    // fills the two corners between them.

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

    // A number that moves as Hyprland's own dimming does, and draws the window
    // again while it does.
    inline void animate(PHLANIMVAR<float>& number, PHLWINDOW w) {
#if DYNO_HYPR >= 56
        auto& manager = Animation::mgr();
#else
        auto& manager = g_pAnimationManager;
#endif
        manager->createAnimation(0.F, number, Config::animationTree()->getAnimationPropertyConfig("fadeDim"), w, AVARDAMAGE_ENTIRE);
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
#define DYNO_FRAME_PASS frame
    inline PHLMONITOR monitorOf(Frame frame) { return frame.m_data.pMonitor.lock(); }
    inline void       addToPass(Frame frame, UP<IPassElement>&& element) { IHyprRenderer::addPassElement(frame, std::move(element)); }
    inline void       clearPass(const char* name) { g_pHyprRenderer->context().m_pass.removeAllOfType(name); }
    inline void       rect(Frame frame, const CBox& box, const CHyprColor& color, const CHyprOpenGLImpl::SRectRenderData& data) { g_pHyprOpenGL->renderRect(frame, box, color, data); }
    inline void       texture(Frame frame, SP<ITexture> tex, const CBox& box, float alpha) { g_pHyprOpenGL->renderTexture(frame, tex, box, {.a = alpha}); }
    // On a turned screen 0.57 draws upright and turns the picture at the end.
    inline void       scissor(Frame frame, const CBox& box) { g_pHyprOpenGL->scissor(frame, box, frame.m_data.transformDamage); }
    inline void       noScissor(Frame frame) { g_pHyprOpenGL->scissor(frame, nullptr); }
    inline SRenderData& renderData(Frame frame) { return frame.m_data; }
    inline bool&      noFeedback(Frame frame) { return frame.m_blockSurfaceFeedback; }
    inline void       draw(Frame frame, WP<IPassElement> element, const CRegion& damage) { g_pHyprRenderer->draw(frame, element, damage); }
    inline void       draw(Frame frame, const CSurfacePassElement::SRenderData& surface, const CRegion& damage) { g_pHyprRenderer->draw(frame, surface, damage); }
    // Hyprland keeps a copy of what was there before the window: any part of the
    // window can be blurred at any time.
    constexpr bool    BLURS_A_COPY = true;
    inline void       blurBehind(Frame, PHLWINDOW, float, float) {}

    // A picture of a window that closes: Hyprland blurs behind it later.
    inline bool       snapshot(Frame frame) { return frame.m_renderingSnapshot; }
    // True when the blur that Hyprland keeps of the wallpaper is used.
    inline bool       blurIsKept(Frame frame, PHLWINDOW w) { return g_pHyprRenderer->shouldUseNewBlurOptimizations(frame, nullptr, w); }
    // How see-through the window itself is, without what an animation adds.
    inline float      ownAlpha(PHLWINDOW w) { return w->m_ruleApplicator->opaque().valueOrDefault() ? 1.F : w->presentation().renderPresentation().alpha; }

    // What is on the screen now, blurred as behind `w`: a texture of the whole
    // screen, right where the damage meets `box`. It ends a stencil test.
    inline SP<ITexture> blurred(Frame frame, PHLWINDOW w, float strength, const CBox& box, int round, float power) {
        if (blurIsKept(frame, w))
            return g_pHyprRenderer->getBlurTexture(frame);
        const CRegion DAMAGE = frame.m_data.damage.copy().intersect(box);
        const auto    BUFFER = g_pHyprRenderer->blurMainFramebuffer(
            frame, strength, DAMAGE,
            {.patternBox = box, .owner = w, .shape = Render::SBlurShape{.box = box, .radius = static_cast<float>(round), .roundingPower = power}});
        return BUFFER ? BUFFER->getTexture() : nullptr;
    }
    inline void showBlurred(Frame frame, SP<ITexture> texture, const CBox& box, float alpha) {
        const CRegion DAMAGE = frame.m_data.damage.copy().intersect(box);
        if (!DAMAGE.empty())
            g_pHyprOpenGL->renderTexture(frame, texture, CBox{{}, texture->m_size}, {.damage = &DAMAGE, .a = alpha, .allowCustomUV = false, .allowDim = false, .noAA = false});
    }
#else
    struct NoFrame {};
    using Frame = NoFrame;
#define DYNO_FRAME_ONLY
#define DYNO_FRAME_AND
#define DYNO_FRAME_END
#define DYNO_FRAME_PASS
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
    inline void scissor(Frame, const CBox& box) { g_pHyprOpenGL->scissor(box, g_pHyprRenderer->m_renderData.transformDamage); }
    inline void noScissor(Frame) { g_pHyprOpenGL->scissor(nullptr); }
    inline SRenderData& renderData(Frame) { return g_pHyprRenderer->m_renderData; }
    inline bool& noFeedback(Frame) { return g_pHyprRenderer->m_bBlockSurfaceFeedback; }
    inline void draw(Frame, WP<IPassElement> element, const CRegion& damage) { g_pHyprRenderer->draw(element, damage); }
    inline void draw(Frame, const CSurfacePassElement::SRenderData& surface, const CRegion& damage) { g_pHyprRenderer->draw(surface, damage); }
    constexpr bool BLURS_A_COPY = false;

    // A picture of a window that closes: Hyprland blurs behind it later.
    inline bool snapshot(Frame) { return g_pHyprRenderer->m_bRenderingSnapshot; }
    // True when the blur that Hyprland keeps of the wallpaper is used.
    inline bool blurIsKept(Frame, PHLWINDOW w) { return g_pHyprRenderer->shouldUseNewBlurOptimizations(nullptr, w); }
    // How see-through the window itself is, without what an animation adds.
    inline float ownAlpha(PHLWINDOW w) { return w->m_ruleApplicator->opaque().valueOrDefault() ? 1.F : w->alphaValue(Desktop::View::WINDOW_ALPHA_ACTIVE); }

    // What is on the screen now, blurred as behind `w`: a texture of the whole
    // screen, right where the damage meets `box`. It ends a stencil test.
    inline SP<ITexture> blurred(Frame frame, PHLWINDOW w, float strength, const CBox& box, int, float) {
        if (blurIsKept(frame, w))
            return monitorOf(frame)->resources()->m_blurFB->getTexture();
        CRegion damage = renderData(frame).damage.copy().intersect(box);
        return g_pHyprRenderer->blurMainFramebuffer(strength, &damage);
    }
    inline void showBlurred(Frame frame, SP<ITexture> texture, const CBox& box, float alpha) {
        CRegion damage = renderData(frame).damage.copy().intersect(box);
        if (damage.empty())
            return;
        g_pHyprRenderer->pushMonitorTransformEnabled(true);
        g_pHyprOpenGL->renderTexture(texture, CBox{{}, monitorOf(frame)->m_transformedSize}, {.damage = &damage, .a = alpha, .allowCustomUV = false, .allowDim = false, .noAA = false});
        g_pHyprRenderer->popMonitorTransformEnabled();
    }
    // Both, inside the damage. `strength` makes the blur wide, `alpha` lets it be seen.
    inline void blurBehind(Frame frame, PHLWINDOW w, float strength, float alpha) {
        const CBox EVERYWHERE = {{}, monitorOf(frame)->m_transformedSize};
        if (const auto BEHIND = blurred(frame, w, strength, EVERYWHERE, 0, 2.F); BEHIND)
            showBlurred(frame, BEHIND, EVERYWHERE, alpha);
    }
#endif

    // Hyprland collects what to draw before it draws. Calls `then` when a window
    // is in the list, to look at each element of it so far, and to put another
    // one on top.
    using EachElement = std::function<void(const std::function<void(UP<IPassElement>&)>&)>;
    using AddElement  = std::function<void(UP<IPassElement>&&)>;
    enum For {
        FOR_SCREEN,
        FOR_FADE,    // a picture of a window that closes
        FOR_SOMEONE, // a screenshot, a window that is shared, an overview
    };
    struct Listed {
        PHLWINDOW   window;
        EachElement each; // everything so far, also below this window
        EachElement own;  // only what this window has added
        AddElement  add;
        For         why = FOR_SCREEN;
    };
    inline void onWindowListed(std::vector<CHyprSignalListener>& listeners, std::function<void(const Listed&)> then) {
        // Where the elements of the window begin.
        struct Begin {
            CRenderPass* pass  = nullptr;
            size_t       count = 0;
        };
        auto begin = std::make_shared<Begin>();
        auto look  = [then, begin](PHLWINDOW window, CRenderPass& pass, bool before, For why) {
            if (before) {
                *begin = {.pass = &pass, .count = elementsOf(pass).size()};
                return;
            }
            const Begin BEGAN = std::exchange(*begin, {});
            if (!window)
                return;
            then({.window = window,
                  .each =
                      [&pass](const std::function<void(UP<IPassElement>&)>& look) {
                          for (auto& entry : elementsOf(pass))
                              look(entry.element);
                      },
                  .own =
                      [&pass, BEGAN](const std::function<void(UP<IPassElement>&)>& look) {
                          auto& all = elementsOf(pass);
                          for (size_t i = BEGAN.pass == &pass ? BEGAN.count : all.size(); i < all.size(); i++)
                              look(all[i].element);
                      },
                  .add = [&pass](UP<IPassElement>&& element) { pass.add(std::move(element)); },
                  .why = why});
        };
#if DYNO_HYPR >= 57
        listeners.push_back(Event::bus()->m_events.render.stage.listen([look](const Event::SRenderStageEvent& event) {
            if ((event.stage != RENDER_PRE_WINDOW && event.stage != RENDER_POST_WINDOW) || !event.context)
                return;
            auto&      context = event.context->get();
            const auto WINDOW  = context.m_data.currentWindow.lock();
            look(WINDOW, IHyprRenderer::currentPass(context), event.stage == RENDER_PRE_WINDOW,
                 context.m_renderingSnapshot                                                         ? FOR_FADE :
                     context.m_renderingCapture || context.m_data.projectionType != RPT_MONITOR ? FOR_SOMEONE :
                                                                                                  FOR_SCREEN);
        }));
#else
        listeners.push_back(Event::bus()->m_events.render.stage.listen([look](eRenderStage stage) {
            if (stage != RENDER_PRE_WINDOW && stage != RENDER_POST_WINDOW)
                return;
#if DYNO_HYPR >= 56
            auto& pass = g_pHyprRenderer->currentPass();
#else
            auto& pass = g_pHyprRenderer->m_renderPass;
#endif
            look(g_pHyprRenderer->m_renderData.currentWindow.lock(), pass, stage == RENDER_PRE_WINDOW, g_pHyprRenderer->m_bRenderingSnapshot ? FOR_FADE : FOR_SCREEN);
        }));
#endif
    }
}
