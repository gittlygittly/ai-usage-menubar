# Changelog

All notable changes to this project are documented here.

## [1.1.0] - 2026-08-06

### Added
- **Prebuilt app is now attached to the release** as a zip, so you no longer need a Swift toolchain to run it. See the Gatekeeper note in the README — the app is unsigned, so the first launch needs right-click → Open.
- **Universal binary** (arm64 + x86_64) — `build.sh` now builds for both architectures with `lipo`, so the app runs natively on Apple Silicon and Intel.
- **Per-provider menu bar visibility** — choose which providers appear in the menu bar via the new settings menu. The panel always shows all providers regardless of this setting. At least one provider must stay selected so the menu bar item remains clickable.
- **Settings menu (⚙️)** in the footer, consolidating all configuration in one place:
  - Menu bar visibility toggles per provider
  - Language submenu (中文 / English / Español)
  - Launch at login toggle
  - Quit (⌘Q)
- **Launch at login is now enabled by default** on first run. The choice is only applied once — if you turn it off, it stays off across restarts.

### Changed
- Moved the language picker out of the panel header and into the settings menu.
- Moved the launch-at-login switch and the quit button out of the footer and into the settings menu. The footer now only holds the last-updated time, ⚙️ settings, and ↻ refresh.
- Clearer launch-at-login wording: `开机自启` / `Launch at login` / `Iniciar al arrancar` (previously the ambiguous "Auto").

### Removed
- Unused `autostart` localization key left over after the label rework.

---

## [1.0.0] - 2026-08-06

Initial release.

### Features
- Menu bar display of remaining quota for **Claude** and **Codex** (`✳87%  ⬡92%`).
- **Liquid-glass panel** (`NSVisualEffectView`) with per-window gradient progress bars, color-coded by remaining quota (green ≥50%, orange ≥20%, red <20%), plus used percentage, reset time, and plan badge.
- **Trilingual UI**: 中文 / English / Español, following the system language by default.
- **No Keychain access**, so no keychain prompts. Claude signs in through the official OAuth (PKCE) flow with a local callback on `localhost:54545` — no copy-pasting — and stores credentials independently of the Claude Code CLI.
- **No background polling.** Data is fetched at launch and when the panel opens, with a 4-minute cache to avoid rate limiting. Manual refresh is always available via ↻.
- Automatic dark / light mode adaptation.
- Programmatically generated app icon (`gen_icon.swift`).
