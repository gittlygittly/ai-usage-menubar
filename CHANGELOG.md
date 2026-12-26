# Changelog / 更新日志

All notable changes to this project are documented here.
本项目的所有重要变更都记录在此。

## [1.1.3] - 2026-12-26

### Fixed / 修复

- **Losing the network no longer signs you out of Claude.** Saved credentials are now deleted only when the server explicitly rejects them, not on connection or server errors.
  **断网不再导致 Claude 被登出。** 只有服务器明确拒绝凭证时才会删除,网络或服务器故障不会。

- The plan badge is rechecked hourly instead of only at sign-in, so it follows plan changes.
  套餐徽章改为每小时确认一次(此前只在登录时读取),更换套餐后会随之更新。

### Changed / 变更

- **Redesigned panel.** Each limit is now a ring gauge matching the app icon, grouped into one card per provider. Resets within 24 hours show as a countdown, and a single refresh button covers everything.
  **面板全新设计。** 每个限额改为与 App 图标同款的环形仪表,每家服务商一张卡片;24 小时内的重置显示为倒计时,刷新按钮合并为一个。

- **The menu bar number stays current**: it refreshes every 10 minutes, on wake, and when the network comes back. It turns grey if it couldn't be updated for 30 minutes.
  **菜单栏数字保持最新**:每 10 分钟、唤醒后、恢复联网后自动刷新;超过 30 分钟没更新成功时变灰。

- **The menu bar shows the tightest limit** rather than always the 5-hour window. Hover to see which limit it is.
  **菜单栏显示剩得最少的限额**,不再固定显示 5 小时窗口;鼠标悬停可看是哪一个。

- **Much faster token stats.** Only newly added log lines are read; all periods share one index (`token-index.json`), built once on first run.
  **Token 统计大幅提速。** 只读取日志新增的部分,各时段共用一份索引(`token-index.json`),仅首次运行时完整建立。

---

## [1.1.2] - 2026-08-07

### Changed / 变更

- **Warning colors kick in earlier.** Progress bars and percentages now turn amber below 40% remaining (was 50%) and red below 10% (was 20%), so a window reads as healthy for longer and only shouts when it's genuinely close to exhausted.
  **警示配色的触发点提前。** 进度条与百分比现在在剩余低于 40% 时转为橙黄(此前是 50%)、低于 10% 时转为红色(此前是 20%),使额度充裕的状态维持更久,只有真正快用尽时才发出强提醒。

---

## [1.1.1] - 2026-08-07

### Changed / 变更

- **New app icon.** The old icon borrowed Claude's starburst, which was inaccurate now that the app also covers Codex — and risked reading as an official Anthropic product. The new icon is a provider-neutral gauge arc representing remaining quota. `gen_icon.swift` also ships two alternate designs (`swift gen_icon.swift out.png 2|3`).
  **新的 App 图标。** 旧图标沿用了 Claude 的星芒,但 App 现在也支持 Codex,这既不准确、也容易被误认为 Anthropic 官方出品。新图标改为服务商中立的弧形仪表,表示剩余额度。`gen_icon.swift` 里另附两套备选设计(`swift gen_icon.swift out.png 2|3`)。

### Fixed / 修复

- The plan badge (e.g. `PRO`) sat 1.5pt lower than the provider name beside it, because both used hardcoded y positions despite differing heights. The badge is now centered against the name's midline, so it stays aligned even if font sizes change.
  套餐徽章(如 `PRO`)比旁边的服务商名低了 1.5pt —— 两者高度不同却都写死了 y 坐标。现在徽章按服务商名的中线居中,即使日后改字号也不会错位。

- **Code signing could silently fail**, shipping an unsigned app. When the project lives in an iCloud-synced folder (Desktop/Documents), the sync service keeps re-adding `com.apple.FinderInfo` to the bundle, which `codesign` rejects. `build.sh` now assembles and signs in a temp directory, verifies the signature, and builds the release zip from there. This matters because **arm64 binaries must carry at least an ad-hoc signature or macOS refuses to run them** — an unsigned build would have been broken for every Apple Silicon user.
  **代码签名可能静默失败**,导致发布未签名的 App。当项目位于 iCloud 同步目录(桌面/文稿)时,同步服务会不断给 bundle 重新添加 `com.apple.FinderInfo`,而 `codesign` 会因此拒绝签名。`build.sh` 现在改为在临时目录组装并签名、校验签名,并从那里打包发布 zip。这一点很关键:**arm64 二进制必须至少带 ad-hoc 签名,否则 macOS 会直接拒绝运行** —— 未签名的构建对所有 Apple Silicon 用户都是坏的。

- `CFBundleShortVersionString` was stuck at `1.0`; the bundle now carries the real version.
  `CFBundleShortVersionString` 一直停留在 `1.0`,现在会写入真实版本号。

---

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
