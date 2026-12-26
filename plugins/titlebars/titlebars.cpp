// DynoShell's title bars: a Hyprland plugin that gives every window the same bar
// with a red, a yellow and a green button.
//
// It only draws and reports. What it looks like comes from DynoShell through
//   hyprctl dynotitlebars set <options>      (see options.hpp)
// so a config reload does not lose it, and what the green button opens is drawn
// by DynoShell, which hears about the click as an event on Hyprland's socket:
//   dynotitlebar>>menu,<window>,<x>,<y>      (where the menu should appear)
// Without a set command no window gets a bar.
//
// It also takes some colour out of windows without focus (R77, fade.cpp), which
// Hyprland has no option for. That needs no bars: `set bars=0&fade=40`.
#include "compat.hpp"
#include "fade.hpp"
#include "options.hpp"
#include "paint.hpp"

#include <algorithm>
#include <optional>

#include <dlfcn.h>

#ifndef NO_XWAYLAND
#include <xcb/xcb.h>
#endif

using namespace Compat;
using namespace Titlebars;

namespace {
    constexpr const char* NAME         = "DynoShell title bar";
    constexpr const char* COMMAND      = "dynotitlebars";
    constexpr const char* MENU         = "dynoshell-menu"; // the layer of WindowMenuLayer.qml
    constexpr const char* PASS         = "DynoTitlebar";
    constexpr const char* PASS_WINDOW  = "DynoTitlebarWindow";
    constexpr const char* PASS_FADE    = "DynoFade";
    constexpr const char* PASS_EDGE    = "DynoEdge";
    constexpr int         DRAG_START   = 5;   // logical pixels before a press becomes a drag
    constexpr int         RESIZE_EDGE  = 4;   // the top of the bar resizes the window
    constexpr int         GLASS_REACH  = 60;  // how far around a pane HyprGlass looks, in pixels of the screen

    class CTitlebar;

    void          pointerAgain();
    WP<CTitlebar> barUnder(const Vector2D& at);

    // What the bar is drawn on.
    struct Place {
        bool square  = false; // the window below has no round corners at the top
        bool onGlass = false; // one pane of HyprGlass lies behind both
        bool whole   = false; // they look like one pane: also while a solid window needs no glass
        bool apart   = false; // into a picture of the window alone, which then wobbles
    };

    HANDLE                       g_handle = nullptr;
    bool                         g_on     = false; // DynoShell has said what the bars look like
    bool                         g_leaving = false; // being unloaded: nothing may be left to run later
    Options                      g_options;
    std::vector<WP<CTitlebar>>   g_bars;
    WP<CTitlebar>                g_hovered;
    WP<CTitlebar>                g_menuOf; // its green button asked for the menu
    std::vector<CHyprSignalListener> g_listeners;
#if DYNO_HYPR >= 57
    ChangeWatcher                g_changes;
#endif

    // One press at a time, whichever bar it started on.
    struct {
        WP<CTitlebar> bar;
        Button        button = BUTTON_NONE;
        Vector2D      at;
        bool          dragging = false;
    } g_press;
    struct {
        PHLWINDOWREF window;
        uint32_t     at = 0; // the time the mouse gives, so a busy desktop does not spoil it
    } g_lastClick;

    CHyprColor hyprColor(const Color& c) {
        return CHyprColor(c.r, c.g, c.b, c.a);
    }

    // After what Hyprland is busy with. What still waits when the plugin goes is dropped with it: its code is gone then.
    struct {
        std::vector<std::function<void()>> all;
        uint64_t                           id = 0;
    } g_waiting;

    void later(std::function<void()> action) {
        g_waiting.all.push_back(std::move(action));
        if (g_waiting.all.size() == 1)
            g_waiting.id = g_pEventLoopManager->doLater([] {
                for (const auto& each : std::exchange(g_waiting.all, {}))
                    each();
            });
    }

    void dropWaiting() {
        if (!g_waiting.all.empty())
            g_pEventLoopManager->removeDoLater(g_waiting.id);
        g_waiting.all.clear();
    }

    // Later, because an action may destroy the bar that asked for it.
    void dispatchLater(const std::string& lua) {
        later([lua] { HyprlandAPI::invokeHyprctlCommand("dispatch", lua); });
    }

    std::string luaWindow(PHLWINDOW w) {
        return "window = \"address:" + address(w) + "\"";
    }

    // ---- does this window draw a bar of its own? -----------------------------
#ifndef NO_XWAYLAND
    // An X11 app says so with the Motif hints: flags, functions, decorations, …
    bool x11DrawsItsOwn(SP<CXWaylandSurface> surface) {
        if (!g_pXWayland || !g_pXWayland->m_wm || !HYPRATOMS["_MOTIF_WM_HINTS"])
            return false;
        auto* connection = (g_pXWayland->m_wm.get()->*memberOf(XcbTag{}))();
        if (!connection)
            return false;
        const auto ATOM   = HYPRATOMS["_MOTIF_WM_HINTS"];
        auto*      reply  = xcb_get_property_reply(connection, xcb_get_property(connection, 0, surface->m_xID, ATOM, XCB_ATOM_ANY, 0, 5), nullptr);
        bool       own    = false;
        if (reply && reply->format == 32 && xcb_get_property_value_length(reply) >= 12) {
            const auto*        hints         = static_cast<const uint32_t*>(xcb_get_property_value(reply));
            constexpr uint32_t HAS_DECO_FLAG = 1 << 1;
            own                              = (hints[0] & HAS_DECO_FLAG) && hints[2] == 0;
        }
        free(reply);
        return own;
    }
#endif

    // A Wayland app asks for a bar (or says that it draws its own) through one of
    // two protocols. One that uses neither draws its own: that is the default.
    bool waylandDrawsItsOwn(PHLWINDOW w) {
        const auto SURFACE = w->wlSurface() ? w->wlSurface()->resource() : nullptr;
        if (!SURFACE)
            return true;

        if (const auto TOPLEVEL = toplevelOf(w); TOPLEVEL && PROTO::xdgDecoration) {
            auto& all = PROTO::xdgDecoration.get()->*memberOf(XdgDecorationsTag{});
            if (const auto FOUND = all.find(TOPLEVEL->resource()); FOUND != all.end())
                return FOUND->second->mostRecentlyRequested == ZXDG_TOPLEVEL_DECORATION_V1_MODE_CLIENT_SIDE;
        }

        if (PROTO::serverDecorationKDE) {
            for (const auto& deco : PROTO::serverDecorationKDE.get()->*memberOf(KdeDecorationsTag{})) {
                if (deco->m_surf == SURFACE)
                    return deco->m_mostRecentlyRequested != ORG_KDE_KWIN_SERVER_DECORATION_MODE_SERVER;
            }
        }
        return true;
    }

    // ---- one bar -------------------------------------------------------------
    class CTitlebar : public IHyprWindowDecoration {
      public:
        CTitlebar(PHLWINDOW window) : IHyprWindowDecoration(window), m_window(window) {
            decide();
        }

        virtual ~CTitlebar() {
            std::erase_if(g_bars, [this](const auto& other) { return other.expired() || other.get() == this; });
        }

        SDecorationPositioningInfo getPositioningInfo() override {
            SDecorationPositioningInfo info;
            info.policy   = DECORATION_POSITION_STICKY;
            info.edges    = DECORATION_EDGE_TOP;
            info.priority = 10005; // nearer to the window than its border (10000), so the border goes around both
            info.reserved = true;
            if (m_shown)
                info.desiredExtents = {Vector2D(0.0, sc<double>(g_options.height)), Vector2D(0.0, 0.0)};
            return info;
        }

        void onPositioningReply(const SDecorationPositioningReply& reply) override {
            m_assigned = reply.assignedGeometry;
        }

