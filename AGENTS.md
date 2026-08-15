# AGENTS.md

## Project Shape

- This is an SDDM greeter theme, not an application package; there are no repo-local build, test, lint, or package-manager scripts.
- `metadata.desktop` is the SDDM manifest and sets `MainScript=Main.qml`; keep that in sync if renaming the entrypoint.
- `Main.qml` imports `components/` and wires the top-level flow: background, unlock state, adaptive clock color, login panel, and power menu.
- Runtime-only globals are provided by SDDM: `sddm`, `userModel`, `sessionModel`, `keyboard`, and `config`. Standalone QML tools can lint syntax but do not exercise real login behavior.

## Commands

- Syntax-check QML with `qmllint Main.qml components/Clock.qml components/LoginPanel.qml components/PowerMenu.qml`.
- Preview in SDDM test mode with `sddm-greeter --test-mode --theme .`; this requires a graphical environment and exercises the SDDM globals better than `qmlscene`.

## Theme Config And Assets

- `theme.conf` values arrive through `config` as strings; compare booleans like `config.use24HourClock === "true"`.
- Currently only `config.background` and `config.use24HourClock` are read by QML; `accentColor`, `textColor`, `fontFamily`, and `fontSize` in `theme.conf` are not wired through.
- Fonts are loaded explicitly from `assets/fonts/Ndot-57-Aligned.ttf` and `assets/fonts/SymbolsNerdFont.ttf`; Nerd Font icon characters in QML depend on `SymbolsNerdFont.ttf`.
- The login avatar used by QML is `assets/images/avatar.jpg`; the root-level `avatar.jpg` is not referenced by the current QML.

## Editing Notes

- Keep imports compatible with the current QtQuick/Layouts/Controls `2.15` baseline unless intentionally raising the SDDM/Qt requirement.
- `Main.qml` owns `userIdx` and `sessionIdx`; `LoginPanel.qml` emits user selection, while the bottom-left session selector in `Main.qml` updates `sessionIdx`.
- `LoginPanel.handleLogin()` calls `sddm.login(root.activeUserName, passwordField.text, root.sessionIndex)`, so changes to display names can affect the login identifier passed to SDDM.
