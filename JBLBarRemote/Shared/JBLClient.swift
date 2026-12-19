import Foundation

// Networking to a JBL soundbar over the JBL One httpapi protocol:
//   POST https://<host>/httpapi.asp   body: command=<name>&payload=<json>
// The bar requires mutual-TLS with the JBL app client certificate (bundled as
// client.p12) and uses a self-signed server cert, so we accept server trust and
// present the client identity in the URLSession auth-challenge delegate.
//
// This file is compiled into BOTH the app and the widget extension, and
// client.p12 is bundled in both, so the widget can talk to the bar on its own.

enum JBLError: Error, CustomStringConvertible {
    case noIdentity
    case transport(String)
    case badResponse(String)
    case commandError(String)
    var description: String {
        switch self {
        case .noIdentity: return "Client certificate (client.p12) could not be loaded from the bundle."
        case .transport(let m): return "Network error: \(m)"
        case .badResponse(let m): return "Unexpected response: \(m)"
        case .commandError(let m): return "Bar reported: \(m)"
        }
    }
}

/// Loads and caches the client identity from the bundled PKCS#12.
enum JBLCerts {
    static let p12Password = "jbl"   // must match how client.p12 was generated

    static let identity: SecIdentity? = {
        guard let url = Bundle.main.url(forResource: "client", withExtension: "p12"),
              let data = try? Data(contentsOf: url) else { return nil }
        let options = [kSecImportExportPassphrase as String: p12Password] as CFDictionary
        var items: CFArray?
        guard SecPKCS12Import(data as CFData, options, &items) == errSecSuccess,
              let array = items as? [[String: Any]],
              let first = array.first,
              let idRef = first[kSecImportItemIdentity as String] else { return nil }
        return (idRef as! SecIdentity)
    }()
}

/// URLSession delegate: accept the bar's self-signed server cert and answer the
/// client-certificate challenge with the bundled identity.
final class JBLTLSDelegate: NSObject, URLSessionDelegate {
    func urlSession(_ session: URLSession,
                    didReceive challenge: URLAuthenticationChallenge,
                    completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        switch challenge.protectionSpace.authenticationMethod {
        case NSURLAuthenticationMethodServerTrust:
            if let trust = challenge.protectionSpace.serverTrust {
                completionHandler(.useCredential, URLCredential(trust: trust))
            } else {
                completionHandler(.performDefaultHandling, nil)
            }
        case NSURLAuthenticationMethodClientCertificate:
            if let identity = JBLCerts.identity {
                completionHandler(.useCredential,
                                  URLCredential(identity: identity, certificates: nil, persistence: .forSession))
            } else {
                completionHandler(.cancelAuthenticationChallenge, nil)
            }
        default:
            completionHandler(.performDefaultHandling, nil)
        }
    }
}

struct JBLClient {
    let host: String

    private static let delegate = JBLTLSDelegate()
    private static let session: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 8
        cfg.waitsForConnectivity = false
        return URLSession(configuration: cfg, delegate: delegate, delegateQueue: nil)
    }()

    /// Send one httpapi command and return the parsed JSON object.
    @discardableResult
    func command(_ name: String, payload: [String: Any]? = nil) async throws -> [String: Any] {
        guard JBLCerts.identity != nil else { throw JBLError.noIdentity }
        guard let url = URL(string: "https://\(host)/httpapi.asp") else {
            throw JBLError.transport("bad host \(host)")
        }
        var body = "command=\(name)"
        if let payload,
           let data = try? JSONSerialization.data(withJSONObject: payload),
           let json = String(data: data, encoding: .utf8) {
            body += "&payload=" + json
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.httpBody = body.data(using: .utf8)
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.setValue("close", forHTTPHeaderField: "Connection")

        let data: Data
        do {
            (data, _) = try await Self.session.data(for: req)
        } catch {
            throw JBLError.transport(error.localizedDescription)
        }
        let text = String(data: data, encoding: .utf8) ?? ""
        if text.contains("unknown command") {
            throw JBLError.commandError("\(name): unknown command")
        }
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw JBLError.badResponse(String(text.prefix(80)))
        }
        if let code = obj["error_code"].map({ "\($0)" }), code != "0" {
            throw JBLError.commandError("\(name): error_code \(code)")
        }
        return obj
    }

    // MARK: - Feature helpers (runtime toggles; not persistent across a bar reboot)

    func getSmartMode() async throws -> Bool {
        let r = try await command("getSmartMode")
        return "\(r["status"] ?? "")" == "on"
    }

    func setSmartMode(on: Bool) async throws {
        try await command("setSmartMode", payload: ["status": on ? "on" : "off"])
    }

    func getPureVoice() async throws -> Bool {
        let r = try await command("getPureVoiceState")
        return "\(r["purevoice_state"] ?? "")" == "1"
    }

    func setPureVoice(on: Bool) async throws {
        try await command("setPureVoiceState", payload: ["purevoice_state": on ? "1" : "0"])
    }
}