        eDecorationType getDecorationType() override {
            return DECORATION_CUSTOM;
        }

        eDecorationLayer getDecorationLayer() override {
            return DECORATION_LAYER_UNDER;
        }

        uint64_t getDecorationFlags() override {
            return DECORATION_PART_OF_MAIN_WINDOW | (m_shown ? DECORATION_ALLOWS_MOUSE_INPUT : 0);
        }

        std::string getDisplayName() override {
            return NAME;
        }

        // Hyprland calls this often (moves, sizes, focus): a good moment to see
        // whether the app changed its mind about drawing its own bar.
        void updateWindow(PHLWINDOW) override {
            aim(Desktop::focusState()->window());
            const bool WAS = m_shown;
            decide();
            if (WAS == m_shown || g_leaving)
                return;
            m_shown = WAS; // not in the middle of Hyprland's own update
            later([self = m_self] {
                if (self)
                    self->refresh();
            });
        }

        void damageEntire() override {
            if (m_shown)
                g_pHyprRenderer->damageBox(onScreen().expand(1));
        }

        void draw(DYNO_FRAME_AND PHLMONITOR, const float& alpha DYNO_FRAME_END) override;

        bool onInputOnDeco(const eInputType type, const Vector2D& at, std::any data) override {
            if (type != INPUT_TYPE_BUTTON || !m_shown || !valid(m_window))
                return false;
            const auto EVENT = std::any_cast<IPointer::SButtonEvent>(data);
            if (EVENT.state != WL_POINTER_BUTTON_STATE_PRESSED)
                return true; // the listener below has dealt with it
            press(EVENT, at);
            return true;
        }

        void     render(Frame frame, float alpha, const Place& place);

        // One pane of HyprGlass lies under the bar and the window now, or no more.
        void onGlass(bool is, bool whole) {
            if (m_onGlass == is && m_whole == whole)
                return;
            m_onGlass = is;
            m_whole   = whole;
            m_stale   = false;
            damageEntire();
        }

#if DYNO_HYPR >= 57
        // The glow was drawn with these colours, on the window and as much of the bar as was drawn.
        void glowed(std::optional<GlowColours> colours) {
            if (!colours || (m_glow && same(*m_glow, *colours)))
                return;
            m_glow = std::move(colours);
            damageEntire();
        }
#endif

        // Something changed at `changed`. HyprGlass notices that itself around the window. It does
        // not know that the pane goes on behind the bar, and looks around that one too.
        void changedBehind(PHLWINDOW which, const CBox& changed) {
            if (!m_onGlass || !m_shown || !validMapped(m_window) || m_window == which)
                return;
            const auto   WINDOW  = m_window.lock();
            const auto   MONITOR = WINDOW->m_monitor.lock();
            const double REACH   = GLASS_REACH / (MONITOR ? MONITOR->m_scale : 1.0);
            const CBox   BAR     = onScreen();
            const CBox   PANE    = {BAR.x, BAR.y, BAR.w, BAR.h + box(WINDOW).h};
            const CBox   KNOWN   = {BAR.x, BAR.y + BAR.h, PANE.w, PANE.h - BAR.h};
            if (PANE.copy().expand(REACH).overlaps(changed) && !KNOWN.copy().expand(REACH).overlaps(changed))
                m_stale = true;
        }

        // Works out again whether this window has a bar, and gives it its room.
        void refresh() {
            if (!validMapped(m_window))
                return;
            damageEntire();
            decide();
            tag();
            aim(Desktop::focusState()->window());
            m_buttonsKey.reset();
            m_titleKey.reset();
            g_pDecorationPositioner->repositionDeco(this);
            damageEntire();
        }

        // The bar in the global layout, with what an animation adds.
        CBox onScreen() const {
            if (!validMapped(m_window))
                return {};
            const auto WINDOW = m_window.lock();
            CBox       box    = m_assigned;
            box.translate(g_pDecorationPositioner->getEdgeDefinedPoint(DECORATION_EDGE_TOP, m_window)).translate(floatingOffset(WINDOW));
            if (WINDOW->m_workspace && !pinned(WINDOW))
                box.translate(WINDOW->m_workspace->m_renderOffset->value());
            return box;
        }

        // Whatever makes the bar see-through, its colour or the opacity of the
        // window: what shows through is blurred where it is behind the window too.
        bool blurs(Frame frame, float alpha) const {
            return barColor().a * alpha < 1 && mayBlur(frame);
        }

        // A pane of HyprGlass has four round corners. The app below a bar has
        // none at the top, so there the desktop would show through it as it is:
        // the bar goes on behind these two.
        bool blursCorners(Frame frame, bool square) const {
            return square && mayBlur(frame) && glassed(m_window.lock());
        }

        bool mayBlur() const {
            static auto BLUR = CConfigValue<Config::INTEGER>("decoration:blur:enabled");
            return *BLUR && validMapped(m_window) && !noBlur(m_window.lock());
        }
        bool mayBlur(Frame frame) const {
            return mayBlur() && !snapshot(frame);
        }
        // Whatever the opacity of the window.
        bool alwaysBlurs() const {
            return barColor().a < 1 && mayBlur();
        }

        // How much colour the window should lose now. A fullscreen window keeps
        // its own: that is a film or a game, perhaps on another screen. So does
        // one with the rule against dimming.
        void aim(PHLWINDOW focus) {
            if (!m_faded || !validMapped(m_window))
                return;
            const auto  WINDOW = m_window.lock();
            const bool  KEEPS  = WINDOW == focus || g_leaving || fullscreen(WINDOW) || WINDOW->m_ruleApplicator->noDim().valueOrDefault();
            const float GOAL   = KEEPS ? 0.F : g_options.fade / 100.F;
            if (m_faded->goal() != GOAL)
                *m_faded = GOAL;
        }

        float faded() const {
            return m_faded ? m_faded->value() : 0.F;
        }

        // A tag on the window says that there is a bar above it and how high it
        // is, so that DynoShell leaves room for it when it places the window.
        void tag() {
            if (!valid(m_window))
                return;
            const std::string TAG = m_shown ? std::format("dynoshell-bar-{}", std::lround(g_options.height)) : "";
            if (TAG == m_tag)
                return;
            auto& keeper = m_window->m_ruleApplicator->m_tagKeeper;
            if (!m_tag.empty())
                keeper.applyTag("-" + m_tag);
            if (!TAG.empty())
                keeper.applyTag("+" + TAG);
            m_tag = TAG;
        }

        void hover(bool on, const Vector2D& at) {
            if (!validMapped(m_window))
                return;
            const auto BOX     = onScreen();
            const bool BUTTONS = on && buttonAt(g_options, shape(BOX), at.x - BOX.x, at.y - BOX.y) != BUTTON_NONE;
            if (BUTTONS == m_buttonsHovered)
                return;
            m_buttonsHovered = BUTTONS;
            damageButtons();
        }

        // Its menu is open: the buttons look as they did when that was asked for, wherever the pointer goes.
        void hold(bool on) {
            if (on == m_held)
                return;
            m_held = on;
            damageButtons();
        }

        bool held() const { return m_held; }

        void damageButtons() {
            if (!validMapped(m_window))
                return;
            const auto BOX = onScreen();
            g_pHyprRenderer->damageBox(CBox{BOX.x + buttonsLeft(g_options, shape(BOX)) - 2, BOX.y, g_options.buttonsWidth() + 4.0, BOX.h});
        }

