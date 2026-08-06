// AIUsageBar - macOS 菜单栏显示 AI 产品剩余额度 (Claude Code + Codex)
// 无自动轮询:启动时拉取一次,之后仅在点开菜单时刷新
import Cocoa
import CryptoKit
import Network

let kMenuWidth: CGFloat = 300
let kAgentLabel = "com.aiusagebar.app"

// MARK: - i18n

enum Lang: String, CaseIterable {
    case zh, en, es
    var display: String {
        switch self {
        case .zh: return "中文"
        case .en: return "English"
        case .es: return "Español"
        }
    }
}

var currentLang: Lang = {
    if let s = UserDefaults.standard.string(forKey: "AppLang"), let l = Lang(rawValue: s) { return l }
    let pref = Locale.preferredLanguages.first ?? "en"
    if pref.hasPrefix("zh") { return .zh }
    if pref.hasPrefix("es") { return .es }
    return .en
}()

func setLang(_ l: Lang) {
    currentLang = l
    UserDefaults.standard.set(l.rawValue, forKey: "AppLang")
}

// MARK: - 菜单栏显示哪几家(面板内始终显示全部)

enum MenuBarPrefs {
    static let key = "MenuBarProviders"

    // 未设置过时默认全部显示
    static func shown(all: [String]) -> Set<String> {
        guard let saved = UserDefaults.standard.array(forKey: key) as? [String] else {
            return Set(all)
        }
        return Set(saved)
    }

    static func toggle(_ name: String, all: [String]) {
        var s = shown(all: all)
        if s.contains(name) { s.remove(name) } else { s.insert(name) }
        UserDefaults.standard.set(Array(s), forKey: key)
    }
}

let kStrings: [String: [Lang: String]] = [
    "w5h": [.zh: "5 小时窗口", .en: "5-hour window", .es: "Ventana de 5 h"],
    "w24h": [.zh: "24 小时窗口", .en: "24-hour window", .es: "Ventana de 24 h"],
    "w7d": [.zh: "7 天窗口", .en: "7-day window", .es: "Ventana de 7 días"],
    "w30d": [.zh: "30 天窗口", .en: "30-day window", .es: "Ventana de 30 días"],
    "w7d_sonnet": [.zh: "7 天 · Sonnet", .en: "7-day · Sonnet", .es: "7 días · Sonnet"],
    "w7d_opus": [.zh: "7 天 · Opus", .en: "7-day · Opus", .es: "7 días · Opus"],
    "remaining_fmt": [.zh: "剩余 %d%%", .en: "%d%% left", .es: "%d%% restante"],
    "used_fmt": [.zh: "已用 %d%%", .en: "%d%% used", .es: "%d%% usado"],
    "resets_today_fmt": [.zh: "今天 %@ 重置", .en: "resets today %@", .es: "reinicia hoy %@"],
    "resets_fmt": [.zh: "%@ 重置", .en: "resets %@", .es: "reinicia %@"],
    "date_fmt": [.zh: "M月d日 HH:mm", .en: "MMM d, HH:mm", .es: "d MMM, HH:mm"],
    "locale_id": [.zh: "zh_CN", .en: "en_US", .es: "es_ES"],
    "loading": [.zh: "加载中…", .en: "Loading…", .es: "Cargando…"],
    "login_claude": [.zh: "登录 Claude", .en: "Sign in to Claude", .es: "Iniciar sesión en Claude"],
    "updated_fmt": [.zh: "更新于 %@", .en: "Updated %@", .es: "Actualizado %@"],
    "refreshing": [.zh: "刷新中…", .en: "Refreshing…", .es: "Actualizando…"],
    "autostart_tip": [.zh: "开机自启", .en: "Launch at login", .es: "Iniciar al arrancar"],
    "quit": [.zh: "退出", .en: "Quit", .es: "Salir"],
    "settings": [.zh: "设置", .en: "Settings", .es: "Ajustes"],
    "menubar_section": [.zh: "菜单栏显示", .en: "Show in menu bar", .es: "Mostrar en la barra"],
    "language": [.zh: "语言", .en: "Language", .es: "Idioma"],
    "refresh_now": [.zh: "立即刷新", .en: "Refresh now", .es: "Actualizar"],
    "rate_limited": [.zh: "请求太频繁,稍后自动恢复", .en: "Rate limited, will recover shortly", .es: "Límite alcanzado, se recuperará pronto"],
    "api_error_fmt": [.zh: "接口错误 (HTTP %d)", .en: "API error (HTTP %d)", .es: "Error de API (HTTP %d)"],
    "bad_format": [.zh: "接口返回了未识别的格式", .en: "Unrecognized response format", .es: "Formato de respuesta no reconocido"],
    "relogin": [.zh: "登录已失效,请重新登录", .en: "Session expired, please sign in again", .es: "Sesión caducada, inicia sesión de nuevo"],
    "refresh_rl": [.zh: "token 刷新被限流,稍后再试", .en: "Token refresh rate-limited, try again later", .es: "Renovación de token limitada, prueba más tarde"],
    "not_logged_in": [.zh: "未登录", .en: "Not signed in", .es: "Sin sesión"],
    "auth_failed": [.zh: "认证失败", .en: "Authentication failed", .es: "Autenticación fallida"],
    "codex_creds": [.zh: "读不到 Codex 凭证", .en: "Can't read Codex credentials", .es: "No se pueden leer las credenciales de Codex"],
    "codex_relogin": [.zh: "Codex token 刷新失败,请重新 codex login", .en: "Codex token refresh failed, run codex login again", .es: "Fallo al renovar el token de Codex, ejecuta codex login"],
    "port_busy_fmt": [.zh: "本地端口 %d 被占用", .en: "Local port %d is in use", .es: "El puerto local %d está ocupado"],
    "empty_code": [.zh: "授权码为空", .en: "Empty authorization code", .es: "Código de autorización vacío"],
    "state_mismatch": [.zh: "state 校验失败", .en: "State validation failed", .es: "Validación de state fallida"],
    "exchange_failed": [.zh: "授权码兑换失败", .en: "Code exchange failed", .es: "Intercambio de código fallido"],
    "exchange_failed_fmt": [.zh: "兑换失败: %@", .en: "Exchange failed: %@", .es: "Intercambio fallido: %@"],
    "login_failed": [.zh: "登录失败", .en: "Sign-in failed", .es: "Error al iniciar sesión"],
    "cb_fail_title": [.zh: "无法启动本地回调", .en: "Can't start local callback", .es: "No se pudo iniciar el callback local"],
    "cb_ok": [.zh: "<h2>✅ 登录成功</h2><p>可以关闭此页面,回到菜单栏查看额度。</p>",
              .en: "<h2>✅ Signed in</h2><p>You can close this page and check the menu bar.</p>",
              .es: "<h2>✅ Sesión iniciada</h2><p>Puedes cerrar esta página y mirar la barra de menús.</p>"],
    "cb_bad": [.zh: "<h2>未收到授权码</h2><p>请回到 App 重新登录。</p>",
               .en: "<h2>No authorization code received</h2><p>Please try signing in again.</p>",
               .es: "<h2>No se recibió el código</h2><p>Intenta iniciar sesión de nuevo.</p>"],
]

