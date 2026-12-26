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
    "not_started": [.zh: "尚未开始计时", .en: "not started yet", .es: "aún sin iniciar"],
    "date_fmt": [.zh: "M月d日 HH:mm", .en: "MMM d, HH:mm", .es: "d MMM, HH:mm"],
    "locale_id": [.zh: "zh_CN", .en: "en_US", .es: "es_ES"],
    "loading": [.zh: "加载中…", .en: "Loading…", .es: "Cargando…"],
    "login_claude": [.zh: "登录 Claude", .en: "Sign in to Claude", .es: "Iniciar sesión en Claude"],
    "login_claude_menu": [.zh: "登录 Claude…", .en: "Sign in to Claude…", .es: "Iniciar sesión en Claude…"],
    "reauth_claude_menu": [.zh: "重新登录 Claude…", .en: "Re-authenticate Claude…", .es: "Reautenticar Claude…"],
    "updated_fmt": [.zh: "更新于 %@", .en: "Updated %@", .es: "Actualizado %@"],
    "refreshing": [.zh: "刷新中…", .en: "Refreshing…", .es: "Actualizando…"],
    "autostart_tip": [.zh: "开机自启", .en: "Launch at login", .es: "Iniciar al arrancar"],
    "quit": [.zh: "退出", .en: "Quit", .es: "Salir"],
    "settings": [.zh: "设置", .en: "Settings", .es: "Ajustes"],
    "menubar_section": [.zh: "显示服务商", .en: "Show providers", .es: "Mostrar servicios"],
    "tokens_title": [.zh: "Token 用量", .en: "Token usage", .es: "Uso de tokens"],
    "period_today": [.zh: "今天", .en: "Today", .es: "Hoy"],
    "period_week": [.zh: "近 7 天", .en: "Last 7 days", .es: "Últimos 7 días"],
    "period_month": [.zh: "近 30 天", .en: "Last 30 days", .es: "Últimos 30 días"],
    "period_year": [.zh: "近一年", .en: "Last year", .es: "Último año"],
    "tok_out": [.zh: "输出", .en: "output", .es: "salida"],
    "tok_in": [.zh: "输入", .en: "input", .es: "entrada"],
    "tok_cache": [.zh: "缓存", .en: "cache", .es: "caché"],
    "tok_cache_w": [.zh: "缓存写入", .en: "cache write", .es: "escritura caché"],
    "tok_cache_r": [.zh: "缓存读取", .en: "cache read", .es: "lectura caché"],
    "chart_kind": [.zh: "图表类型", .en: "Chart type", .es: "Tipo de gráfico"],
    "others": [.zh: "其他", .en: "Others", .es: "Otros"],
    "tokens_none": [.zh: "该时段没有本地记录", .en: "No local records for this period", .es: "Sin registros locales en este periodo"],
    "scan_interval": [.zh: "统计刷新频率", .en: "Stats refresh interval", .es: "Frecuencia de análisis"],
    "iv_h4": [.zh: "每 4 小时", .en: "Every 4 hours", .es: "Cada 4 horas"],
    "iv_h12": [.zh: "每 12 小时", .en: "Every 12 hours", .es: "Cada 12 horas"],
    "iv_h24": [.zh: "每 24 小时", .en: "Every 24 hours", .es: "Cada 24 horas"],
    "iv_h48": [.zh: "每 48 小时", .en: "Every 48 hours", .es: "Cada 48 horas"],
    "iv_d7": [.zh: "每 7 天", .en: "Every 7 days", .es: "Cada 7 días"],
    "scanned_fmt": [.zh: "更新于 %@", .en: "updated %@", .es: "actualizado %@"],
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
                if msg.contains("rate_limit") {
                    completion(nil, L("refresh_rl"))
                } else {
                    // refresh token 是真的失效了(不是限流),留着旧凭证只会让
                    // loggedIn 一直判 true、登录按钮永远不出现——直接清掉,
                    // 面板会自动切回"登录 Claude"的入口
                    logout()
                    completion(nil, L("relogin"))
                }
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

// MARK: - 本周 Token 统计(读 Claude Code 本地会话日志,不联网)

enum StatPeriod: String, CaseIterable {
    case today, week, month, year

    // 「今天」按本地自然日算(从今天 0 点起),其余按滚动天数
    func cutoff(_ now: Date = Date()) -> Date {
        switch self {
        case .today: return Calendar.current.startOfDay(for: now)
        case .week:  return now.addingTimeInterval(-7 * 86400)
        case .month: return now.addingTimeInterval(-30 * 86400)
        case .year:  return now.addingTimeInterval(-365 * 86400)
        }
    }
    // 今天按小时分桶,其余按天
    var bucketsByHour: Bool { self == .today }
    var label: String { L("period_" + rawValue) }
}

var currentPeriod: StatPeriod = {
    if let s = UserDefaults.standard.string(forKey: "StatPeriod"), let p = StatPeriod(rawValue: s) {
        return p
    }
    return .week
}()

func setPeriod(_ p: StatPeriod) {
    currentPeriod = p
    UserDefaults.standard.set(p.rawValue, forKey: "StatPeriod")
}