        void release(const Vector2D& at) {
            const auto WINDOW = m_window.lock();
            const auto BUTTON = g_press.button;
            if (BUTTON == BUTTON_NONE || !validMapped(WINDOW))
                return;
            const auto BOX = onScreen();
            // As everywhere: leaving the button before letting go changes your mind.
            if (buttonAt(g_options, shape(BOX), at.x - BOX.x, at.y - BOX.y) != BUTTON)
                return;

            switch (BUTTON) {
                case BUTTON_CLOSE: dispatchLater("hl.dsp.window.close({ " + luaWindow(WINDOW) + " })"); break;
                case BUTTON_MINIMISE: minimise(); break;
                default:
                    g_menuOf = m_self;
                    openMenu(BOX.x + buttonsLeft(g_options, shape(BOX)) + 2 * (g_options.button + g_options.gap) + g_options.button / 2.0, BOX.y + BOX.h);
                    break;
            }
        }

        // The app asks for it itself. Only while its window has the focus, as after
        // a click on its button: games also ask when they lose it.
        void minimiseAsAsked() {
            const auto WINDOW = m_window.lock();
            if (g_on && validMapped(WINDOW) && focused() && !fullscreen(WINDOW))
                minimise();
        }

        WP<CTitlebar>       m_self;
        PHLWINDOWREF        m_window;
        bool                m_shown = false;
        bool                m_onGlass = false; // as onGlass() was told last
        bool                m_whole   = false; // the same
        bool                m_stale   = false; // HyprGlass has to look at the desktop again
#if DYNO_HYPR >= 57
        std::optional<GlowColours> m_glow;
#endif
        PHLANIMVAR<float>   m_faded;
        CHyprSignalListener m_asksToMinimise;

      private:
        const Palette& palette() const {
            return g_options.paletteFor(m_app ? &*m_app : nullptr);
        }

        Bar shape(const CBox& box) const {
            return {.width = box.w, .rounding = rounding(m_window.lock())};
        }

        bool focused() const {
            return Desktop::focusState()->window() == m_window.lock();
        }

        const Color& barColor() const {
            return focused() ? palette().bar : palette().barIdle;
        }

        void decide() {
            m_shown = false;
            if (!g_on || !valid(m_window))
                return;
            const auto WINDOW = m_window.lock();
            const auto APP    = g_options.appFor(windowClass(WINDOW));
            m_app             = APP ? std::optional<App>(*APP) : std::nullopt;
            const auto SHOW   = APP ? APP->show : SHOW_AUTO;

            if (SHOW == SHOW_NEVER || noBorder(WINDOW) || fullscreen(WINDOW) || !WINDOW->m_ruleApplicator->decorate().valueOrDefault())
                return;
            if (g_options.floatingOnly && !floating(WINDOW) && SHOW != SHOW_ALWAYS)
                return;
            m_shown = SHOW == SHOW_ALWAYS || !drawsItsOwn(WINDOW);
        }

        bool drawsItsOwn(PHLWINDOW w) {
#ifndef NO_XWAYLAND
            if (const auto X11 = x11Surface(w); X11) {
                // Asked once: the question goes to Xwayland and back.
                if (!m_x11DrawsItsOwn)
                    m_x11DrawsItsOwn = x11DrawsItsOwn(X11);
                return *m_x11DrawsItsOwn;
            }
#endif
            return waylandDrawsItsOwn(w);
        }

        void minimise() {
            dispatchLater("hl.dsp.window.move({ workspace = \"" + g_options.hidden + "\", follow = false, " + luaWindow(m_window.lock()) + " })");
        }

        void openMenu(double x, double y) {
            postEvent("dynotitlebar", std::format("menu,{},{},{}", address(m_window.lock()), std::lround(x), std::lround(y)));
        }

        void press(const IPointer::SButtonEvent& event, const Vector2D& at) {
            const auto WINDOW = m_window.lock();
            const auto BOX    = onScreen();
            const auto LOCAL  = at - Vector2D{BOX.x, BOX.y};
            const auto ON     = buttonAt(g_options, shape(BOX), LOCAL.x, LOCAL.y);

            focusAndRaise(WINDOW);

            if (event.button == BTN_RIGHT) {
                g_menuOf.reset();
                openMenu(at.x, std::max(at.y, BOX.y + BOX.h));
                return;
            }
            if (event.button != BTN_LEFT)
                return;

            static auto RESIZE = CConfigValue<Config::INTEGER>("general:resize_on_border");
            if (ON == BUTTON_NONE && *RESIZE && LOCAL.y < RESIZE_EDGE) {
                g_press = {.bar = m_self, .at = at, .dragging = true};
                resizeFromTop(WINDOW);
                return;
            }

            if (ON == BUTTON_NONE && g_lastClick.window == m_window && event.timeMs - g_lastClick.at < sc<uint32_t>(g_options.doubleTime)) {
                g_lastClick = {};
                g_press     = {};
                if (g_options.doubleClick == DOUBLE_MAXIMISE)
                    dispatchLater("hl.dsp.window.fullscreen({ mode = \"maximized\", " + luaWindow(WINDOW) + " })");
                else if (g_options.doubleClick == DOUBLE_MINIMISE)
                    minimise();
                return;
            }
            g_lastClick = ON == BUTTON_NONE ? decltype(g_lastClick){.window = m_window, .at = event.timeMs} : decltype(g_lastClick){};
            g_press     = {.bar = m_self, .button = ON, .at = at};
            if (ON != BUTTON_NONE)
                damageButtons();
        }

        CBox                m_assigned;
        std::string         m_tag;
        bool                m_buttonsHovered = false;
        bool                m_held           = false;
        bool                m_belowPointer   = false;
        std::optional<App>  m_app;
        std::optional<bool> m_x11DrawsItsOwn;

        // What the two textures were painted from.
        struct ButtonsKey {
            ButtonState state;
            double      scale = 0;
            bool        operator==(const ButtonsKey&) const = default;
        };
        struct TitleKey {
            std::string text;
            Color       color;
            double      scale = 0;
            bool        operator==(const TitleKey&) const = default;
        };
        std::optional<ButtonsKey> m_buttonsKey;
        std::optional<TitleKey>   m_titleKey;
        int                       m_titleRoom = 0;
        bool                      m_titleCut  = false;
        SP<ITexture>              m_buttons;
        SP<ITexture>              m_title;
    };

    // Drawn moved or scaled, as an overview of all workspaces does: the areas
    // below are then in the wrong place.
    bool zoomed(Frame frame) {
        const auto& CHANGE = renderData(frame).renderModif;
        return CHANGE.enabled && !CHANGE.modifs.empty();
    }
    // Only moved: a window that wobbles is drawn into a picture of its own first.
    bool moved(Frame frame) {
        const auto& CHANGE = renderData(frame).renderModif;
        return CHANGE.enabled && std::ranges::all_of(CHANGE.modifs, [](const auto& one) { return one.first == SRenderModifData::RMOD_TYPE_TRANSLATE; });
    }

    // ---- a shape in the stencil ----------------------------------------------
    // What is drawn between these two is not seen, only marked.
    void markBegin() {
        // Hyprland may leave the stencil mask at 0 after a blur.
        glStencilMask(0xFF);
        glClearStencil(0);
        glClear(GL_STENCIL_BUFFER_BIT);
        g_pHyprOpenGL->setCapStatus(GL_STENCIL_TEST, true);
        glStencilFunc(GL_ALWAYS, 1, 0xFF);
        glStencilOp(GL_KEEP, GL_KEEP, GL_REPLACE);
        glColorMask(GL_FALSE, GL_FALSE, GL_FALSE, GL_FALSE);
    }

    // What follows shows on the marked pixels (GL_EQUAL) or on the others (GL_NOTEQUAL).
    void markEnd(GLenum shows) {
        glColorMask(GL_TRUE, GL_TRUE, GL_TRUE, GL_TRUE);
        glStencilFunc(shows, 1, 0xFF);
        glStencilOp(GL_KEEP, GL_KEEP, GL_KEEP);
    }

