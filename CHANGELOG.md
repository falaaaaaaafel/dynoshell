# Changelog

## 0.1.2-idle-alignment

- Kept the Idle content width and center stable between compact and hovered states.
- Aligned the date beneath the centered logo and clock group, with typographic uppercase rendering.

## 0.1.1-idle

- Rebuilt Idle content as a centered logo and clock row with a date row beneath it on hover.
- Uppercased the locale-formatted date and reserved expanded geometry for the date row.
- Kept the hover input region sized from expanded content dimensions to avoid resizing it as date visibility changes.

## 0.1.0-stabilization — 2026-12-16

- Fixed Weather, Power and Input popup viewport height to use stable vertical inset.
- Fixed Calculator input shadowing and added arithmetic unit tests.
- Bounded Notification D-Bus monitor recovery with exponential backoff.
- Replaced remaining control glyphs with theme-aware SVG assets.
- Added dark/light Settings gear icon assets.
- Moved Spotlight command execution and application launching into shared services; Dashboard Settings launch now goes through SystemActionsManager.
- Streamed Spotlight command output with `SplitParser` and capped retained output to reduce memory growth for verbose commands.
- Expanded static checks for dynamic icon helper calls, bounded command output, and single-instance shared service composition.
- Removed confirmed unused Island geometry, settings tokens and color-math helpers.
- Added static project validation, unit tests, dependency report, and safe backup-based install/uninstall scripts.
- Replaced stale project documentation with current architecture, capability, compatibility and validation status.

This is a stabilization milestone, not a production release. See `docs/RELEASE.md` and `docs/REBUILD_PLAN.md` for remaining work.
