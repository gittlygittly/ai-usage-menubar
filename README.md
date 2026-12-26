# AIUsageBar

**English** · [中文](#中文) · [Español](#español)

A tiny macOS menu bar app that shows how much of your AI subscription quota is left — Claude and Codex — in a liquid-glass panel. Zero dependencies, pure Swift, single file.

<img src="docs/icon.png" width="120" alt="icon">

<img src="docs/panel.png" width="380" alt="panel screenshot">

## Features

- Remaining quota always visible in the menu bar: `✳87%  ⬡92%` (✳ Claude · ⬡ Codex) — each provider shows its tightest limit; hover to see which one
- **Pick which providers show in the menu bar** (⚙️ Settings) — the panel always shows all of them
- Click for a **liquid-glass panel**: a ring gauge per limit window colored by what's left (green ≥40%, amber ≥10%, red below 10%), a countdown or time to reset, and plan badge. Hover a ring for the percentage used and exact reset time
- **Trilingual UI**: English / 中文 / Español
- Refreshes every 10 minutes, on wake, when the network comes back, and when you open the panel (cached for 4 minutes to avoid rate limits). The number turns grey if it couldn't be updated for 30 minutes
- Automatic dark / light mode adaptation
- Launch at login (on by default, switch it off in ⚙️ Settings)

The ⚙️ Settings menu holds every option: menu bar visibility · language · launch at login · quit.

Release history: [CHANGELOG.md](CHANGELOG.md)

## Providers

| Provider | Credentials | Endpoint |
|---|---|---|
| Claude | Its own OAuth (PKCE) sign-in, stored in `~/Library/Application Support/AIUsageBar/claude.json` | `api.anthropic.com/api/oauth/usage` |
| Codex (ChatGPT) | `~/.codex/auth.json` (requires the Codex CLI, signed in) | `chatgpt.com/backend-api/wham/usage` |

- **No Keychain access**, so no keychain prompts — ever
- Claude signs in through the official OAuth page with a local callback (`localhost:54545`, the same mechanism as `claude login`). No copy-pasting, and it stays completely independent of the Claude Code CLI's own session
- Tokens refresh automatically; your data never leaves the machine — the app only talks to the official APIs
- Codex is hidden automatically when it isn't installed

## Download

Grab `AIUsageBar-vX.Y.Z.zip` from [Releases](../../releases/latest), unzip it, and drag `AIUsageBar.app` into your Applications folder. It's a universal binary — native on both Apple Silicon and Intel.

⚠️ The app is not notarized by Apple, so Gatekeeper blocks the first launch with a "cannot be opened" message. That's normal for unsigned open-source software. To get past it:

**Right-click** `AIUsageBar.app` → **Open** → **Open** again in the dialog. Once only; a normal double-click works from then on.

(If it's still blocked, open System Settings → Privacy & Security and click "Open Anyway" near the bottom.)

Rather not trust a prebuilt binary? Build it from source — see below.

## Build & Run

Requires Xcode (or the Command Line Tools).

```bash
./build.sh
open AIUsageBar.app
```

On first use, click "Sign in to Claude" in the panel; the browser handles the rest automatically.

`build.sh` produces an arm64 + x86_64 universal binary. The icon is generated programmatically by `gen_icon.swift`, which writes `AppIcon.icns` on the first build.

## Structure

```
main.swift       Everything (data sources + OAuth + glass UI + i18n)
gen_icon.swift   Programmatic app icon generation
build.sh         Compile and bundle
```

## License

MIT

---

# 中文

[English](#aiusagebar) · **中文** · [Español](#español)

macOS 菜单栏小工具,用毛玻璃面板显示 AI 订阅还剩多少额度 —— 支持 Claude 与 Codex。零依赖,纯 Swift,单文件。

<img src="docs/icon.png" width="120" alt="图标">

<img src="docs/panel-zh.png" width="380" alt="面板截图">

## 功能

- 菜单栏常驻显示剩余额度:`✳87%  ⬡92%`(✳ Claude · ⬡ Codex),每家显示剩得最少的那个限额,鼠标悬停可看是哪一个
- **可选择菜单栏显示哪几家**(⚙️ 设置里勾选),面板内始终展示全部
- 点击弹出**毛玻璃面板**:每个限额窗口一个环形仪表,按剩余量着色(绿 ≥40%、橙黄 ≥10%、红 <10%),并显示重置倒计时或时间、套餐徽章;鼠标悬停可看已用百分比和确切重置时间
- **界面语言可切换**:English / 中文 / Español
- 每 10 分钟、唤醒后、恢复联网后、点开面板时刷新(4 分钟内用缓存,防限流);超过 30 分钟没更新成功时数字变灰
- 深色 / 浅色模式自动适配
- 开机自启(默认开启,可在 ⚙️ 设置里关闭)

⚙️ 设置菜单集中了全部配置:菜单栏显示哪几家 · 语言 · 开机自启 · 退出。

版本更新记录见 [CHANGELOG.md](CHANGELOG.md)。

## 支持的服务商

| 服务商 | 凭证来源 | 接口 |
|---|---|---|
| Claude | 独立 OAuth (PKCE) 登录,存 `~/Library/Application Support/AIUsageBar/claude.json` | `api.anthropic.com/api/oauth/usage` |
| Codex (ChatGPT) | `~/.codex/auth.json`(需已安装 Codex CLI 并登录) | `chatgpt.com/backend-api/wham/usage` |

- **不使用 Keychain**,不会有任何钥匙串弹窗
- Claude 登录走官方 OAuth 授权页 + 本地回调(`localhost:54545`,与 `claude login` 同机制),全程无需复制粘贴;与 Claude Code CLI 的登录态完全独立
- token 过期自动续期;数据不出本机,只与官方 API 通信
- Codex 未安装时自动隐藏

## 下载

到 [Releases](../../releases/latest) 下载 `AIUsageBar-vX.Y.Z.zip`,解压后把 `AIUsageBar.app` 拖进「应用程序」文件夹。通用二进制,Apple Silicon 与 Intel 都原生支持。

⚠️ 本 App 没有经过 Apple 公证(notarization),首次打开会被 Gatekeeper 拦下并提示「无法打开」。这是未签名开源软件的正常现象,绕过方法:

**右键点击** `AIUsageBar.app` → 选择「**打开**」→ 在弹窗里再点「**打开**」。只需一次,之后正常双击即可。

(若右键仍被拦截,可在「系统设置 → 隐私与安全性」页面下方点「仍要打开」。)

不放心预编译产物的话,直接从源码构建即可 —— 见下一节。

## 构建 & 运行

需要 Xcode(或 Command Line Tools)。

```bash
./build.sh
open AIUsageBar.app
```

首次使用点面板里的「登录 Claude」,浏览器授权后自动完成。

`build.sh` 会输出 arm64 + x86_64 的通用二进制;图标由 `gen_icon.swift` 程序化生成,首次构建时自动产出 `AppIcon.icns`。

## 项目结构

```
main.swift       全部逻辑(数据源 + OAuth + 毛玻璃 UI + i18n)
gen_icon.swift   程序化生成 App 图标
build.sh         编译打包脚本
```

## 许可证

MIT

---

# Español

[English](#aiusagebar) · [中文](#中文) · **Español**

Una pequeña app para la barra de menús de macOS que muestra cuánta cuota te queda en tus suscripciones de IA (Claude y Codex) en un panel de vidrio translúcido. Sin dependencias, Swift puro, un solo archivo.

<img src="docs/icon.png" width="120" alt="icono">

<img src="docs/panel-es.png" width="380" alt="captura del panel">

## Funciones

- Cuota restante siempre visible en la barra de menús: `✳87%  ⬡92%` (✳ Claude · ⬡ Codex). Cada servicio muestra su límite más ajustado; pasa el cursor para ver cuál es
- **Elige qué servicios aparecen en la barra de menús** (⚙️ Ajustes); el panel siempre los muestra todos
- Haz clic para abrir un **panel de vidrio translúcido**: un indicador circular por cada límite, con color según lo que queda (verde ≥40 %, ámbar ≥10 %, rojo por debajo del 10 %), la cuenta atrás o la hora del reinicio y la etiqueta del plan. Pasa el cursor por un indicador para ver el porcentaje usado y la hora exacta de reinicio
- **Interfaz en tres idiomas**: English / 中文 / Español
- Se actualiza cada 10 minutos, al reactivar el Mac, al recuperar la red y al abrir el panel (con caché de 4 minutos para evitar los límites de peticiones). El número se vuelve gris si no se ha podido actualizar en 30 minutos
- Adaptación automática al modo claro / oscuro
- Inicio automático al iniciar sesión (activado por defecto; se desactiva en ⚙️ Ajustes)

El menú ⚙️ Ajustes reúne todas las opciones: servicios visibles en la barra de menús · idioma · inicio automático · salir.

Historial de versiones: [CHANGELOG.md](CHANGELOG.md) (en inglés y chino)

## Servicios compatibles

| Servicio | Credenciales | Endpoint |
|---|---|---|
| Claude | Inicio de sesión OAuth (PKCE) propio, guardado en `~/Library/Application Support/AIUsageBar/claude.json` | `api.anthropic.com/api/oauth/usage` |
| Codex (ChatGPT) | `~/.codex/auth.json` (requiere Codex CLI con la sesión iniciada) | `chatgpt.com/backend-api/wham/usage` |

- **No usa el Llavero**, así que nunca verás avisos del llavero
- El inicio de sesión en Claude usa la página oficial de OAuth con un callback local (`localhost:54545`, el mismo mecanismo que `claude login`). No hay que copiar ni pegar nada, y es totalmente independiente de la sesión de Claude Code CLI
- Los tokens se renuevan automáticamente; tus datos nunca salen de tu Mac: la app solo se comunica con las API oficiales
- Codex se oculta automáticamente si no está instalado

## Descarga

Descarga `AIUsageBar-vX.Y.Z.zip` desde [Releases](../../releases/latest), descomprímelo y arrastra `AIUsageBar.app` a la carpeta Aplicaciones. Es un binario universal: nativo en Apple Silicon e Intel.

⚠️ La app no está notarizada por Apple, así que Gatekeeper bloquea la primera apertura con un mensaje de que no se puede abrir. Es normal en el software de código abierto sin firmar. Para abrirla:

**Clic derecho** en `AIUsageBar.app` → **Abrir** → **Abrir** de nuevo en el diálogo. Solo una vez; después basta con el doble clic habitual.

(Si sigue bloqueada, abre Ajustes del Sistema → Privacidad y seguridad y pulsa «Abrir igualmente» cerca del final.)

¿Prefieres no fiarte de un binario precompilado? Compílala desde el código fuente, como se explica a continuación.

## Compilar y ejecutar

Requiere Xcode (o las Command Line Tools).

```bash
./build.sh
open AIUsageBar.app
```

La primera vez, haz clic en «Iniciar sesión en Claude» en el panel; el navegador se encarga del resto.

`build.sh` genera un binario universal arm64 + x86_64. El icono se genera por código con `gen_icon.swift`, que crea `AppIcon.icns` en la primera compilación.

## Estructura

```
main.swift       Todo el código (fuentes de datos + OAuth + interfaz + i18n)
gen_icon.swift   Generación del icono por código
build.sh         Compilación y empaquetado
```

## Licencia

MIT