    void markForget() {
        g_pHyprOpenGL->setCapStatus(GL_STENCIL_TEST, false);
        glClear(GL_STENCIL_BUFFER_BIT);
        glStencilFunc(GL_ALWAYS, 1, 0xFF);
    }

    class CTitlebarPass : public IPassElement {
      public:
        CTitlebarPass(WP<CTitlebar> bar, float alpha) : m_bar(bar), m_alpha(alpha) {}
        virtual ~CTitlebarPass() = default;

        std::vector<UP<IPassElement>> draw(DYNO_FRAME_ONLY) override {
            if (m_bar)
                m_bar->render(frame, m_alpha, {.square = m_place.square && (!zoomed(frame) || moved(frame)), .onGlass = m_place.onGlass, .whole = m_place.whole, .apart = m_place.apart});
            return {};
        }
        bool needsLiveBlur(DYNO_FRAME_ONLY) override {
            return blurs(DYNO_FRAME_PASS) && !blurIsKept(frame, m_bar->m_window.lock());
        }
        bool needsPrecomputeBlur(DYNO_FRAME_ONLY) override {
            return blurs(DYNO_FRAME_PASS) && blurIsKept(frame, m_bar->m_window.lock());
        }
        std::optional<CBox> boundingBox(DYNO_FRAME_ONLY) override {
            // Bigger than the bar: it also fills the corners of the window below.
            return m_bar ? m_bar->onScreen().translate(-monitorOf(frame)->m_position).expand(10) : CBox{};
        }
        const char* passName() override {
            return PASS;
        }
        ePassElementType type() override {
            return EK_CUSTOM;
        }

        WP<CTitlebar> m_bar;
        Place         m_place;

      private:
        // On the last two someone else does that.
        bool blurs(DYNO_FRAME_ONLY) {
            return m_bar && !m_place.onGlass && !m_place.apart && (m_bar->blurs(frame, m_alpha) || m_bar->blursCorners(frame, m_place.square));
        }

        float m_alpha = 1;
    };

    // Hyprland rounds all four corners of what an app draws. Below a bar the
    // upper two are in the middle of the window, where a round corner cuts off a
    // piece of the app (its first menu, the first letter of a terminal). This
    // takes the place of such an element: everything as Hyprland does it, but
    // these two corners without the rounding.
    class CSquareTopPass : public IPassElement {
      public:
        CSquareTopPass(UP<IPassElement>&& original) : m_original(std::move(original)) {}
        virtual ~CSquareTopPass() = default;

        static bool fits(CSurfacePassElement& surface, PHLWINDOW window) {
            const auto& DATA = surface.m_data;
            if (DATA.pWindow != window || DATA.popup || DATA.dontRound || DATA.rounding <= 0 || !DATA.surface || !DATA.texture || !DATA.pMonitor)
                return false;
            // An app that says itself where it can be seen is left as it is.
            if (const auto VIEW = Desktop::View::CWLSurface::fromResource(DATA.surface); VIEW && !VIEW->m_visibleRegion.empty())
                return false;
            // Only what begins right below the bar, and is high enough to have a middle.
            const auto BOX = surface.getTexBox();
            return std::abs(BOX.y - (DATA.pos.y - DATA.pMonitor->m_position.y)) < 1 && BOX.h * DATA.pMonitor->m_scale >= 2 * DATA.rounding;
        }

        std::vector<UP<IPassElement>> draw(DYNO_FRAME_ONLY) override {
            auto&         state  = renderData(frame);
            const CRegion DAMAGE = state.damage.copy();
            const auto&   DATA   = surface().m_data;

            CBox box = surface().getTexBox();
            box.scale(DATA.pMonitor->m_scale).round();
            const double              SIZE  = DATA.rounding;
            const std::array<CBox, 2> BOXES = {CBox{box.x, box.y, SIZE, SIZE}, CBox{box.x + box.w - SIZE, box.y, SIZE, SIZE}};
            CRegion                   corners;
            for (CBox one : BOXES) {
                if (zoomed(frame))
                    state.renderModif.applyToBox(one);
                corners.add(one);
            }
            corners.intersect(DAMAGE);

            if (corners.empty() || (zoomed(frame) && !moved(frame))) {
                Compat::draw(frame, m_original, DAMAGE);
                return {};
            }

            auto part      = DATA;
            part.dontRound = true;
            if (!BLURS_A_COPY && part.blur) {
                // Before anything of the window is there, or it would be blurred too.
                state.damage = corners;
                blur(frame);
                part.blur = false;
            }

            state.damage = DAMAGE.copy().subtract(corners);
            if (!state.damage.empty())
                Compat::draw(frame, m_original, state.damage.copy());

            // The app has heard about this frame already.
            const bool WAS = std::exchange(noFeedback(frame), true);
            state.damage   = corners;
            Compat::draw(frame, part, corners);
            noFeedback(frame) = WAS;
            state.damage      = DAMAGE;
            return {};
        }

        bool needsLiveBlur(DYNO_FRAME_ONLY) override {
            return m_original->needsLiveBlur(DYNO_FRAME_PASS);
        }
        bool needsPrecomputeBlur(DYNO_FRAME_ONLY) override {
            return m_original->needsPrecomputeBlur(DYNO_FRAME_PASS);
        }
        void discard(DYNO_FRAME_ONLY) override {
            m_original->discard(DYNO_FRAME_PASS);
        }
        bool undiscardable(DYNO_FRAME_ONLY) override {
            return m_original->undiscardable(DYNO_FRAME_PASS);
        }
        bool disableSimplification(DYNO_FRAME_ONLY) override {
            return m_original->disableSimplification(DYNO_FRAME_PASS);
        }
        std::optional<CBox> boundingBox(DYNO_FRAME_ONLY) override {
            return m_original->boundingBox(DYNO_FRAME_PASS);
        }
        CRegion opaqueRegion(DYNO_FRAME_ONLY) override {
            return m_original->opaqueRegion(DYNO_FRAME_PASS);
        }
        const char* passName() override {
            return PASS_WINDOW;
        }
        ePassElementType type() override {
            return EK_CUSTOM;
        }

      private:
        CSurfacePassElement& surface() {
            return *static_cast<CSurfacePassElement*>(m_original.get());
        }

        // The numbers are those of Hyprland's own drawSurface.
        void blur(Frame frame) {
            static auto IGNORE_OPACITY = CConfigValue<Config::INTEGER>("decoration:blur:ignore_opacity");
            const auto& DATA           = surface().m_data;
            const auto  VIEW           = Desktop::View::CWLSurface::fromResource(DATA.surface);
            const float ALPHA          = DATA.alpha * DATA.fadeAlpha * (VIEW ? VIEW->m_alphaModifier : 1.F);
            const float OVERALL        = VIEW ? VIEW->m_overallOpacity : 1.F;
            if (DATA.surfaceCounter == 0 && (!DATA.texture->m_opaque || ALPHA < 1 || OVERALL < 1))
                blurBehind(frame, DATA.pWindow, ALPHA, (*IGNORE_OPACITY ? DATA.fadeAlpha : ALPHA * DATA.fadeAlpha) * OVERALL);
        }

        UP<IPassElement> m_original;
    };

#if DYNO_HYPR >= 57
    // The pane of HyprGlass behind a window with a bar: drawn by HyprGlass as always, only that
    // the window reaches up to the top of its bar meanwhile. So both are on one pane, with round
    // corners and a rim where the window ends for a person.
    class COnePanePass : public IPassElement {
        bool stale() const {
            return m_bar && m_bar->m_stale;
        }