// 扫描日志有成本,所以间隔可配;默认每 24 小时一次
enum ScanInterval: String, CaseIterable {
    case h4, h12, h24, h48, d7
    var seconds: TimeInterval {
        switch self {
        case .h4:  return 4 * 3600
        case .h12: return 12 * 3600
        case .h24: return 24 * 3600
        case .h48: return 48 * 3600
        case .d7:  return 7 * 24 * 3600
        }
    }
    var label: String { L("iv_" + rawValue) }
}

var currentScanInterval: ScanInterval = {
    if let s = UserDefaults.standard.string(forKey: "ScanInterval"),
       let i = ScanInterval(rawValue: s) { return i }
    return .h24
}()

func setScanInterval(_ i: ScanInterval) {
    currentScanInterval = i
    UserDefaults.standard.set(i.rawValue, forKey: "ScanInterval")
}

enum TokenStats {
    struct Totals {
        var input = 0, output = 0, cacheCreate = 0, cacheRead = 0
        var daily: [String: Int] = [:]      // "yyyy-MM-dd" → 当天 token 总量
        var byProject: [String: Int] = [:]  // 项目名 → token 总量
        var total: Int { input + output + cacheCreate + cacheRead }
        var isEmpty: Bool { total == 0 }
    }

    static private let root = NSHomeDirectory() + "/.claude/projects"

    // 日志目录的指纹:最新修改时间 + 文件总大小。
    // 只要没有新的会话写入,指纹不变,就完全不必重扫(21 个文件取属性 ≈ 1ms)。
    private static func fingerprint() -> String {
        let fm = FileManager.default
        guard let files = fm.enumerator(atPath: root) else { return "none" }
        var latest: TimeInterval = 0
        var bytes = 0
        for case let rel as String in files where rel.hasSuffix(".jsonl") {
            guard let a = try? fm.attributesOfItem(atPath: root + "/" + rel) else { continue }
            if let m = a[.modificationDate] as? Date { latest = max(latest, m.timeIntervalSince1970) }
            bytes += (a[.size] as? NSNumber)?.intValue ?? 0
        }
        return "\(Int(latest))-\(bytes)"
    }

    // v2:分桶从 UTC 改为本地时间,旧缓存的键不再兼容,换 key 直接作废
    private static func defaultsKey(_ p: StatPeriod) -> String { "TokenStats2_" + p.rawValue }

    private struct Entry { let totals: Totals; let fingerprint: String; let scannedAt: Date; let cutoffDay: String }

    private static let dayKeyFmt: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    private static func todayKey() -> String { dayKeyFmt.string(from: Date()) }

    private static func load(_ p: StatPeriod) -> Entry? {
        guard let d = UserDefaults.standard.dictionary(forKey: defaultsKey(p)),
              let fp = d["fp"] as? String,
              let at = (d["at"] as? NSNumber)?.doubleValue else { return nil }
        var t = Totals()
        t.input = (d["in"] as? NSNumber)?.intValue ?? 0
        t.output = (d["out"] as? NSNumber)?.intValue ?? 0
        t.cacheCreate = (d["cc"] as? NSNumber)?.intValue ?? 0
        t.cacheRead = (d["cr"] as? NSNumber)?.intValue ?? 0
        t.daily = (d["daily"] as? [String: Int]) ?? [:]
        t.byProject = (d["proj"] as? [String: Int]) ?? [:]
        // 旧缓存(升级前写入的)没有这个字段,当作"过期"处理,自然触发重扫
        let cutoffDay = (d["day"] as? String) ?? ""
        return Entry(totals: t, fingerprint: fp, scannedAt: Date(timeIntervalSince1970: at), cutoffDay: cutoffDay)
    }

    private static func save(_ e: Entry, _ p: StatPeriod) {
        UserDefaults.standard.set([
            "in": e.totals.input, "out": e.totals.output,
            "cc": e.totals.cacheCreate, "cr": e.totals.cacheRead,
            "daily": e.totals.daily, "proj": e.totals.byProject,
            "fp": e.fingerprint, "at": e.scannedAt.timeIntervalSince1970, "day": e.cutoffDay,
        ] as [String: Any], forKey: defaultsKey(p))
    }

    static func lastScan(_ p: StatPeriod) -> Date? { load(p)?.scannedAt }

    /// force = true 时立即重扫(手动点 ↻ 或切换时段);
    /// 否则距上次扫描不足设定间隔就直接用缓存,连磁盘都不碰。
    static func totals(_ period: StatPeriod, force: Bool = false,
                       completion: @escaping (Totals) -> Void) {
        let existing = load(period)
        let today = todayKey()
        // "今天"这个时段的统计口径在午夜会整体跳变(昨天的"今天"和今天的"今天"
        // 是两码事),所以缓存是不是同一个自然日算的,比"过了多久"更重要——
        // 哪怕间隔设的是 7 天,跨天了也必须重扫,否则午夜后会一直显示昨天存的
        // (甚至是当天还没有数据时存的空)结果。
        let dayCrossed = period == .today && existing?.cutoffDay != today

        if !force, !dayCrossed, let e = existing,
           Date().timeIntervalSince(e.scannedAt) < currentScanInterval.seconds {
            completion(e.totals); return
        }
        DispatchQueue.global(qos: .utility).async {
            let fp = fingerprint()
            // 间隔到了,但日志压根没变 —— 跳过 47MB 的读取,只把时间戳往后推
            // (跨天时即使指纹没变,统计窗口也已经换了,必须老老实实重扫)
            if !dayCrossed, let e = existing, e.fingerprint == fp {
                let renewed = Entry(totals: e.totals, fingerprint: fp, scannedAt: Date(), cutoffDay: today)
                DispatchQueue.main.async {
                    save(renewed, period)
                    completion(e.totals)
                }
                return
            }
            let t = scan(period: period)
            DispatchQueue.main.async {
                save(Entry(totals: t, fingerprint: fp, scannedAt: Date(), cutoffDay: today), period)
                completion(t)
            }
        }
    }

