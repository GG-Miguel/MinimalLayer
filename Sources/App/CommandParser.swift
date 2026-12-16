import Foundation

/// Intérprete de la barra «Type to Act».
///
///   texto          filtra apps; ⏎ abre la primera
///   - texto        nueva tarea en Recordatorios
///   ! texto        nota rápida local   (solo «!» lista las notas)
///   @Ana: hola     iMessage / SMS
///   wa Ana: hola   WhatsApp
///   tel Ana        llamar
///   ? texto        buscar en la web
///
/// El nombre del contacto va hasta «:»; lo que sigue es el mensaje (opcional).
enum Command {
    case empty
    case filter(String)
    case task(String)
    case note(String)
    case whatsapp(name: String, message: String)
    case message(name: String, message: String)
    case call(name: String)
    case web(String)
}

enum CommandParser {
    static func parse(_ raw: String) -> Command {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return .empty }

        if s.hasPrefix("-") { return .task(rest(s, 1)) }
        if s.hasPrefix("!") { return .note(rest(s, 1)) }
        if s.hasPrefix("?") { return .web(rest(s, 1)) }
        if s.hasPrefix("@") {
            let (n, m) = nameAndMessage(rest(s, 1))
            return .message(name: n, message: m)
        }

        let lower = s.lowercased()
        if lower.hasPrefix("wa ") {
            let (n, m) = nameAndMessage(rest(s, 3))
            return .whatsapp(name: n, message: m)
        }
        for prefix in ["tel ", "llama ", "llamar "] where lower.hasPrefix(prefix) {
            return .call(name: rest(s, prefix.count))
        }
        return .filter(s)
    }

    private static func rest(_ s: String, _ n: Int) -> String {
        String(s.dropFirst(n)).trimmingCharacters(in: .whitespaces)
    }

    private static func nameAndMessage(_ s: String) -> (String, String) {
        guard let colon = s.firstIndex(of: ":") else { return (s, "") }
        let name = s[..<colon].trimmingCharacters(in: .whitespaces)
        let msg = s[s.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        return (name, msg)
    }
}

enum Phone {
    /// Devuelve el número en formato internacional sin «+» (lo que esperan wa.me y WhatsApp).
    static func international(_ raw: String, defaultCountryCode cc: String) -> String {
        let s = raw.filter { $0.isASCII && ($0.isNumber || $0 == "+") }
        if s.hasPrefix("+") { return String(s.dropFirst()) }
        if s.hasPrefix("00") { return String(s.dropFirst(2)) }
        return cc + s
    }
}

enum Links {
    static func whatsappApp(_ intl: String, _ msg: String) -> URL? {
        var c = URLComponents(string: "whatsapp://send")
        c?.queryItems = [URLQueryItem(name: "phone", value: intl)]
        if !msg.isEmpty { c?.queryItems?.append(URLQueryItem(name: "text", value: msg)) }
        return c?.url
    }

    static func whatsappWeb(_ intl: String, _ msg: String) -> URL? {
        var c = URLComponents(string: "https://wa.me/\(intl)")
        if !msg.isEmpty { c?.queryItems = [URLQueryItem(name: "text", value: msg)] }
        return c?.url
    }

    static func sms(_ intl: String, _ msg: String) -> URL? {
        var s = "sms:+\(intl)"
        if !msg.isEmpty, let e = msg.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            s += "&body=\(e)"
        }
        return URL(string: s)
    }

    static func call(_ intl: String) -> URL? { URL(string: "tel://+\(intl)") }

    static func web(_ q: String) -> URL? {
        var c = URLComponents(string: "https://duckduckgo.com/")
        c?.queryItems = [URLQueryItem(name: "q", value: q)]
        return c?.url
    }
}