        auto tall(auto&& ask) {
            const auto WINDOW = m_bar && m_bar->m_shown ? m_bar->m_window.lock() : nullptr;
            if (!validMapped(WINDOW))
                return ask();
            const Taller MEANWHILE(WINDOW, m_bar->onScreen().h, stale());
            return ask();
        }

      public:
        COnePanePass(UP<IPassElement>&& original, WP<CTitlebar> bar) : m_original(std::move(original)), m_bar(bar) {}
        virtual ~COnePanePass() = default;

        std::vector<UP<IPassElement>> draw(DYNO_FRAME_ONLY) override {
            // All it looks at has to be drawn anew, or HyprGlass keeps the old picture and asks for the rest.
            const bool LOOKS = stale() && covered(frame);
            auto       more  = tall([&] { return m_original->draw(DYNO_FRAME_PASS); });
            if (LOOKS)
                m_bar->m_stale = false;
            return more;
        }
        bool needsLiveBlur(DYNO_FRAME_ONLY) override {
            return tall([&] { return m_original->needsLiveBlur(DYNO_FRAME_PASS); });
        }
        bool needsPrecomputeBlur(DYNO_FRAME_ONLY) override {
            return tall([&] { return m_original->needsPrecomputeBlur(DYNO_FRAME_PASS); });
        }
        void discard(DYNO_FRAME_ONLY) override {
            m_original->discard(DYNO_FRAME_PASS);
        }
        bool undiscardable(DYNO_FRAME_ONLY) override {
            return m_original->undiscardable(DYNO_FRAME_PASS);
        }
        bool disableSimplification(DYNO_FRAME_ONLY) override {
            return m_original->disableSimplification(DYNO_FRAME_PASS);
        }
        bool requiresFullDamage(DYNO_FRAME_ONLY) override {
            return m_original->requiresFullDamage(DYNO_FRAME_PASS);
        }
        std::optional<CBox> boundingBox(DYNO_FRAME_ONLY) override {
            return tall([&] { return m_original->boundingBox(DYNO_FRAME_PASS); });
        }
        CRegion opaqueRegion(DYNO_FRAME_ONLY) override {
            return tall([&] { return m_original->opaqueRegion(DYNO_FRAME_PASS); });
        }
        const char* passName() override {
            return PASS_GLASS;
        }
        ePassElementType type() override {
            return EK_CUSTOM;
        }

      private:
        bool covered(Frame frame) {
            const auto MONITOR = monitorOf(frame);
            auto       box     = boundingBox(frame);
            if (!MONITOR || !box)
                return false;
            const CBox SCREEN = {{}, MONITOR->m_transformedSize};
            return CRegion(box->scale(MONITOR->m_scale).round().intersection(SCREEN)).subtract(renderData(frame).damage).empty();
        }

        UP<IPassElement> m_original;
        WP<CTitlebar>    m_bar;
    };
#endif

#if DYNO_HYPR >= 57
    // The shadow of a window on one pane, or the glow inside its edge: around the bar too.
    class COnePaneEdgePass : public IPassElement {
      public:
        COnePaneEdgePass(UP<IPassElement>&& original, WP<CTitlebar> bar) : m_original(std::move(original)), m_bar(bar) {}
        virtual ~COnePaneEdgePass() = default;

        static bool fits(IPassElement& element) {
            return element.type() == EK_SHADOW || element.type() == EK_INNER_GLOW;
        }

        std::vector<UP<IPassElement>> draw(DYNO_FRAME_ONLY) override {
            const auto WINDOW = m_bar && m_bar->m_shown ? m_bar->m_window.lock() : nullptr;
            if (!validMapped(WINDOW))
                Compat::draw(frame, m_original, renderData(frame).damage.copy());
            else if (m_original->type() == EK_SHADOW)
                drawShadow(frame, *static_cast<CShadowPassElement*>(m_original.get()), WINDOW, m_bar->onScreen().h);
            else
                m_bar->glowed(drawGlow(frame, m_original, WINDOW, m_bar->onScreen().h));
            return {};
        }
        bool needsLiveBlur(DYNO_FRAME_ONLY) override {
            return m_original->needsLiveBlur(DYNO_FRAME_PASS);
        }
        bool needsPrecomputeBlur(DYNO_FRAME_ONLY) override {
            return m_original->needsPrecomputeBlur(DYNO_FRAME_PASS);
        }
        const char* passName() override {
            return PASS_EDGE;
        }
        ePassElementType type() override {
            return EK_CUSTOM;
        }

      private:
        UP<IPassElement> m_original;
        WP<CTitlebar>    m_bar;
    };
#endif

    // Lies on a window without focus, in its shape, and takes colour out of
    // everything below: the window, its bar, and what shows through them.
    class CFadePass : public IPassElement {
      public:
        // `box`: on its screen, in logical pixels. `rounding`: in those of the screen.
        CFadePass(PHLWINDOW window, const CBox& box, int rounding, float power, float strength) :
            m_window(window), m_box(box), m_rounding(rounding), m_power(power), m_strength(strength) {}
        virtual ~CFadePass() = default;

        std::vector<UP<IPassElement>> draw(DYNO_FRAME_ONLY) override {
            const auto MONITOR = monitorOf(frame);
            if (!MONITOR)
                return {};

            CBox box = m_box;
            box.scale(MONITOR->m_scale).round();
            const CBox SCREEN = {{}, MONITOR->m_transformedSize};
            // Only what is drawn in this frame: the rest has lost its colour before.
            CRegion    area   = renderData(frame).damage.copy().intersect(zoomed(frame) ? SCREEN : box);
            if (area.empty() || box.w < 1 || box.h < 1)
                return {};
            const CBox AREA = area.getExtents();

            scissor(frame, AREA);
            markBegin();
            // Marks what it covers of the damage and nothing else.
            rect(frame, box, CHyprColor(0, 0, 0, 0), {.round = m_rounding, .roundingPower = m_power});
            markEnd(GL_EQUAL);
            scissor(frame, AREA);
            fadeColours(m_strength);
            markForget();
            noScissor(frame);
            return {};
        }
        bool needsLiveBlur(DYNO_FRAME_ONLY) override {
            return false;
        }
        bool needsPrecomputeBlur(DYNO_FRAME_ONLY) override {
            return false;
        }
        std::optional<CBox> boundingBox(DYNO_FRAME_ONLY) override {
            return m_box.copy().expand(1);
        }
        const char* passName() override {
            return PASS_FADE;
        }
        ePassElementType type() override {
            return EK_CUSTOM;
        }

        PHLWINDOWREF m_window;

      private:
        CBox  m_box;
        int   m_rounding = 0;
        float m_power    = 2;
        float m_strength = 0;
    };

    void CTitlebar::draw(DYNO_FRAME_AND PHLMONITOR, const float& alpha DYNO_FRAME_END) {
        if (!m_shown || !validMapped(m_window))
            return;
        addToPass(frame, makeUnique<CTitlebarPass>(m_self, alpha));

        // It may have come to a pointer that rests, or left it, as when a window on top closes.
        if (!atRest(m_window.lock()))
            return;
        const auto AT = g_pInputManager->getMouseCoordsInternal();
        if (const bool BELOW = onScreen().containsPoint(AT) && barUnder(AT) == m_self; BELOW != m_belowPointer) {
            m_belowPointer = BELOW;
            later([] { pointerAgain(); });
        }
    }