    // 日志可能有几十 MB,全部转成 Swift String 再逐行处理会慢一个数量级,
    // 所以在字节层面切行、先做子串预筛,只对候选行做 JSON 解析。
    private static func scan(period: StatPeriod) -> Totals {
        var t = Totals()
        let root = NSHomeDirectory() + "/.claude/projects"
        let fm = FileManager.default
        guard let files = fm.enumerator(atPath: root) else { return t }
        let cutoffDate = period.cutoff()

        // 日志里的时间戳是定长 UTC ISO 串,按字典序比较即可先做粗筛,
        // 省掉绝大多数行的日期解析
        let utc = DateFormatter()
        utc.locale = Locale(identifier: "en_US_POSIX")
        utc.timeZone = TimeZone(identifier: "UTC")
        utc.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        let cutoffStr = utc.string(from: cutoffDate)

        // 分桶必须用本地时间:直接截取 UTC 串的前 10 位,在非零时区会把
        // 数据算到错误的日期上(例如 UTC+12 时,本地一整个上午都算作前一天)
        let localKey = DateFormatter()
        localKey.locale = Locale(identifier: "en_US_POSIX")
        localKey.dateFormat = period.bucketsByHour ? "HH" : "yyyy-MM-dd"

        let needle = Data("\"usage\"".utf8)
        let newline = UInt8(0x0A)
        var seen = Set<String>()

        for case let rel as String in files where rel.hasSuffix(".jsonl") {
            let path = root + "/" + rel
            // 整个文件都早于窗口就跳过,省下大量 IO
            if let attrs = try? fm.attributesOfItem(atPath: path),
               let mod = attrs[.modificationDate] as? Date, mod < cutoffDate { continue }
            guard let data = fm.contents(atPath: path) else { continue }

            var start = data.startIndex
            while start < data.endIndex {
                let end = data[start...].firstIndex(of: newline) ?? data.endIndex
                defer { start = end < data.endIndex ? data.index(after: end) : data.endIndex }
                guard end > start else { continue }
                let line = data[start..<end]
                guard line.range(of: needle) != nil else { continue }
                guard let obj = try? JSONSerialization.jsonObject(with: line) as? [String: Any],
                      let ts = obj["timestamp"] as? String, ts >= cutoffStr,
                      let msg = obj["message"] as? [String: Any],
                      let usage = msg["usage"] as? [String: Any]
                else { continue }
                // 同一条回复可能多次落盘,按消息 id 去重
                if let id = msg["id"] as? String {
                    if seen.contains(id) { continue }
                    seen.insert(id)
                }
                func v(_ k: String) -> Int { (usage[k] as? NSNumber)?.intValue ?? 0 }
                let i = v("input_tokens"), o = v("output_tokens")
                let cc = v("cache_creation_input_tokens"), cr = v("cache_read_input_tokens")
                t.input += i; t.output += o; t.cacheCreate += cc; t.cacheRead += cr
                let sum = i + o + cc + cr
                if let d = utc.date(from: String(ts.prefix(19))) {
                    t.daily[localKey.string(from: d), default: 0] += sum
                }
                // cwd 里是完整路径,只取最后一段作为项目名(不暴露上级目录)
                if let cwd = obj["cwd"] as? String {
                    let name = (cwd as NSString).lastPathComponent
                    if !name.isEmpty { t.byProject[name, default: 0] += sum }
                }
            }
        }
        return t
    }
}

// 把按天累计的数据整理成图表用的序列:
// 近 7 天 / 近 30 天 → 每天一根;近一年 → 每月一根
func tokenSeries(_ daily: [String: Int], period: StatPeriod) -> [(label: String, value: Int)] {
    let cal = Calendar.current
    let df = DateFormatter()
    df.locale = Locale(identifier: "en_US_POSIX")

    // 今天:按小时铺满到当前这一小时
    if period == .today {
        let nowHour = cal.component(.hour, from: Date())
        return (0...nowHour).map { h in
            let key = String(format: "%02d", h)
            return (h % 3 == 0 ? "\(h)" : "", daily[key] ?? 0)
        }
    }

    df.timeZone = TimeZone.current

    if period == .year {
        df.dateFormat = "yyyy-MM"
        var monthly: [String: Int] = [:]  // daily 的键已是本地日期
        for (day, v) in daily { monthly[String(day.prefix(7)), default: 0] += v }
        return (0..<12).reversed().compactMap { back in
            guard let d = cal.date(byAdding: .month, value: -back, to: Date()) else { return nil }
            let key = df.string(from: d)
            let short = DateFormatter()
            short.locale = Locale(identifier: L("locale_id"))
            short.dateFormat = "M"
            return (short.string(from: d), monthly[key] ?? 0)
        }
    }

    df.dateFormat = "yyyy-MM-dd"
    let days = period == .week ? 7 : 30
    return (0..<days).reversed().compactMap { back in
        guard let d = cal.date(byAdding: .day, value: -back, to: Date()) else { return nil }
        let short = DateFormatter()
        short.locale = Locale(identifier: L("locale_id"))
        short.dateFormat = "d"
        return (short.string(from: d), daily[df.string(from: d)] ?? 0)
    }
}