func L(_ key: String) -> String { kStrings[key]?[currentLang] ?? key }

// MARK: - 数据模型

struct UsageWindow {
    let label: String
    let utilization: Double   // 已用百分比 0-100
    let resetsAt: Date?
    var remaining: Double { max(0, min(100, 100 - utilization)) }
}

final class ProviderState {
    let name: String
    let symbol: String        // 菜单栏里的小图标字符
    var plan: String = ""
    var windows: [UsageWindow] = []
    var error: String?
    var updatedAt: Date?
    var loading = false
    init(name: String, symbol: String) { self.name = name; self.symbol = symbol }
}

func parseISODate(_ v: Any?) -> Date? {
    if let s = v as? String {
        let f1 = ISO8601DateFormatter()
        f1.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f1.date(from: s) { return d }
        let f2 = ISO8601DateFormatter()
        if let d = f2.date(from: s) { return d }
    }
    if let n = v as? NSNumber {
        let x = n.doubleValue
        return Date(timeIntervalSince1970: x > 1e12 ? x / 1000 : x)
    }
    return nil
}

// MARK: - Claude (独立 OAuth 登录,凭证存本地文件,不碰 Keychain)

enum Claude {
    static let clientID = "9d1c250a-e61b-44d9-88ed-5944d1962f5e"
    static let callbackPort: UInt16 = 54545
    static let redirectURI = "http://localhost:54545/callback"
    static let storeDir = NSHomeDirectory() + "/Library/Application Support/AIUsageBar"
    static let storePath = storeDir + "/claude.json"
    static var pendingVerifier: String?
    static var expectedState: String?
    // UsageWindow.label 存的是 i18n key,渲染时再本地化
    static let windowLabels: [String: String] = [
        "five_hour": "w5h",
        "seven_day": "w7d",
        "seven_day_sonnet": "w7d_sonnet",
        "seven_day_opus": "w7d_opus",
    ]
    static let windowOrder = ["five_hour", "seven_day", "seven_day_sonnet", "seven_day_opus"]

    static var loggedIn: Bool { FileManager.default.fileExists(atPath: storePath) }