    void CTitlebar::render(Frame frame, float alpha, const Place& place) {
        const auto& [square, onGlass, whole, apart] = place;
        const auto WINDOW  = m_window.lock();
        const auto MONITOR = monitorOf(frame);
        if (!WINDOW || !MONITOR)
            return;

        const double SCALE    = MONITOR->m_scale;
        const auto   GLOBAL   = onScreen().translate(-MONITOR->m_position);
        const double ROUNDING = rounding(WINDOW);
        const float  POWER    = roundingPower(WINDOW);
        // The bar goes on under the window, so it also shows in the window's round
        // corners where it has them. What the window covers is cut out again, or it would show
        // through a see-through window.
        CBox bar = GLOBAL;
        bar.h += ROUNDING * 2 + 4;
        bar.scale(SCALE).round();
        CBox visible = GLOBAL;
        visible.scale(SCALE).round();

        CBox hole = box(WINDOW);
        hole.translate(floatingOffset(WINDOW) - MONITOR->m_position);
        if (WINDOW->m_workspace && !pinned(WINDOW))
            hole.translate(WINDOW->m_workspace->m_renderOffset->value());
        CBox corners = GLOBAL;
        corners.h += ROUNDING + 1;
        corners.scale(SCALE).round();
        hole.scale(SCALE).round();
        // One pixel smaller than the window, so no line of the desktop shows between them. On one
        // pane there is glass between them, and the bar on that pixel would be the line.
        if (!onGlass)
            hole.expand(-1);
        if (bar.w < 1 || visible.h < 1 || hole.w < 1 || hole.h < 1)
            return;

        const int ROUND = std::lround(ROUNDING * SCALE);

        // As Hyprland blurs behind the window: an opacity that was chosen does
        // not make the blur weaker (unless `ignore_opacity` is off), an
        // animation does. Before the stencil, which blurring turns off.
        static auto  IGNORE_OPACITY = CConfigValue<Config::INTEGER>("decoration:blur:ignore_opacity");
        const float  OWN            = ownAlpha(WINDOW);
        const float  FADE           = OWN > 0 ? std::min(1.F, alpha / OWN) : alpha;
        const bool   CORNERS        = !onGlass && !apart && blursCorners(frame, square);
        const auto   BEHIND         = CORNERS || (!onGlass && !apart && blurs(frame, alpha)) ? blurred(frame, WINDOW, FADE, bar, ROUND, POWER) : nullptr;
        auto         color          = hyprColor(barColor());
        color.a *= alpha;

        if (apart || (onGlass && square)) {
            // It ends in a straight line where the window begins. The picture of a window that
            // wobbles has no stencil either.
            CBox cut = visible;
            if (zoomed(frame))
                renderData(frame).renderModif.applyToBox(cut);
            const CRegion AREA = renderData(frame).damage.copy().intersect(cut);
            rect(frame, bar, color, {.damage = &AREA, .round = ROUND, .roundingPower = POWER});
        } else {
            scissor(frame, corners);
            markBegin();
            rect(frame, bar, CHyprColor(0, 0, 0, 0), {.round = ROUND, .roundingPower = POWER});
            glStencilFunc(GL_ALWAYS, 0, 0xFF);
            if (CORNERS)
                hole = CBox{hole.x - 1, hole.y, hole.w + 2, hole.h};
            rect(frame, hole, CHyprColor(0, 0, 0, 0), {.round = square && !CORNERS ? 0 : std::max(0, CORNERS || onGlass ? ROUND : ROUND - 1), .roundingPower = POWER});
            // Nor is there any bar under the corners, or beside the pane of glass they belong to: that
            // pixel would be a dark line down the sides of a see-through window.
            rect(frame, CBox{bar.x, corners.y + corners.h, bar.w, bar.h}, CHyprColor(0, 0, 0, 0), {});
            markEnd(GL_EQUAL);

            if (BEHIND)
                showBlurred(frame, BEHIND, corners, *IGNORE_OPACITY ? FADE : alpha);
            rect(frame, bar, color, {.round = ROUND, .roundingPower = POWER});
            markForget();
        }
        noScissor(frame);

        // One pane has no seam.
        if (g_options.line && !whole && palette().line.a > 0) {
            auto line = hyprColor(palette().line);
            line.a *= alpha;
            const double THICK = std::max(1.0, std::floor(SCALE));
            rect(frame, CBox{visible.x, visible.y + visible.h - THICK, visible.w, THICK}, line, {});
        }

        // The title first, so it can never cover a button.
        if (g_options.title) {
            const Color&   TEXT = focused() ? palette().text : palette().textIdle;
            const TitleKey KEY  = {.text = Compat::title(WINDOW), .color = TEXT, .scale = SCALE};
            const int      ROOM = std::floor(titlePlace(g_options, shape(GLOBAL), 0).room * SCALE);
            // A title that fits is only painted again when its text or look changes.
            const bool STILL_FITS = !m_titleCut && (!m_title || ROOM >= m_title->m_size.x) && (m_title || KEY.text.empty() || ROOM < 8);
            if (KEY != m_titleKey || (ROOM != m_titleRoom && !STILL_FITS)) {
                const auto PAINTED = paintTitle(g_options, KEY.text, KEY.color, SCALE, ROOM);
                m_title            = PAINTED.surface ? g_pHyprRenderer->createTexture(PAINTED.surface) : nullptr;
                if (PAINTED.surface)
                    cairo_surface_destroy(PAINTED.surface);
                m_titleCut = PAINTED.cut;
                m_titleKey = KEY;
            }
            m_titleRoom = ROOM;
            if (m_title) {
                const auto   SIZE = m_title->m_size;
                const double LEFT = titlePlace(g_options, shape(GLOBAL), SIZE.x / SCALE).left;
                texture(frame, m_title, CBox{std::round(visible.x + LEFT * SCALE), std::round(visible.y + (visible.h - SIZE.y) / 2), SIZE.x, SIZE.y}, alpha);
            }
        }

        const ButtonsKey KEY = {.state = {.focused = focused(), .hovered = m_buttonsHovered || m_held, .pressed = g_press.bar == m_self ? g_press.button : BUTTON_NONE}, .scale = SCALE};
        if (KEY != m_buttonsKey) {
            auto* painted = paintButtons(g_options, KEY.state, SCALE);
            m_buttons     = g_pHyprRenderer->createTexture(painted);
            cairo_surface_destroy(painted);
            m_buttonsKey = KEY;
        }
        if (m_buttons) {
            const auto SIZE = m_buttons->m_size;
            texture(frame, m_buttons,
                    CBox{std::round(visible.x + (buttonsLeft(g_options, shape(GLOBAL)) - BUTTONS_BLEED) * SCALE), std::round(visible.y + (visible.h - SIZE.y) / 2), SIZE.x, SIZE.y}, alpha);
        }
    }

    // ---- windows come and go -------------------------------------------------
    CTitlebar* barOf(PHLWINDOW w) {
        for (const auto& bar : g_bars) {
            if (bar && bar->m_window == w)
                return bar.get();
        }
        return nullptr;
    }

    void squareTop(PHLWINDOW window, const EachElement& each) {
        const auto* BAR = g_on ? barOf(window) : nullptr;
        if (!BAR || !BAR->m_shown)
            return;
        CTitlebarPass* mine = nullptr;
        each([&](UP<IPassElement>& element) {
            if (element->type() == EK_CUSTOM && element->passName() == PASS) {
                if (auto* bar = static_cast<CTitlebarPass*>(element.get()); bar->m_bar.get() == BAR)
                    mine = bar;
            } else if (mine && element->type() == EK_SURFACE) {
                if (auto* surface = static_cast<CSurfacePassElement*>(element.get()); CSquareTopPass::fits(*surface, window)) {
                    mine->m_place.square = mine->m_place.square || surface->m_data.mainSurface;
                    element              = makeUnique<CSquareTopPass>(std::move(element));
                }
            }
        });
    }