enum ChartKind: String, CaseIterable {
    case bar, line, pie
    var symbol: String {
        switch self {
        case .bar:  return "chart.bar.fill"
        case .line: return "chart.xyaxis.line"
        case .pie:  return "chart.pie.fill"
        }
    }
}

var currentChart: ChartKind = {
    if let s = UserDefaults.standard.string(forKey: "ChartKind"),
       let k = ChartKind(rawValue: s) { return k }
    return .bar
}()

func setChart(_ k: ChartKind) {
    currentChart = k
    UserDefaults.standard.set(k.rawValue, forKey: "ChartKind")
}

// 饼图配色,深浅色下都能分辨
func compositionColors() -> [NSColor] {
    [dynColor(NSColor(srgbRed: 0.20, green: 0.47, blue: 0.90, alpha: 1),
              NSColor(srgbRed: 0.45, green: 0.68, blue: 1.00, alpha: 1)),
     dynColor(NSColor(srgbRed: 0.11, green: 0.63, blue: 0.58, alpha: 1),
              NSColor(srgbRed: 0.36, green: 0.83, blue: 0.76, alpha: 1)),
     dynColor(NSColor(srgbRed: 0.55, green: 0.35, blue: 0.83, alpha: 1),
              NSColor(srgbRed: 0.76, green: 0.60, blue: 0.98, alpha: 1)),
     dynColor(NSColor(srgbRed: 0.90, green: 0.55, blue: 0.15, alpha: 1),
              NSColor(srgbRed: 1.00, green: 0.74, blue: 0.36, alpha: 1)),
     dynColor(NSColor(srgbRed: 0.83, green: 0.33, blue: 0.45, alpha: 1),
              NSColor(srgbRed: 0.98, green: 0.55, blue: 0.66, alpha: 1)),
     dynColor(NSColor(srgbRed: 0.55, green: 0.60, blue: 0.70, alpha: 1),
              NSColor(srgbRed: 0.62, green: 0.68, blue: 0.78, alpha: 1))]
}

// 饼图展示各项目的占比:输出/输入/缓存的构成几乎恒定(缓存读取占 97%),
// 看不出信息;按项目拆分才知道额度花在哪儿了。
func projectSlices(_ t: TokenStats.Totals, maxSlices: Int = 5) -> [(String, Int)] {
    let sorted = t.byProject.sorted { $0.value > $1.value }
    guard sorted.count > maxSlices else { return sorted.map { ($0.key, $0.value) } }
    var out = sorted.prefix(maxSlices).map { ($0.key, $0.value) }
    let rest = sorted.dropFirst(maxSlices).reduce(0) { $0 + $1.value }
    if rest > 0 { out.append((L("others"), rest)) }
    return out
}

// 三合一图表:柱状/折线看趋势,饼图看构成
final class ChartView: NSView {
    var kind: ChartKind = .bar
    var series: [(label: String, value: Int)] = []
    var totals: TokenStats.Totals?
    var showEveryNthLabel = 1

    private let labelH: CGFloat = 12

    override func draw(_ dirtyRect: NSRect) {
        switch kind {
        case .bar:  drawBars()
        case .line: drawLine()
        case .pie:  drawPie()
        }
    }