    static func readStore() -> [String: Any]? {
        guard let data = FileManager.default.contents(atPath: storePath) else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    static func writeStore(_ obj: [String: Any]) {
        try? FileManager.default.createDirectory(atPath: storeDir, withIntermediateDirectories: true)
        guard let data = try? JSONSerialization.data(withJSONObject: obj) else { return }
        FileManager.default.createFile(atPath: storePath, contents: data,
                                       attributes: [.posixPermissions: 0o600])
    }

    static func logout() { try? FileManager.default.removeItem(atPath: storePath) }

    // MARK: 登录 (PKCE)

    static func b64url(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    static func randomBytes(_ n: Int) -> Data {
        Data((0..<n).map { _ in UInt8.random(in: 0...255) })
    }

    // 生成授权链接;浏览器授权后自动跳回本地回调,无需手动复制
    static func beginLogin() -> URL {
        let verifier = b64url(randomBytes(48))
        pendingVerifier = verifier
        let state = b64url(randomBytes(24))
        expectedState = state
        let challenge = b64url(Data(SHA256.hash(data: Data(verifier.utf8))))
        var c = URLComponents(string: "https://claude.ai/oauth/authorize")!
        c.queryItems = [
            .init(name: "code", value: "true"),
            .init(name: "client_id", value: clientID),
            .init(name: "response_type", value: "code"),
            .init(name: "redirect_uri", value: redirectURI),
            .init(name: "scope", value: "user:profile user:inference"),
            .init(name: "code_challenge", value: challenge),
            .init(name: "code_challenge_method", value: "S256"),
            .init(name: "state", value: state),
        ]
        return c.url!
    }

    static func completeLogin(code: String, state: String?, completion: @escaping (String?) -> Void) {
        guard let verifier = pendingVerifier, !code.isEmpty else { completion(L("empty_code")); return }
        if let expected = expectedState, let state, state != expected {
            completion(L("state_mismatch")); return
        }
        var body: [String: Any] = [
            "grant_type": "authorization_code", "code": code,
            "client_id": clientID, "redirect_uri": redirectURI, "code_verifier": verifier,
        ]
        if let state { body["state"] = state }
        exchange(body: body, hosts: ["console.anthropic.com", "platform.claude.com"], completion: completion)
    }

    static func exchange(body: [String: Any], hosts: [String], completion: @escaping (String?) -> Void) {
        guard let host = hosts.first else { completion(L("exchange_failed")); return }
        var req = URLRequest(url: URL(string: "https://\(host)/v1/oauth/token")!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        URLSession.shared.dataTask(with: req) { data, _, _ in
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let access = json["access_token"] as? String,
                  let refresh = json["refresh_token"] as? String
            else {
                if hosts.count > 1 { exchange(body: body, hosts: Array(hosts.dropFirst()), completion: completion) }
                else {
                    let msg = data.flatMap { String(data: $0, encoding: .utf8) } ?? "网络错误"
                    completion(String(format: L("exchange_failed_fmt"), String(msg.prefix(120))))
                }
                return
            }
            let expiresIn = (json["expires_in"] as? NSNumber)?.doubleValue ?? 3600
            writeStore([
                "accessToken": access, "refreshToken": refresh,
                "expiresAt": (Date().timeIntervalSince1970 + expiresIn) * 1000,
            ])
            pendingVerifier = nil
            fetchPlan(token: access)
            completion(nil)
        }.resume()
    }

    // 拿套餐名 (Pro/Max) 缓存进本地文件
    static func fetchPlan(token: String) {
        var req = URLRequest(url: URL(string: "https://api.anthropic.com/api/oauth/profile")!)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        URLSession.shared.dataTask(with: req) { data, _, _ in
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let account = json["account"] as? [String: Any] else { return }
            let plan = (account["has_claude_max"] as? Bool == true) ? "Max"
                     : (account["has_claude_pro"] as? Bool == true) ? "Pro" : "Free"
            if var store = readStore() { store["plan"] = plan; writeStore(store) }
        }.resume()
    }

    // MARK: token / 用量

    static func obtainToken(force: Bool = false, completion: @escaping (String?, String?) -> Void) {
        guard var store = readStore(),
              let access = store["accessToken"] as? String,
              let refresh = store["refreshToken"] as? String
        else { completion(nil, L("not_logged_in")); return }
        let expMs = (store["expiresAt"] as? NSNumber)?.doubleValue ?? 0
        let expired = Date(timeIntervalSince1970: expMs / 1000) < Date().addingTimeInterval(120)
        if !expired && !force { completion(access, nil); return }

        var req = URLRequest(url: URL(string: "https://platform.claude.com/v1/oauth/token")!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: [
            "grant_type": "refresh_token", "refresh_token": refresh, "client_id": clientID,
        ])
        URLSession.shared.dataTask(with: req) { data, _, _ in
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let newAccess = json["access_token"] as? String
            else {
                let msg = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                completion(nil, msg.contains("rate_limit") ? L("refresh_rl") : L("relogin"))
                return
            }
            store["accessToken"] = newAccess
            if let r = json["refresh_token"] as? String { store["refreshToken"] = r }
            if let e = (json["expires_in"] as? NSNumber)?.doubleValue {
                store["expiresAt"] = (Date().timeIntervalSince1970 + e) * 1000
            }
            writeStore(store)
            completion(newAccess, nil)
        }.resume()
    }

    static func fetch(into state: ProviderState, retryOn401: Bool = true, done: @escaping () -> Void) {
        guard loggedIn else { state.error = nil; state.windows = []; done(); return }
        if let plan = readStore()?["plan"] as? String { state.plan = plan }
        obtainToken { token, err in
            guard let token else { state.error = err; done(); return }
            var req = URLRequest(url: URL(string: "https://api.anthropic.com/api/oauth/usage")!)
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            req.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
            URLSession.shared.dataTask(with: req) { data, resp, _ in
                let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
                if code == 401, retryOn401 {
                    obtainToken(force: true) { t, err in
                        if t != nil { fetch(into: state, retryOn401: false, done: done) }
                        else { state.error = err ?? L("auth_failed"); done() }
                    }
                    return
                }
                guard code == 200, let data,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
                else {
                    state.error = code == 429 ? L("rate_limited") : String(format: L("api_error_fmt"), code)
                    done(); return
                }
                var out: [UsageWindow] = []
                for key in windowOrder {
                    guard let d = json[key] as? [String: Any],
                          let util = (d["utilization"] as? NSNumber)?.doubleValue else { continue }
                    out.append(UsageWindow(label: windowLabels[key] ?? key,
                                           utilization: min(max(util, 0), 100),
                                           resetsAt: parseISODate(d["resets_at"])))
                }
                if out.isEmpty { state.error = L("bad_format") }
                else { state.windows = out; state.updatedAt = Date(); state.error = nil }
                done()
            }.resume()
        }
    }
}

// MARK: - Codex (ChatGPT OAuth, ~/.codex/auth.json)

enum Codex {
    static let authPath = NSHomeDirectory() + "/.codex/auth.json"
    static let clientID = "app_EMoamEEZ73f0CkXaXp7hrann"

    static var available: Bool { FileManager.default.fileExists(atPath: authPath) }

    static func readAuth() -> [String: Any]? {
        guard let data = FileManager.default.contents(atPath: authPath) else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    static func refreshToken(completion: @escaping (String?, String?) -> Void) {
        guard var auth = readAuth(),
              var tokens = auth["tokens"] as? [String: Any],
              let refresh = tokens["refresh_token"] as? String
        else { completion(nil, L("codex_creds")); return }
        var req = URLRequest(url: URL(string: "https://auth.openai.com/oauth/token")!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: [
            "grant_type": "refresh_token", "refresh_token": refresh,
            "client_id": clientID, "scope": "openid profile email",
        ])
        URLSession.shared.dataTask(with: req) { data, _, _ in
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let newAccess = json["access_token"] as? String
            else { completion(nil, L("codex_relogin")); return }
            tokens["access_token"] = newAccess
            if let v = json["id_token"] as? String { tokens["id_token"] = v }
            if let v = json["refresh_token"] as? String { tokens["refresh_token"] = v }
            auth["tokens"] = tokens
            let iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            auth["last_refresh"] = iso.string(from: Date())
            if let out = try? JSONSerialization.data(withJSONObject: auth, options: .prettyPrinted) {
                try? out.write(to: URL(fileURLWithPath: authPath))   // 写回,与 Codex CLI 共用
            }
            completion(newAccess, nil)
        }.resume()
    }

    static func windowLabel(_ seconds: Double) -> String {
        switch seconds {
        case ..<21600: return "w5h"
        case ..<172800: return "w24h"
        case ..<1209600: return "w7d"
        default: return "w30d"
        }
    }

    static func fetch(into state: ProviderState, retryOn401: Bool = true, done: @escaping () -> Void) {
        guard let auth = readAuth(),
              let tokens = auth["tokens"] as? [String: Any],
              let access = tokens["access_token"] as? String,
              let account = tokens["account_id"] as? String
        else { state.error = L("codex_creds"); done(); return }
        var req = URLRequest(url: URL(string: "https://chatgpt.com/backend-api/wham/usage")!)
        req.setValue("Bearer \(access)", forHTTPHeaderField: "Authorization")
        req.setValue(account, forHTTPHeaderField: "chatgpt-account-id")
        req.setValue("codex-cli", forHTTPHeaderField: "User-Agent")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        URLSession.shared.dataTask(with: req) { data, resp, _ in
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            if code == 401, retryOn401 {
                refreshToken { t, err in
                    if t != nil { fetch(into: state, retryOn401: false, done: done) }
                    else { state.error = err; done() }
                }
                return
            }
            guard code == 200, let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            else {
                state.error = code == 429 ? L("rate_limited") : String(format: L("api_error_fmt"), code)
                done(); return
            }
            if let plan = json["plan_type"] as? String { state.plan = plan.capitalized }
            var out: [UsageWindow] = []
            if let rl = json["rate_limit"] as? [String: Any] {
                for key in ["primary_window", "secondary_window"] {
                    guard let w = rl[key] as? [String: Any],
                          let used = (w["used_percent"] as? NSNumber)?.doubleValue else { continue }
                    let seconds = (w["limit_window_seconds"] as? NSNumber)?.doubleValue ?? 0
                    out.append(UsageWindow(label: windowLabel(seconds),
                                           utilization: min(max(used, 0), 100),
                                           resetsAt: parseISODate(w["reset_at"])))
                }
            }
            if out.isEmpty { state.error = L("bad_format") }
            else { state.windows = out; state.updatedAt = Date(); state.error = nil }
            done()
        }.resume()
    }
}

// MARK: - 本地 OAuth 回调服务器 (localhost:54545)

final class CallbackServer {
    private var listener: NWListener?

    func start(onCode: @escaping (String, String?) -> Void) -> String? {
        stop()
        guard let port = NWEndpoint.Port(rawValue: Claude.callbackPort),
              let l = try? NWListener(using: .tcp, on: port)
        else { return String(format: L("port_busy_fmt"), Int(Claude.callbackPort)) }
        l.newConnectionHandler = { conn in
            conn.start(queue: .main)
            conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, _, _ in
                guard let data, let req = String(data: data, encoding: .utf8),
                      let line = req.components(separatedBy: "\r\n").first
                else { conn.cancel(); return }
                var code: String?, state: String?
                if let path = line.split(separator: " ").dropFirst().first,
                   path.hasPrefix("/callback"),
                   let comps = URLComponents(string: String(path)) {
                    for q in comps.queryItems ?? [] {
                        if q.name == "code" { code = q.value }
                        if q.name == "state" { state = q.value }
                    }
                }
                let msg = code != nil ? L("cb_ok") : L("cb_bad")
                let body = "<!doctype html><meta charset=utf-8><body style=\"font-family:-apple-system,sans-serif;text-align:center;padding-top:80px\">\(msg)</body>"
                let resp = "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: \(body.utf8.count)\r\nConnection: close\r\n\r\n\(body)"
                conn.send(content: resp.data(using: .utf8),
                          completion: .contentProcessed { _ in conn.cancel() })
                if let code { onCode(code, state) }
            }
        }
        l.start(queue: .main)
        listener = l
        return nil
    }

    func stop() { listener?.cancel(); listener = nil }
}


// MARK: - UI 组件 (毛玻璃面板)

let kPanelWidth: CGFloat = 360
let kCorner: CGFloat = 22

func remainColor(_ remaining: Double) -> NSColor {
    if remaining >= 50 { return .systemGreen }
    if remaining >= 20 { return .systemOrange }
    return .systemRed
}

final class FlippedView: NSView { override var isFlipped: Bool { true } }

final class BarView: NSView {
    var remaining: Double = 0 { didSet { needsDisplay = true } }
    override func draw(_ dirtyRect: NSRect) {
        let r = bounds.height / 2
        NSColor.labelColor.withAlphaComponent(0.12).setFill()
        NSBezierPath(roundedRect: bounds, xRadius: r, yRadius: r).fill()
        let w = bounds.width * CGFloat(remaining / 100)
        guard w > 0.5 else { return }
        let rect = NSRect(x: 0, y: 0, width: max(w, bounds.height), height: bounds.height)
        let path = NSBezierPath(roundedRect: rect, xRadius: r, yRadius: r)
        let c = remainColor(remaining)
        (NSGradient(colors: [c.blended(withFraction: 0.3, of: .white) ?? c, c]))?
            .draw(in: path, angle: -90)
    }
}

final class HairlineView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        NSColor.separatorColor.setFill()
        bounds.fill()
    }
}

func label(_ text: String, size: CGFloat, weight: NSFont.Weight = .regular,
           color: NSColor = .labelColor, mono: Bool = false) -> NSTextField {
    let l = NSTextField(labelWithString: text)
    l.font = mono ? .monospacedDigitSystemFont(ofSize: size, weight: weight)
                  : .systemFont(ofSize: size, weight: weight)
    l.textColor = color
    l.sizeToFit()
    return l
}

// 圆角遮罩,让毛玻璃窗口的阴影也跟着圆角走
func roundedMask(_ r: CGFloat) -> NSImage {
    let edge = 2 * r + 1
    let img = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
        NSColor.black.setFill()
        NSBezierPath(roundedRect: rect, xRadius: r, yRadius: r).fill()
        return true
    }
    img.capInsets = NSEdgeInsets(top: r, left: r, bottom: r, right: r)
    img.resizingMode = .stretch
    return img
}