    // Puts the window and its bar on one pane of HyprGlass, where it has drawn one.
    void onePane(const Listed& listed) {
#if DYNO_HYPR >= 57
        auto* bar = barOf(listed.window);
        if (!bar)
            return;
        UP<IPassElement>*              pane = nullptr;
        CTitlebarPass*                 mine = nullptr;
        std::vector<UP<IPassElement>*> edges;
        const EachElement              WOBBLING = [&](const auto& look) { listed.own([&](UP<IPassElement>& element) { nested(*element, look); }); };
        const auto                     LOOK     = [&](UP<IPassElement>& element) {
            if (COnePaneEdgePass::fits(*element))
                edges.push_back(&element);
            else if (element->type() != EK_CUSTOM)
                return;
            else if (std::string_view{element->passName()} == PASS_GLASS)
                pane = &element;
            else if (element->passName() == PASS && static_cast<CTitlebarPass*>(element.get())->m_bar.get() == bar)
                mine = static_cast<CTitlebarPass*>(element.get());
        };
        listed.own(LOOK);
        const bool AT_REST = mine;
        WOBBLING(LOOK);
        const bool APART = mine && !AT_REST && g_on && bar->m_shown;

        // HyprGlass has no pane for a window that closes. It looks as it did until then.
        const bool SHOWN = g_on && bar->m_shown;
        const bool IS    = SHOWN && (listed.why == FOR_FADE ? bar->m_onGlass : pane != nullptr);
        // Nothing of the bar changes when the pane goes because the window has become solid.
        const bool WHOLE = IS || (SHOWN && (listed.why == FOR_SCREEN ? glassRests(listed.window) : bar->m_whole));
        // A tiled window is listed a second time for its menus, without any of this.
        if (listed.why == FOR_SCREEN && (mine || pane))
            bar->onGlass(IS, WHOLE);
        if (mine) {
            mine->m_place.onGlass = IS;
            mine->m_place.whole   = WHOLE;
        }
        if (APART) {
            const auto   MONITOR = listed.window->m_monitor.lock();
            const double HIGHER  = std::round(g_options.height * (MONITOR ? MONITOR->m_scale : 1.0));
            const bool   BLURS   = !IS && listed.why != FOR_FADE && bar->alwaysBlurs();
            mine->m_place.apart  = true;
            squareTop(listed.window, WOBBLING);
            listed.own([&](UP<IPassElement>& element) { blurHigher(*element, HIGHER, BLURS); });
        }
        if (IS && pane)
            *pane = makeUnique<COnePanePass>(std::move(*pane), bar->m_self);
        for (auto* edge : edges) {
            // The bar of a window that wobbles does not hide the shadow behind it with a blur.
            if (IS || (WHOLE && listed.why != FOR_SOMEONE) || (APART && (*edge)->type() == EK_SHADOW))
                *edge = makeUnique<COnePaneEdgePass>(std::move(*edge), bar->m_self);
        }
#endif
    }

    // A window that loses colour gets one more element, on top of its own. A
    // tiled window is listed twice, first itself and then its menus: the second
    // time it has that element already.
    void fadeWindow(PHLWINDOW window, const EachElement& each, const AddElement& add) {
        const auto* BAR = barOf(window);
        if (!BAR || BAR->faded() <= 0)
            return;
        std::optional<CSurfacePassElement::SRenderData> found;
        bool                                            done = false;
        each([&](UP<IPassElement>& element) {
            if (element->type() == EK_CUSTOM && element->passName() == PASS_FADE)
                done = done || static_cast<CFadePass*>(element.get())->m_window == window;
            else if (!found && element->type() == EK_SURFACE) {
                if (const auto& data = static_cast<CSurfacePassElement*>(element.get())->m_data; data.pWindow == window && data.mainSurface && !data.popup)
                    found = data;
            }
        });
        // Without `decorate` it is fullscreen, a menu of an old app, or a picture
        // of the window for someone it is shared with: that has all its colours.
        if (done || !found || !found->decorate || !found->pMonitor)
            return;

        CBox box = {found->pos.x - found->pMonitor->m_position.x, found->pos.y - found->pMonitor->m_position.y, found->w, found->h};
        if (BAR->m_shown) {
            box.y -= g_options.height;
            box.h += g_options.height;
        }
        add(makeUnique<CFadePass>(window, box, found->dontRound ? 0 : found->rounding, found->roundingPower, BAR->faded() * found->fadeAlpha));
    }

    void addBar(PHLWINDOW w) {
        if (!validMapped(w) || barOf(w))
            return;
#if DYNO_HYPR >= 57
        auto bar = makeShared<CTitlebar>(w);
#else
        auto bar = makeUnique<CTitlebar>(w);
#endif
        bar->m_self = bar;
        animate(bar->m_faded, w);
        bar->tag();
        bar->m_asksToMinimise = onMinimiseRequest(w, [self = bar->m_self] {
            if (self)
                self->minimiseAsAsked();
        });
        g_bars.emplace_back(bar);
        HyprlandAPI::addWindowDecoration(g_handle, w, std::move(bar));
        if (g_on)
            tellMinimise(w, true);
    }

    // Title bars on or off: the apps' own yellow buttons go with them.
    void turn(bool on) {
        if (g_on == on)
            return;
        g_on = on;
        for (const auto& w : windows()) {
            if (validMapped(w))
                tellMinimise(w, on);
        }
    }

    void refreshAll() {
        for (const auto& bar : std::vector<WP<CTitlebar>>(g_bars)) {
            if (bar)
                bar->refresh();
        }
    }

    void refreshLater(PHLWINDOW w) {
        later([ref = PHLWINDOWREF{w}] {
            if (auto* bar = ref ? barOf(ref.lock()) : nullptr; bar)
                bar->refresh();
        });
    }

    // ---- the pointer ---------------------------------------------------------
    // Presses arrive through onInputOnDeco, after Hyprland has worked out which
    // window is under the pointer. These two follow the pointer from there.
    WP<CTitlebar> barUnder(const Vector2D& at) {
        if (!g_on || g_pInputManager->m_lastFocusOnLS)
            return {};
        // Cheap first: most of the time the pointer is on no bar at all.
        if (std::ranges::none_of(g_bars, [&](const auto& bar) { return bar && bar->m_shown && bar->onScreen().containsPoint(at); }))
            return {};
        auto* bar = barOf(windowAt(at));
        return bar && bar->m_shown && bar->onScreen().containsPoint(at) ? bar->m_self : WP<CTitlebar>{};
    }

    // Hyprland shows an arrow on a bar each time the pointer moves there. In between the app below
    // may ask for its own again, for a text say: it hears that the pointer is back when a menu closes.
    // And after a drag Hyprland itself shows the app's.
    void keepArrow() {
        if (!(g_pInputManager.get()->*memberOf(CursorTakenTag{})) && barUnder(g_pInputManager->getMouseCoordsInternal()))
            g_pHyprRenderer->setCursorFromName("left_ptr");
    }

    void onMove(const Vector2D& at) {
        if (g_press.bar && !g_press.dragging && g_press.button == BUTTON_NONE && at.distance(g_press.at) > DRAG_START) {
            const auto WINDOW = g_press.bar->m_window.lock();
            if (validMapped(WINDOW) && WINDOW->layoutTarget() && !g_layoutManager->dragController()->target()) {
                g_press.dragging = true;
                g_lastClick      = {};
                g_layoutManager->beginDragTarget(WINDOW->layoutTarget(), MBIND_MOVE);
            } else
                g_press = {};
        }

        const WP<CTitlebar> under = g_press.dragging ? WP<CTitlebar>{} : barUnder(at);
        if (g_menuOf && !g_menuOf->held() && under != g_menuOf)
            g_menuOf.reset(); // no menu came
        if (g_hovered && g_hovered != under)
            g_hovered->hover(false, at);
        g_hovered = under;
        if (under)
            under->hover(true, at);
    }