    private func xLabels(slotWidth: CGFloat, gap: CGFloat) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 8, weight: .regular),
            .foregroundColor: NSColor.tertiaryLabelColor,
        ]
        for (i, p) in series.enumerated() {
            guard i % showEveryNthLabel == 0 || i == series.count - 1 else { continue }
            let s = p.label as NSString
            let sz = s.size(withAttributes: attrs)
            guard sz.width <= slotWidth + gap * 2 else { continue }
            // 首尾标签会顶出画布,夹一下边界
            let raw = CGFloat(i) * (slotWidth + gap) + (slotWidth - sz.width) / 2
            let x = min(max(raw, 0), bounds.width - sz.width)
            s.draw(at: NSPoint(x: x, y: 0), withAttributes: attrs)
        }
    }

    // 柱状图:最高的一根用强调色,其余淡一档;零值画一条底线表示"当天没用"
    private func drawBars() {
        guard !series.isEmpty else { return }
        let chartH = bounds.height - labelH
        let maxV = max(series.map(\.value).max() ?? 0, 1)
        let n = CGFloat(series.count)
        let gap: CGFloat = n > 12 ? 1.5 : 4
        let bw = (bounds.width - gap * (n - 1)) / n
        let accent = NSColor.controlAccentColor

        for (i, p) in series.enumerated() {
            let x = CGFloat(i) * (bw + gap)
            let isMax = p.value == maxV && p.value > 0
            let h = p.value > 0 ? max(CGFloat(p.value) / CGFloat(maxV) * (chartH - 2), 2) : 1.5
            (p.value > 0 ? accent.withAlphaComponent(isMax ? 1.0 : 0.45)
                         : NSColor.labelColor.withAlphaComponent(0.15)).setFill()
            let r = min(bw / 2, 2.5)
            NSBezierPath(roundedRect: NSRect(x: x, y: labelH, width: bw, height: h),
                         xRadius: r, yRadius: r).fill()
        }
        xLabels(slotWidth: bw, gap: gap)
    }

    // 折线图:面积填充 + 折线 + 端点,最高点标一个实心点
    private func drawLine() {
        guard series.count > 1 else { drawBars(); return }
        let chartH = bounds.height - labelH
        let maxV = max(series.map(\.value).max() ?? 0, 1)
        let n = CGFloat(series.count)
        let step = bounds.width / max(n - 1, 1)
        let accent = NSColor.controlAccentColor

        func pt(_ i: Int) -> NSPoint {
            NSPoint(x: CGFloat(i) * step,
                    y: labelH + 1 + CGFloat(series[i].value) / CGFloat(maxV) * (chartH - 4))
        }
        let area = NSBezierPath()
        area.move(to: NSPoint(x: 0, y: labelH))
        for i in series.indices { area.line(to: pt(i)) }
        area.line(to: NSPoint(x: bounds.width, y: labelH))
        area.close()
        accent.withAlphaComponent(0.16).setFill()
        area.fill()

        let line = NSBezierPath()
        line.move(to: pt(0))
        for i in series.indices.dropFirst() { line.line(to: pt(i)) }
        line.lineWidth = 1.6
        line.lineJoinStyle = .round
        accent.setStroke()
        line.stroke()

        if let maxIdx = series.firstIndex(where: { $0.value == maxV }), maxV > 0 {
            let c = pt(maxIdx)
            accent.setFill()
            NSBezierPath(ovalIn: NSRect(x: c.x - 2.5, y: c.y - 2.5, width: 5, height: 5)).fill()
        }
        xLabels(slotWidth: step, gap: 0)
    }

    // 饼图(环形):左边圆环,右边图例
    private func drawPie() {
        guard let t = totals, t.total > 0 else { return }
        let parts = projectSlices(t)
        guard !parts.isEmpty else { return }
        let grand = max(parts.reduce(0) { $0 + $1.1 }, 1)
        let colors = compositionColors()
        let r = min(bounds.height, 62) / 2 - 2
        let c = NSPoint(x: r + 2, y: bounds.height / 2)

        // 画成圆环:每一段是"外弧 + 内弧"围成的扇环,
        // 这样中间天然是空的,不必再去挖洞(挖洞在半透明面板上会露出底色)
        let rIn = r * 0.58
        var angle: CGFloat = 90
        for (i, p) in parts.enumerated() where p.1 > 0 {
            let sweep = CGFloat(p.1) / CGFloat(grand) * 360
            let path = NSBezierPath()
            path.appendArc(withCenter: c, radius: r, startAngle: angle,
                           endAngle: angle - sweep, clockwise: true)
            path.appendArc(withCenter: c, radius: rIn, startAngle: angle - sweep,
                           endAngle: angle, clockwise: false)
            path.close()
            colors[i % colors.count].setFill()
            path.fill()
            angle -= sweep
        }

        // 图例
        let font = NSFont.systemFont(ofSize: 10)
        let numFont = NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .medium)
        var y = bounds.height - 13
        let legendX = c.x + r + 14
        for (i, p) in parts.enumerated() {
            guard p.1 > 0 else { continue }
            colors[i % colors.count].setFill()
            NSBezierPath(roundedRect: NSRect(x: legendX, y: y + 2.5, width: 7, height: 7),
                         xRadius: 2, yRadius: 2).fill()
            let pct = Int((Double(p.1) / Double(grand) * 100).rounded())
            let s = "\(fmtTokens(p.1))  \(pct)%" as NSString
            let sz = s.size(withAttributes: [.font: numFont])
            s.draw(at: NSPoint(x: bounds.width - sz.width, y: y),
                   withAttributes: [.font: numFont, .foregroundColor: NSColor.labelColor])
            // 项目名放在色块和数字之间,过长就截断,避免压到右侧数字
            let nameMax = bounds.width - sz.width - (legendX + 12) - 8
            var nm = p.0
            var ns = (nm as NSString).size(withAttributes: [.font: font])
            while ns.width > nameMax && nm.count > 4 {
                nm = String(nm.prefix(nm.count - 2)) + "…"
                ns = (nm as NSString).size(withAttributes: [.font: font])
            }
            (nm as NSString).draw(at: NSPoint(x: legendX + 12, y: y),
                                  withAttributes: [.font: font,
                                                   .foregroundColor: NSColor.secondaryLabelColor])
            y -= 14
        }
    }
}

func fmtTokens(_ n: Int) -> String {
    if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1e6) }
    if n >= 10_000 { return String(format: "%.0fK", Double(n) / 1e3) }
    if n >= 1_000 { return String(format: "%.1fK", Double(n) / 1e3) }
    return "\(n)"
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
    if remaining >= 40 { return .systemGreen }
    if remaining >= 10 { return .systemOrange }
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

// 随深浅色模式切换的颜色
func dynColor(_ light: NSColor, _ dark: NSColor) -> NSColor {
    NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light }
}

