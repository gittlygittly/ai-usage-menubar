# AIUsageBar

A tiny macOS menu bar app that shows your remaining AI subscription quota (Claude + Codex), with a liquid-glass style panel. Zero dependencies, pure Swift, single file.

macOS 菜单栏显示 AI 产品剩余额度的小工具。零依赖,纯 Swift,单文件。

![icon](docs/icon.png)

## 功能 / Features

- 菜单栏常驻显示剩余额度:`✳87%  ⬡92%`(✳ Claude · ⬡ Codex)
- **可选择菜单栏显示哪几家**(⚙️ 设置里勾选),面板内始终展示全部
- 点击弹出**毛玻璃面板**:各限额窗口的彩色进度条、已用百分比、重置时间、套餐徽章
- **界面语言可切换**:中文 / English / Español
- 无后台轮询:启动时拉一次,点开面板时才刷新(4 分钟内用缓存,防限流)
- 深色 / 浅色模式自动适配
- 开机自启(默认开启,可在 ⚙️ 设置里关闭)

⚙️ 设置菜单集中了全部配置:菜单栏显示哪几家 · 语言 · 开机自启 · 退出。

版本更新记录见 [CHANGELOG.md](CHANGELOG.md)。

## 支持的服务商 / Providers

| 服务商 | 凭证来源 | 接口 |
|---|---|---|
| Claude | 独立 OAuth (PKCE) 登录,存 `~/Library/Application Support/AIUsageBar/claude.json` | `api.anthropic.com/api/oauth/usage` |
| Codex (ChatGPT) | `~/.codex/auth.json`(需已安装 Codex CLI 并登录) | `chatgpt.com/backend-api/wham/usage` |

- **不使用 Keychain**,没有任何钥匙串弹窗
- Claude 登录走官方 OAuth 授权页 + 本地回调(`localhost:54545`,与 `claude login` 同机制),全程无需复制粘贴;与 Claude Code CLI 的登录态完全独立
- token 过期自动续期;数据不出本机,只与官方 API 通信
- Codex 未安装时自动隐藏

## 构建 & 运行 / Build & Run

需要 Xcode(或 Command Line Tools)。

```bash
./build.sh
open AIUsageBar.app
```

首次使用点面板里的「登录 Claude」,浏览器授权后自动完成。

图标由 `gen_icon.swift` 程序化生成,首次构建时自动产出 `AppIcon.icns`。

## 项目结构 / Structure

```
main.swift       全部逻辑(数据源 + OAuth + 毛玻璃 UI + i18n)
gen_icon.swift   程序化生成 App 图标
build.sh         编译打包脚本
```

## License

MIT
