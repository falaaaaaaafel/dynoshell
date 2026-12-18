# Architecture — current source and target direction

## Current composition

` shell.qml ` is the current composition root. It creates the main panel, Island instance, auxiliary notification overlay, workspace reservation window, and shared service objects. This works for the existing single-monitor configuration but is not yet a clean multi-monitor application root.

`Island.qml` owns the main Island state, module selection, popup lifecycle flags, geometry targets, and coordination with `IslandMorphController` and `IslandPopupLayer`. It is still a relatively large controller and is a high-priority extraction candidate, but should not be split until state transitions are covered by tests.

`IslandSurface.qml` renders the shared surface and derives its radius from active popup state. `IslandMorphController.qml` owns the morph lifecycle and transition completion. `IslandPopupLayer.qml` hosts popup viewports as children of the shared Island window. Dashboard and Spotlight correctly follow this popup path; Notification Centre remains a separate overlay window because its presentation intentionally differs.

## Responsibility map

| Area | Current location | Responsibility |
|---|---|---|
| Composition root | `shell.qml` | Construct windows, global managers and Island |
| Runtime configuration | `IslandSettings.qml` | Appearance, geometry, typography, icon and motion tokens |
| Island state | `components/Island.qml` | Popup state, module state and target geometry |
| Morph lifecycle | `components/island/IslandMorphController.qml` | Morph start/finish and return-to-compact handling |
| Shared surface | `components/island/IslandSurface.qml` | Surface rendering and corner radius |
| Popup composition | `components/island/IslandPopupLayer.qml` | Popup viewport clipping and placement |
| System services | `components/services/` | Network, power, input, media, notification, system info, application launching, command execution and system actions |
| Theme | `components/theme/` | Palette resolution and color utilities |
| Motion | `components/animations/` | Reusable transition and spring behavior |

## Key invariants

1. Dashboard, Spotlight, Calendar, Weather, Power, Input and Control Centre are child popup components in the shared Island window; they must not create independent fullscreen windows.
2. Notification Centre is the intentional exception: it uses a dedicated overlay window and an input region limited to the notification panel/banner.
3. Horizontal popup inset controls left/right geometry. Vertical/bottom inset controls viewport height. Never use a width-derived horizontal inset in a height calculation.
4. Workspace reservation is independent of popup visibility. Opening a popup must not release the Idle work-area reservation.
5. Global services must be instantiated once per application session, not once per visual module or display.
6. System information is snapshot/event-driven; do not add a polling timer for static hardware facts.
7. Morph spring and popup geometry changes must be tested independently. Do not compensate for geometry bugs by changing global damping.

## Target architecture, staged

The master design calls for distinct application, core, configuration, platform, service, module, design, settings, and test layers. The source has not yet been fully migrated into that structure. The next safe extractions are:

- `ConfigStore` and schema-backed persistence, with compatibility migration from `IslandSettings.qml` defaults.
- `ScreenManager`/per-screen composition, after a screen identity/configuration model is designed.
- Platform capability providers for notifications, audio, network, power, screenshots and recording.
- A dedicated Settings application that edits validated user configuration rather than editing QML source.
- Smaller state controllers extracted from `Island.qml` only after transition coverage exists.

Do not create empty folders or wrapper types just to match a directory diagram. Each new module must own meaningful state or behavior and have a testable interface.