// 套餐徽章配色:等级越高越"贵" —— 免费灰 · Plus 银蓝 · Pro 金 · 顶级紫
func planStyle(_ plan: String) -> (fg: NSColor, bg: NSColor) {
    switch plan.lowercased() {
    case "max", "team", "business", "enterprise":
        return (dynColor(NSColor(srgbRed: 0.44, green: 0.22, blue: 0.72, alpha: 1),
                         NSColor(srgbRed: 0.79, green: 0.65, blue: 1.00, alpha: 1)),
                dynColor(NSColor(srgbRed: 0.44, green: 0.22, blue: 0.72, alpha: 0.13),
                         NSColor(srgbRed: 0.79, green: 0.65, blue: 1.00, alpha: 0.20)))
    case "pro":
        return (dynColor(NSColor(srgbRed: 0.62, green: 0.45, blue: 0.00, alpha: 1),
                         NSColor(srgbRed: 0.99, green: 0.81, blue: 0.35, alpha: 1)),
                dynColor(NSColor(srgbRed: 0.85, green: 0.63, blue: 0.05, alpha: 0.18),
                         NSColor(srgbRed: 0.99, green: 0.81, blue: 0.35, alpha: 0.20)))
    case "plus":
        return (dynColor(NSColor(srgbRed: 0.28, green: 0.40, blue: 0.53, alpha: 1),
                         NSColor(srgbRed: 0.72, green: 0.82, blue: 0.93, alpha: 1)),
                dynColor(NSColor(srgbRed: 0.28, green: 0.40, blue: 0.53, alpha: 0.13),
                         NSColor(srgbRed: 0.72, green: 0.82, blue: 0.93, alpha: 0.18)))
    default:   // free 及未知套餐
        return (.secondaryLabelColor, NSColor.labelColor.withAlphaComponent(0.10))
    }
}

