# Changelog / 更新日志

All notable changes to this project are documented here.
本项目的所有重要变更都记录在此。

## [1.1.0] - 2026-08-06

### Added / 新增

- **Per-provider menu bar visibility** — choose which providers appear in the menu bar via the new settings menu. The panel always shows all providers regardless of this setting. At least one provider must stay selected so the menu bar item remains clickable.
  **菜单栏可选显示哪几家** —— 在新的设置菜单里勾选要在菜单栏显示的服务商。无论怎么设置,面板内始终展示全部。至少要保留一项,以保证菜单栏图标可点击。

- **Settings menu (⚙️)** in the footer, consolidating all configuration in one place: menu bar visibility per provider, language submenu (English / 中文 / Español), launch at login, and quit (⌘Q).
  **设置菜单(⚙️)** 位于底栏,集中了全部配置:各服务商的菜单栏显示、语言子菜单(English / 中文 / Español)、开机自启、退出(⌘Q)。

- **Launch at login is now enabled by default** on first run. The choice is only applied once — if you turn it off, it stays off across restarts.
  **开机自启默认开启**(仅首次运行时设置)。之后完全尊重你的选择 —— 关掉后重启也不会被重新打开。

- **Prebuilt app attached to the release** as a zip, so a Swift toolchain is no longer required to run it. The app is unsigned, so the first launch needs right-click → Open; see the README.
  **发布包附带预编译 App**(zip),不再需要 Swift 工具链即可运行。App 未签名,首次打开需右键 → 打开,详见 README。

- **Universal binary** (arm64 + x86_64) — `build.sh` now builds both architectures with `lipo`, so the app runs natively on Apple Silicon and Intel.
  **通用二进制**(arm64 + x86_64)—— `build.sh` 现在用 `lipo` 同时构建两种架构,Apple Silicon 与 Intel 都能原生运行。

### Changed / 变更

- Moved the language picker out of the panel header and into the settings menu.
  语言选择器从面板标题栏移入设置菜单。

- Moved the launch-at-login switch and the quit button out of the footer and into the settings menu. The footer now only holds the last-updated time, ⚙️ settings, and ↻ refresh.
  开机自启开关与退出按钮从底栏移入设置菜单。底栏现在只剩更新时间、⚙️ 设置和 ↻ 刷新。

- Clearer launch-at-login wording: `Launch at login` / `开机自启` / `Iniciar al arrancar` (previously the ambiguous "Auto").
  开机自启的文案更清晰:`Launch at login` / `开机自启` / `Iniciar al arrancar`(此前是含义模糊的 "Auto")。

### Removed / 移除

- Unused `autostart` localization key left over after the label rework.
  文案改版后遗留的无用本地化键 `autostart`。

---

## [1.0.0] - 2026-08-06

Initial release. / 首个版本。

### Features / 功能

- Menu bar display of remaining quota for **Claude** and **Codex** (`✳87%  ⬡92%`).
  菜单栏显示 **Claude** 与 **Codex** 的剩余额度(`✳87%  ⬡92%`)。

- **Liquid-glass panel** (`NSVisualEffectView`) with per-window gradient progress bars, color-coded by remaining quota (green ≥50%, orange ≥20%, red <20%), plus used percentage, reset time, and plan badge.
  **毛玻璃面板**(`NSVisualEffectView`),每个限额窗口一条渐变进度条,按剩余量着色(绿 ≥50%、橙 ≥20%、红 <20%),并显示已用百分比、重置时间与套餐徽章。

- **Trilingual UI**: English / 中文 / Español, following the system language by default.
  **三语界面**:English / 中文 / Español,默认跟随系统语言。

- **No Keychain access**, so no keychain prompts. Claude signs in through the official OAuth (PKCE) flow with a local callback on `localhost:54545` — no copy-pasting — and stores credentials independently of the Claude Code CLI.
  **不使用 Keychain**,因此没有钥匙串弹窗。Claude 通过官方 OAuth (PKCE) 流程登录,本地回调在 `localhost:54545` —— 无需复制粘贴 —— 凭证独立于 Claude Code CLI 存储。

- **No background polling.** Data is fetched at launch and when the panel opens, with a 4-minute cache to avoid rate limiting. Manual refresh is always available via ↻.
  **无后台轮询**。启动时和打开面板时拉取数据,4 分钟内使用缓存以避免限流。随时可通过 ↻ 手动刷新。

- Automatic dark / light mode adaptation.
  深色 / 浅色模式自动适配。

- Programmatically generated app icon (`gen_icon.swift`).
  程序化生成的 App 图标(`gen_icon.swift`)。