    void onButton(const IPointer::SButtonEvent& event) {
        if (event.state != WL_POINTER_BUTTON_STATE_RELEASED || event.button != BTN_LEFT || !g_press.bar)
            return;
        if (g_press.dragging) {
            if (g_layoutManager->dragController()->target())
                g_layoutManager->endDragTarget();
        } else
            g_press.bar->release(g_pInputManager->getMouseCoordsInternal());
        const auto BAR = g_press.bar;
        g_press        = {};
        if (BAR)
            BAR->damageButtons();
    }

    // Hyprland says nothing while the pointer rests.
    void pointerAgain() {
        onMove(g_pInputManager->getMouseCoordsInternal());
        keepArrow();
    }

    // The menu lies over the whole screen. Hyprland only finds that out when the pointer moves: a
    // click before that would still go to the bar below, and the arrow would be the app's.
    void onLayer(PHLLS layer, bool opened) {
        const bool IS_MENU = layer && layer->m_namespace == MENU;
        if (IS_MENU && opened && g_menuOf)
            g_menuOf->hold(true);
        later([IS_MENU, opened] {
            if (IS_MENU && opened)
                g_pInputManager->simulateMouseMovement();
            pointerAgain();
            if (!IS_MENU || opened)
                return;
            if (g_menuOf)
                g_menuOf->hold(false);
            g_menuOf.reset();
        });
    }

    // ---- hyprctl dynotitlebars … ---------------------------------------------
    void        onCommandAnchor() {}

    std::string state() {
        // Where Hyprland loaded this from: it is unloaded by its path.
        Dl_info     here;
        const bool  KNOWN = dladdr(rc<void*>(&onCommandAnchor), &here) != 0 && here.dli_fname;
        std::string out   = std::format("{{\"version\": \"{}\", \"path\": {}, \"on\": {}, \"fade\": {}, \"windows\": [", DYNO_VERSION, jsonString(KNOWN ? here.dli_fname : ""), g_on,
                                        g_options.fade);
        bool        any = false;
        for (const auto& bar : g_bars) {
            if (!bar || !valid(bar->m_window))
                continue;
            const auto WINDOW = bar->m_window.lock();
            const auto BOX    = bar->m_shown ? bar->onScreen() : CBox{};
            out += std::format("{}{{\"address\": \"{}\", \"class\": {}, \"bar\": {}, \"faded\": {:.2f}, \"box\": [{}, {}, {}, {}]}}", any ? ", " : "", address(WINDOW), jsonString(windowClass(WINDOW)),
                               bar->m_shown, bar->faded(), std::lround(BOX.x), std::lround(BOX.y), std::lround(BOX.w), std::lround(BOX.h));
            any = true;
        }
        return out + "]}";
    }

    std::string onCommand(const std::string& request) {
        const std::string PREFIX = COMMAND;
        std::string       rest   = request.starts_with(PREFIX) ? request.substr(PREFIX.size()) : "";
        rest.erase(0, rest.find_first_not_of(' '));
        rest.erase(rest.find_last_not_of(' ') + 1); // HyprEval.js adds one now and then

        if (rest == "state")
            return state();
        if (rest == "off") {
            g_options.fade = 0;
            turn(false);
            refreshAll();
            return "ok";
        }
        if (rest.starts_with("set ")) {
            const auto OPTIONS = parseOptions(rest.substr(4));
            if (g_on != OPTIONS.bars || !(OPTIONS == g_options)) {
                g_options = OPTIONS;
                turn(OPTIONS.bars);
                refreshAll();
            }
            return "ok";
        }
        return "usage: hyprctl dynotitlebars state | off | set <options>";
    }
}

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    g_handle = handle;

    // Built for another Hyprland: the layout of its classes may differ.
    if (std::string(__hyprland_api_get_hash()) != __hyprland_api_get_client_hash())
        throw std::runtime_error("[DynoShell title bars] built for another Hyprland version");

    auto& events = Event::bus()->m_events;
    g_listeners.push_back(events.window.open.listen([](PHLWINDOW w) { addBar(w); }));
    g_listeners.push_back(events.window.title.listen([](PHLWINDOW w) {
        if (auto* bar = barOf(w); bar)
            bar->damageEntire();
    }));
    g_listeners.push_back(events.window.class_.listen([](PHLWINDOW w) { refreshLater(w); }));
    g_listeners.push_back(events.window.fullscreen.listen([](PHLWINDOW w) { refreshLater(w); }));
    g_listeners.push_back(events.window.updateRules.listen([](PHLWINDOW w) { refreshLater(w); }));
    g_listeners.push_back(events.window.active.listen([last = PHLWINDOWREF{}](PHLWINDOW w, Desktop::eFocusReason) mutable {
        for (const auto& window : {last.lock(), w}) {
            if (auto* bar = window ? barOf(window) : nullptr; bar) {
                bar->aim(w);
                bar->damageEntire();
            }
        }
        last = w;
    }));
    g_listeners.push_back(events.input.mouse.move.listen([](Vector2D at, Event::SCallbackInfo&) { onMove(at); }));
    g_listeners.push_back(events.input.mouse.button.listen([](IPointer::SButtonEvent event, Event::SCallbackInfo&) { onButton(event); }));

    g_listeners.push_back(events.layer.opened.listen([](PHLLS layer) { onLayer(layer, true); }));
    g_listeners.push_back(events.layer.closed.listen([](PHLLS layer) { onLayer(layer, false); }));
    // Both ways for an app to ask, and the end of a drag. Hyprland heard it first.
    g_listeners.push_back(g_pSeatManager->m_events.setCursor.listen([](const CSeatManager::SSetCursorEvent&) { keepArrow(); }));
    g_listeners.push_back(PROTO::cursorShape->m_events.setShape.listen([](const CCursorShapeProtocol::SSetShapeEvent&) { keepArrow(); }));
    g_listeners.push_back(cursorOverride()->m_events.overrideChanged.listen([](const std::string&) { keepArrow(); }));

    // The colours first: after that some elements are not Hyprland's own any more.
    onWindowListed(g_listeners, [](const Listed& listed) {
        fadeWindow(listed.window, listed.each, listed.add);
        squareTop(listed.window, listed.each);
        onePane(listed);
    });
#if DYNO_HYPR >= 57
    g_changes.m_wanted = [] { return std::ranges::any_of(g_bars, [](const auto& bar) { return bar && bar->m_onGlass; }); };
    g_changes.start([](PHLWINDOW which, const CBox& changed) {
        for (const auto& bar : g_bars) {
            if (bar)
                bar->changedBehind(which, changed);
        }
    });
#endif

    registerCommand(handle, COMMAND, onCommand);

    for (const auto& w : windows())
        addBar(w);

    return {"dynoshell-titlebars", "Title bars with a red, a yellow and a green button for every window.", "DynoShell", DYNO_VERSION};
}

APICALL EXPORT void PLUGIN_EXIT() {
    // Hyprland removes the bars, the command and nothing else: the listeners are
    // gone first, so no event reaches code that is no longer there.
    g_leaving = true;
    g_listeners.clear();
#if DYNO_HYPR >= 57
    g_changes.stop();
    clearPass(PASS_GLASS);
    clearPass(PASS_EDGE);
    clearPass("CTransformedWindowPassElement"); // has a list of its own, with some of ours in it
#endif
    turn(false);
    clearPass(PASS);
    clearPass(PASS_WINDOW);
    clearPass(PASS_FADE);
    refreshAll();
    g_pHyprOpenGL->makeEGLCurrent();
    for (const auto& bar : std::vector<WP<CTitlebar>>(g_bars)) {
        if (const auto WINDOW = bar ? bar->m_window.lock() : nullptr; WINDOW)
            takeOffUnseen(WINDOW, bar.get());
    }
    forgetFade();
    g_press   = {};
    g_hovered = {};
    dropWaiting();
}