// 徽章底色用绘制而非 layer,保证深浅色切换时能正确解析动态颜色
final class PillView: NSView {
    var color: NSColor = .clear
    override func draw(_ dirtyRect: NSRect) {
        color.setFill()
        let r = bounds.height / 2
        NSBezierPath(roundedRect: bounds, xRadius: r, yRadius: r).fill()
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
    var tokenTotals: TokenStats.Totals?
    var tokenScanning = false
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
        // token 统计是纯本地读取,不受限流影响,单独走一条路
        TokenStats.totals(currentPeriod, force: force) { [weak self] t in
            self?.tokenTotals = t
            self?.relayoutIfVisible()
        }
        guard !fetching else { return }
        // 只请求当前显示的服务商,隐藏的不必浪费一次网络调用
        let stale = visibleProviders.filter { p in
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

    // 菜单栏文字与面板同色:绿 ≥40% · 橙黄 ≥10% · 红 <10%
    func updateTitle() {
        let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        let out = NSMutableAttributedString()
        for p in visibleProviders {
            var text = ""
            var color = NSColor.labelColor
            if p.name == "Claude" && !Claude.loggedIn {
                text = "\(p.symbol)–"
                color = .secondaryLabelColor
            } else if let w = p.windows.first {
                text = "\(p.symbol)\(Int(w.remaining.rounded()))%"
                color = remainColor(w.remaining)
            } else if p.error != nil {
                text = "\(p.symbol)!"
                color = .systemOrange
            }
            guard !text.isEmpty else { continue }
            if out.length > 0 {
                out.append(NSAttributedString(string: "  ", attributes: [.font: font]))
            }
            out.append(NSAttributedString(string: text,
                                          attributes: [.font: font, .foregroundColor: color]))
        }
        if out.length == 0 {
            out.append(NSAttributedString(string: "✳",
                                          attributes: [.font: font, .foregroundColor: NSColor.labelColor]))
        }
        statusItem.button?.attributedTitle = out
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

    // 设置里关掉的服务商,菜单栏和面板都不再出现
    var visibleProviders: [ProviderState] {
        let shown = MenuBarPrefs.shown(all: allProviderNames)
        return providers.filter { shown.contains($0.name) }
    }

    func buildContent() -> NSView {
        var blocks: [NSView] = []
        for (i, p) in visibleProviders.enumerated() {
            if i > 0 { blocks.append(separatorRow()) }
            blocks.append(headerRow(p, showRefresh: i == 0))
            if p.name == "Claude" && !Claude.loggedIn {
                blocks.append(loginRow())
                continue
            }
            if p.loading && p.windows.isEmpty { blocks.append(infoRow(L("loading"))) }
            for w in p.windows { blocks.append(usageRow(w)) }
            if let err = p.error { blocks.append(infoRow("⚠️ \(err)", color: .systemOrange)) }
        }
        if !blocks.isEmpty { blocks.append(separatorRow()) }
        blocks.append(tokenRow())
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

    // 「更新时间 + 刷新按钮」的统一右上角组件,额度区和 token 区共用同一套坐标
    func addStatusCluster(to v: NSView, midY: CGFloat, status: String,
                          action: Selector, enabled: Bool) {
        let r = iconButton("arrow.clockwise", action, tip: L("refresh_now"))
        r.isEnabled = enabled
        r.setFrameOrigin(NSPoint(x: kPanelWidth - 16 - r.frame.width,
                                 y: (midY - r.frame.height / 2).rounded()))
        v.addSubview(r)
        guard !status.isEmpty else { return }
        let s = label(status, size: 10, color: .tertiaryLabelColor, mono: true)
        s.setFrameOrigin(NSPoint(x: r.frame.minX - 6 - s.frame.width,
                                 y: (midY - s.frame.height / 2).rounded()))
        v.addSubview(s)
    }

    func headerRow(_ p: ProviderState, showRefresh: Bool = false) -> NSView {
        let v = FlippedView(frame: NSRect(x: 0, y: 0, width: kPanelWidth, height: 34))
        let name = label(p.name, size: 14, weight: .semibold)
        name.setFrameOrigin(NSPoint(x: 18, y: 8))
        v.addSubview(name)
        if showRefresh {
            var status = ""
            if fetching { status = L("refreshing") }
            else if let t = providers.compactMap(\.updatedAt).max() {
                let f = DateFormatter(); f.dateFormat = "HH:mm"
                status = String(format: L("updated_fmt"), f.string(from: t))
            }
            addStatusCluster(to: v, midY: name.frame.midY, status: status,
                             action: #selector(refreshAll), enabled: !fetching)
        }
        if !p.plan.isEmpty {
            let style = planStyle(p.plan)
            let badge = label(p.plan.uppercased(), size: 9, weight: .bold, color: style.fg)
            // 药丸与服务商名按中线对齐,而不是各自用固定 y
            let pillH: CGFloat = 16
            let pill = PillView(frame: NSRect(x: name.frame.maxX + 8,
                                              y: (name.frame.midY - pillH / 2).rounded(),
                                              width: badge.frame.width + 14, height: pillH))
            pill.color = style.bg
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
        } else if w.utilization == 0 {
            // API 对完全没有用量的窗口不会返回 resets_at(还没开始计时),
            // 不是我们漏解析了——显式说明,不然这一行看着像信息缺失
            caption += " · " + L("not_started")
        }
        let cap = label(caption, size: 11, color: .secondaryLabelColor, mono: true)
        cap.setFrameOrigin(NSPoint(x: 18, y: 41))
        v.addSubview(cap)
        return v
    }

    // token 用量:时段下拉 + 总量 + 输出/输入/缓存分项
    func tokenRow() -> NSView {
        let v = FlippedView(frame: NSRect(x: 0, y: 0, width: kPanelWidth, height: 46))

        // 区块标题,和上方服务商标题同级,把面板明确分成两部分
        let title = label(L("tokens_title"), size: 14, weight: .semibold)
        title.setFrameOrigin(NSPoint(x: 18, y: 8))
        v.addSubview(title)

        // 更新时间 + 重扫按钮,与右上角额度那组完全对齐
        var scanStatus = ""
        if tokenScanning { scanStatus = L("refreshing") }
        else if let at = TokenStats.lastScan(currentPeriod) {
            let f = DateFormatter()
            f.locale = Locale(identifier: L("locale_id"))
            f.dateFormat = Calendar.current.isDateInToday(at) ? "HH:mm" : L("date_fmt")
            scanStatus = String(format: L("updated_fmt"), f.string(from: at))
        }
        addStatusCluster(to: v, midY: title.frame.midY, status: scanStatus,
                         action: #selector(rescanTokens), enabled: !tokenScanning)

        // 第二行:时段下拉 + 图表类型 + 总量
        let ctrlY: CGFloat = 42
        let pop = NSPopUpButton(frame: .zero, pullsDown: false)
        pop.controlSize = .small
        pop.font = .systemFont(ofSize: 11)
        pop.isBordered = false
        for p in StatPeriod.allCases { pop.addItem(withTitle: p.label) }
        pop.selectItem(at: StatPeriod.allCases.firstIndex(of: currentPeriod) ?? 0)
        pop.target = self
        pop.action = #selector(periodChanged(_:))
        pop.sizeToFit()
        pop.setFrameOrigin(NSPoint(x: 13, y: (ctrlY - pop.frame.height / 2).rounded()))
        v.addSubview(pop)

        let seg = NSSegmentedControl()
        seg.segmentCount = ChartKind.allCases.count
        seg.segmentStyle = .texturedRounded
        seg.controlSize = .small
        seg.trackingMode = .selectOne
        for (i, k) in ChartKind.allCases.enumerated() {
            seg.setImage(NSImage(systemSymbolName: k.symbol, accessibilityDescription: k.rawValue),
                         forSegment: i)
            seg.setWidth(26, forSegment: i)
        }
        seg.selectedSegment = ChartKind.allCases.firstIndex(of: currentChart) ?? 0
        seg.target = self
        seg.action = #selector(chartKindChanged(_:))
        seg.toolTip = L("chart_kind")
        seg.sizeToFit()
        seg.setFrameOrigin(NSPoint(x: pop.frame.maxX + 4, y: (ctrlY - seg.frame.height / 2).rounded()))
        v.addSubview(seg)

        guard let t = tokenTotals, !tokenScanning else {
            let l = label(L("loading"), size: 11, color: .tertiaryLabelColor)
            l.setFrameOrigin(NSPoint(x: 18, y: 62))
            v.addSubview(l)
            v.setFrameSize(NSSize(width: kPanelWidth, height: 86))
            return v
        }
        if t.isEmpty {
            let l = label(L("tokens_none"), size: 11, color: .tertiaryLabelColor)
            l.setFrameOrigin(NSPoint(x: 18, y: 62))
            v.addSubview(l)
            v.setFrameSize(NSSize(width: kPanelWidth, height: 86))
            return v
        }

        let total = label(fmtTokens(t.total), size: 14, weight: .semibold, mono: true)
        total.setFrameOrigin(NSPoint(x: kPanelWidth - 18 - total.frame.width,
                                     y: (ctrlY - total.frame.height / 2).rounded()))
        v.addSubview(total)

        // 第三行:分项摘要
        let capY: CGFloat = 62
        let parts = "\(L("tok_out")) \(fmtTokens(t.output)) · \(L("tok_in")) \(fmtTokens(t.input))"
                  + " · \(L("tok_cache")) \(fmtTokens(t.cacheCreate + t.cacheRead))"
        let cap = label(parts, size: 11, color: .secondaryLabelColor, mono: true)
        cap.setFrameOrigin(NSPoint(x: 18, y: capY))
        v.addSubview(cap)

        // 图表(饼图按图例条数撑高)
        let chartY = capY + 20
        let chartH: CGFloat = currentChart == .pie
            ? max(64, CGFloat(projectSlices(t).count) * 14 + 8) : 52
        let chart = ChartView(frame: NSRect(x: 18, y: chartY, width: kPanelWidth - 36, height: chartH))
        chart.kind = currentChart
        chart.series = tokenSeries(t.daily, period: currentPeriod)
        chart.totals = t
        chart.showEveryNthLabel = currentPeriod == .today ? 1
            : (chart.series.count > 20 ? 5 : (chart.series.count > 12 ? 2 : 1))
        v.addSubview(chart)

        v.setFrameSize(NSSize(width: kPanelWidth, height: chartY + chartH + 8))
        return v
    }

    @objc func chartKindChanged(_ sender: NSSegmentedControl) {
        setChart(ChartKind.allCases[sender.selectedSegment])
        relayoutIfVisible()
    }

    @objc func rescanTokens() {
        guard !tokenScanning else { return }
        tokenScanning = true
        relayoutIfVisible()
        TokenStats.totals(currentPeriod, force: true) { [weak self] t in
            self?.tokenScanning = false
            self?.tokenTotals = t
            self?.relayoutIfVisible()
        }
    }

    @objc func scanIntervalChanged(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let i = ScanInterval(rawValue: raw) else { return }
        setScanInterval(i)
        // 缩短间隔后可能立刻就"过期"了,按新设置重新判断一次
        TokenStats.totals(currentPeriod) { [weak self] t in
            self?.tokenTotals = t
            self?.relayoutIfVisible()
        }
    }

    @objc func periodChanged(_ sender: NSPopUpButton) {
        setPeriod(StatPeriod.allCases[sender.indexOfSelectedItem])
        tokenTotals = nil          // 先显示"加载中",拿到新数据再刷新
        relayoutIfVisible()
        TokenStats.totals(currentPeriod) { [weak self] t in
            self?.tokenTotals = t
            self?.relayoutIfVisible()
        }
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

    // 刷新与更新时间都已移到面板右上角,底栏只留设置
    func footerRow() -> NSView {
        let v = FlippedView(frame: NSRect(x: 0, y: 0, width: kPanelWidth, height: 38))
        v.addSubview(HairlineView(frame: NSRect(x: 18, y: 0, width: kPanelWidth - 36, height: 1)))
        let mid: CGFloat = 20
        let gear = iconButton("gearshape", #selector(showSettings(_:)), tip: L("settings"))
        gear.setFrameOrigin(NSPoint(x: kPanelWidth - 18 - 26,
                                    y: (mid - gear.frame.height / 2).rounded()))
        v.addSubview(gear)
        return v
    }

    // 齿轮设置:菜单栏显示哪几家 · 语言 · 开机自启
    @objc func showSettings(_ sender: NSButton) {
        let menu = NSMenu()

        // 登录入口常驻齿轮菜单:token 失效时面板里的按钮不一定醒目,
        // 这里保证任何状态下都能找到重新登录的地方
        let loginItem = NSMenuItem(title: Claude.loggedIn ? L("reauth_claude_menu") : L("login_claude_menu"),
                                   action: #selector(loginClaude), keyEquivalent: "")
        loginItem.target = self
        menu.addItem(loginItem)
        menu.addItem(.separator())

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

        // 统计刷新频率
        let ivItem = NSMenuItem(title: L("scan_interval"), action: nil, keyEquivalent: "")
        let ivMenu = NSMenu()
        for i in ScanInterval.allCases {
            let it = NSMenuItem(title: i.label, action: #selector(scanIntervalChanged(_:)),
                                keyEquivalent: "")
            it.target = self
            it.representedObject = i.rawValue
            it.state = (i == currentScanInterval) ? .on : .off
            ivMenu.addItem(it)
        }
        ivItem.submenu = ivMenu
        menu.addItem(ivItem)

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
        relayoutIfVisible()      // 面板也要跟着增删
        refresh(force: false)     // 刚勾选回来的服务商可能还没有数据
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
        if !UserDefaults.standard.bool(forKey: key) {
            UserDefaults.standard.set(true, forKey: key)
            if !launchAgentInstalled() { installLaunchAgent() }
        }
        repairLaunchAgentPathIfNeeded()
    }

    // plist 里存的是绝对路径,App 一旦被移动就会失效。
    // 每次启动时比对一次,不一致就用当前路径重写。
    func repairLaunchAgentPathIfNeeded() {
        guard launchAgentInstalled(),
              let data = FileManager.default.contents(atPath: agentPlistPath),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil)
                            as? [String: Any],
              let recorded = (plist["ProgramArguments"] as? [String])?.first
        else { return }
        let actual = Bundle.main.executablePath ?? CommandLine.arguments[0]
        guard recorded != actual else { return }
        installLaunchAgent()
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