final class GlassPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

// 玻璃边缘高光描边(不拦截点击)
final class BorderView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        let dark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        (dark ? NSColor.white.withAlphaComponent(0.18) : NSColor.black.withAlphaComponent(0.08)).setStroke()
        let p = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5),
                             xRadius: kCorner, yRadius: kCorner)
        p.lineWidth = 1
        p.stroke()
    }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var providers: [ProviderState] = []
    var fetching = false
    var panel: GlassPanel!
    var effectView: NSVisualEffectView!
    var clickMonitor: Any?
    let callbackServer = CallbackServer()

    func applicationDidFinishLaunching(_ notification: Notification) {
        providers.append(ProviderState(name: "Claude", symbol: "✳"))
        if Codex.available { providers.append(ProviderState(name: "Codex", symbol: "⬡")) }

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        statusItem.button?.title = "✳ …"
        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePanel)

        panel = GlassPanel(contentRect: NSRect(x: 0, y: 0, width: kPanelWidth, height: 100),
                           styleMask: [.borderless, .nonactivatingPanel],
                           backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false

        effectView = NSVisualEffectView()
        effectView.material = .popover
        effectView.blendingMode = .behindWindow
        effectView.state = .active
        effectView.maskImage = roundedMask(kCorner)
        panel.contentView = effectView

        setUpLaunchAtLoginDefault()
        refresh(force: true)   // 启动时拉一次,之后只在点开面板时刷新
    }

    // MARK: 数据刷新

    @objc func refreshAll() { refresh(force: true) }

    // force=false 时,4 分钟内拉过的数据直接用缓存,避免触发限流 (429)
    func refresh(force: Bool) {
        guard !fetching else { return }
        let stale = providers.filter { p in
            force || p.updatedAt == nil || Date().timeIntervalSince(p.updatedAt!) > 240
        }
        guard !stale.isEmpty else { return }
        fetching = true
        for p in stale { p.loading = true }
        relayoutIfVisible()
        let group = DispatchGroup()
        for p in stale {
            group.enter()
            let finish = {
                DispatchQueue.main.async { p.loading = false; self.relayoutIfVisible(); group.leave() }
            }
            switch p.name {
            case "Claude": Claude.fetch(into: p, done: finish)
            case "Codex": Codex.fetch(into: p, done: finish)
            default: group.leave()
            }
        }
        group.notify(queue: .main) {
            self.fetching = false
            self.updateTitle()
            self.relayoutIfVisible()
        }
    }

    var allProviderNames: [String] { providers.map(\.name) }

    func updateTitle() {
        let shown = MenuBarPrefs.shown(all: allProviderNames)
        var parts: [String] = []
        for p in providers where shown.contains(p.name) {
            if p.name == "Claude" && !Claude.loggedIn {
                parts.append("\(p.symbol)–")
            } else if let w = p.windows.first {
                parts.append("\(p.symbol)\(Int(w.remaining.rounded()))%")
            } else if p.error != nil {
                parts.append("\(p.symbol)!")
            }
        }
        statusItem.button?.title = parts.isEmpty ? "✳" : parts.joined(separator: "  ")
    }

    // MARK: 面板开关

    @objc func togglePanel() {
        if panel.isVisible { closePanel() } else { openPanel() }
    }

    func openPanel() {
        layoutPanel()
        panel.makeKeyAndOrderFront(nil)
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.closePanel()
        }
        refresh(force: false)
    }

    func closePanel() {
        panel.orderOut(nil)
        if let m = clickMonitor { NSEvent.removeMonitor(m); clickMonitor = nil }
    }

    func relayoutIfVisible() { if panel.isVisible { layoutPanel() } }

    func layoutPanel() {
        // 深色模式用更通透的 hudWindow 材质,浅色用 popover
        let dark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        effectView.material = dark ? .hudWindow : .popover

        let content = buildContent()
        let size = content.frame.size
        panel.setContentSize(size)
        effectView.frame = NSRect(origin: .zero, size: size)
        let border = BorderView(frame: NSRect(origin: .zero, size: size))
        effectView.subviews = [content, border]
        content.frame.origin = .zero

        if let btn = statusItem.button, let w = btn.window {
            let f = w.frame
            var x = f.midX - size.width / 2
            if let vis = w.screen?.visibleFrame {
                x = min(max(x, vis.minX + 8), vis.maxX - size.width - 8)
            }
            panel.setFrameOrigin(NSPoint(x: x, y: f.minY - size.height - 6))
        }
    }

    // MARK: 面板内容

    func buildContent() -> NSView {
        var blocks: [NSView] = []
        for (i, p) in providers.enumerated() {
            if i > 0 { blocks.append(separatorRow()) }
            blocks.append(headerRow(p))
            if p.name == "Claude" && !Claude.loggedIn {
                blocks.append(loginRow())
                continue
            }
            if p.loading && p.windows.isEmpty { blocks.append(infoRow(L("loading"))) }
            for w in p.windows { blocks.append(usageRow(w)) }
            if let err = p.error { blocks.append(infoRow("⚠️ \(err)", color: .systemOrange)) }
        }
        blocks.append(footerRow())

        let topPad: CGFloat = 12, bottomPad: CGFloat = 6
        let totalH = blocks.reduce(0) { $0 + $1.frame.height } + topPad + bottomPad
        let root = FlippedView(frame: NSRect(x: 0, y: 0, width: kPanelWidth, height: totalH))
        var y = topPad
        for b in blocks {
            b.setFrameOrigin(NSPoint(x: 0, y: y))
            root.addSubview(b)
            y += b.frame.height
        }
        return root
    }

    func headerRow(_ p: ProviderState) -> NSView {
        let v = FlippedView(frame: NSRect(x: 0, y: 0, width: kPanelWidth, height: 34))
        let name = label(p.name, size: 14, weight: .semibold)
        name.setFrameOrigin(NSPoint(x: 18, y: 8))
        v.addSubview(name)
        if !p.plan.isEmpty {
            let badge = label(p.plan.uppercased(), size: 9, weight: .bold, color: .secondaryLabelColor)
            // 药丸与服务商名按中线对齐,而不是各自用固定 y
            let pillH: CGFloat = 16
            let pill = NSView(frame: NSRect(x: name.frame.maxX + 8,
                                            y: (name.frame.midY - pillH / 2).rounded(),
                                            width: badge.frame.width + 14, height: pillH))
            pill.wantsLayer = true
            pill.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.1).cgColor
            pill.layer?.cornerRadius = pillH / 2
            badge.setFrameOrigin(NSPoint(x: 7, y: ((pillH - badge.frame.height) / 2).rounded()))
            pill.addSubview(badge)
            v.addSubview(pill)
        }
        return v
    }

    func usageRow(_ w: UsageWindow) -> NSView {
        let v = FlippedView(frame: NSRect(x: 0, y: 0, width: kPanelWidth, height: 58))
        let title = label(L(w.label), size: 13)   // w.label 是 i18n key
        title.setFrameOrigin(NSPoint(x: 18, y: 6))
        v.addSubview(title)

        let pct = label(String(format: L("remaining_fmt"), Int(w.remaining.rounded())),
                        size: 13, weight: .semibold, color: remainColor(w.remaining), mono: true)
        pct.setFrameOrigin(NSPoint(x: kPanelWidth - 18 - pct.frame.width, y: 6))
        v.addSubview(pct)

        let bar = BarView(frame: NSRect(x: 18, y: 29, width: kPanelWidth - 36, height: 6))
        bar.remaining = w.remaining
        v.addSubview(bar)

        var caption = String(format: L("used_fmt"), Int(w.utilization.rounded()))
        if let d = w.resetsAt {
            let f = DateFormatter()
            f.locale = Locale(identifier: L("locale_id"))
            if Calendar.current.isDateInToday(d) {
                f.dateFormat = "HH:mm"
                caption += " · " + String(format: L("resets_today_fmt"), f.string(from: d))
            } else {
                f.dateFormat = L("date_fmt")
                caption += " · " + String(format: L("resets_fmt"), f.string(from: d))
            }
        }
        let cap = label(caption, size: 11, color: .secondaryLabelColor, mono: true)
        cap.setFrameOrigin(NSPoint(x: 18, y: 41))
        v.addSubview(cap)
        return v
    }

    func infoRow(_ text: String, color: NSColor = .secondaryLabelColor) -> NSView {
        let v = FlippedView(frame: NSRect(x: 0, y: 0, width: kPanelWidth, height: 24))
        let l = label(text, size: 11, color: color)
        l.setFrameOrigin(NSPoint(x: 18, y: 4))
        v.addSubview(l)
        return v
    }

    func separatorRow() -> NSView {
        let v = FlippedView(frame: NSRect(x: 0, y: 0, width: kPanelWidth, height: 13))
        let line = HairlineView(frame: NSRect(x: 18, y: 6, width: kPanelWidth - 36, height: 1))
        v.addSubview(line)
        return v
    }

    func loginRow() -> NSView {
        let v = FlippedView(frame: NSRect(x: 0, y: 0, width: kPanelWidth, height: 44))
        let b = NSButton(title: L("login_claude"), target: self, action: #selector(loginClaude))
        b.bezelStyle = .rounded
        b.controlSize = .regular
        b.sizeToFit()
        b.setFrameOrigin(NSPoint(x: 18, y: 6))
        v.addSubview(b)
        return v
    }

    func iconButton(_ symbol: String, _ action: Selector, tip: String) -> NSButton {
        let img = NSImage(systemSymbolName: symbol, accessibilityDescription: tip)
            ?? NSImage(named: NSImage.actionTemplateName)!
        let b = NSButton(image: img, target: self, action: action)
        b.isBordered = false
        b.contentTintColor = .secondaryLabelColor
        b.toolTip = tip
        b.setFrameSize(NSSize(width: 26, height: 26))
        return b
    }

    func footerRow() -> NSView {
        let v = FlippedView(frame: NSRect(x: 0, y: 0, width: kPanelWidth, height: 46))
        v.addSubview(HairlineView(frame: NSRect(x: 18, y: 0, width: kPanelWidth - 36, height: 1)))

        var status = ""
        if fetching { status = L("refreshing") }
        else if let t = providers.compactMap(\.updatedAt).max() {
            let f = DateFormatter(); f.dateFormat = "HH:mm"
            status = String(format: L("updated_fmt"), f.string(from: t))
        }
        let mid: CGFloat = 23.5   // 底栏统一中线,所有控件按各自高度居中
        let s = label(status, size: 11, color: .tertiaryLabelColor, mono: true)
        s.setFrameOrigin(NSPoint(x: 18, y: (mid - s.frame.height / 2).rounded()))
        v.addSubview(s)

        let refresh = iconButton("arrow.clockwise", #selector(refreshAll), tip: L("refresh_now"))
        refresh.setFrameOrigin(NSPoint(x: kPanelWidth - 18 - 26,
                                       y: (mid - refresh.frame.height / 2).rounded()))
        v.addSubview(refresh)

        let gear = iconButton("gearshape", #selector(showSettings(_:)), tip: L("settings"))
        gear.setFrameOrigin(NSPoint(x: refresh.frame.minX - 32, y: (mid - gear.frame.height / 2).rounded()))
        v.addSubview(gear)
        return v
    }

    // 齿轮设置:菜单栏显示哪几家 · 语言 · 开机自启
    @objc func showSettings(_ sender: NSButton) {
        let menu = NSMenu()

        let header = NSMenuItem(title: L("menubar_section"), action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        let shown = MenuBarPrefs.shown(all: allProviderNames)
        for p in providers {
            let item = NSMenuItem(title: "    \(p.symbol)  \(p.name)",
                                  action: #selector(toggleProviderInMenuBar(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = p.name
            item.state = shown.contains(p.name) ? .on : .off
            // 最后一项不允许取消,否则菜单栏会空掉
            item.isEnabled = !(item.state == .on && shown.count == 1)
            menu.addItem(item)
        }

        menu.addItem(.separator())

        // 语言子菜单
        let langItem = NSMenuItem(title: L("language"), action: nil, keyEquivalent: "")
        let langMenu = NSMenu()
        for l in Lang.allCases {
            let li = NSMenuItem(title: l.display, action: #selector(langChanged(_:)), keyEquivalent: "")
            li.target = self
            li.representedObject = l.rawValue
            li.state = (l == currentLang) ? .on : .off
            langMenu.addItem(li)
        }
        langItem.submenu = langMenu
        menu.addItem(langItem)

        // 开机自启
        let auto = NSMenuItem(title: L("autostart_tip"), action: #selector(toggleLaunchAtLogin),
                              keyEquivalent: "")
        auto.target = self
        auto.state = launchAgentInstalled() ? .on : .off
        menu.addItem(auto)

        menu.addItem(.separator())
        let quit = NSMenuItem(title: L("quit"), action: #selector(quitApp), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        menu.popUp(positioning: nil,
                   at: NSPoint(x: 0, y: sender.bounds.height + 4), in: sender)
    }

    @objc func toggleProviderInMenuBar(_ sender: NSMenuItem) {
        guard let name = sender.representedObject as? String else { return }
        MenuBarPrefs.toggle(name, all: allProviderNames)
        updateTitle()
    }

    @objc func langChanged(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let l = Lang(rawValue: raw) else { return }
        setLang(l)
        relayoutIfVisible()
        updateTitle()
    }

    @objc func quitApp() { NSApp.terminate(nil) }

    // MARK: 登录 Claude

    @objc func loginClaude() {
        let url = Claude.beginLogin()   // 先生成参数,再起本地回调服务器
        if let err = callbackServer.start(onCode: { [weak self] code, state in
            guard let self else { return }
            self.callbackServer.stop()
            Claude.completeLogin(code: code, state: state) { err in
                DispatchQueue.main.async {
                    if let err {
                        NSApp.activate(ignoringOtherApps: true)
                        let a = NSAlert()
                        a.messageText = L("login_failed")
                        a.informativeText = err
                        a.runModal()
                    } else {
                        self.refreshAll()
                    }
                }
            }
        }) {
            NSApp.activate(ignoringOtherApps: true)
            let a = NSAlert()
            a.messageText = L("cb_fail_title")
            a.informativeText = err
            a.runModal()
            return
        }
        NSWorkspace.shared.open(url)
    }

    // MARK: 开机自启 (LaunchAgent)

    var agentPlistPath: String {
        (NSHomeDirectory() as NSString).appendingPathComponent("Library/LaunchAgents/\(kAgentLabel).plist")
    }
    func launchAgentInstalled() -> Bool { FileManager.default.fileExists(atPath: agentPlistPath) }

    func installLaunchAgent() {
        let exe = Bundle.main.executablePath ?? CommandLine.arguments[0]
        let plist: [String: Any] = ["Label": kAgentLabel, "ProgramArguments": [exe], "RunAtLoad": true]
        let dir = (agentPlistPath as NSString).deletingLastPathComponent
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        (try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0))
            .map { try? $0.write(to: URL(fileURLWithPath: agentPlistPath)) }
    }

    // 首次运行默认开启;之后完全尊重用户在设置里的选择
    func setUpLaunchAtLoginDefault() {
        let key = "AutoStartInitialized"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        if !launchAgentInstalled() { installLaunchAgent() }
    }

    @objc func toggleLaunchAtLogin() {
        if launchAgentInstalled() {
            try? FileManager.default.removeItem(atPath: agentPlistPath)
        } else {
            installLaunchAgent()
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
