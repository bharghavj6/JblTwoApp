import Foundation

// Bar address + client factory.
//
// NOTE: no App Group is used, because a FREE Apple ID cannot sign App Groups.
// The app and the widget each read their own UserDefaults; both fall back to
// `defaultHost`. So the in-app IP field affects the APP; the widget/controls use
// `defaultHost` baked in at build time. If your bar's IP differs, change
// `defaultHost` here and rebuild (and reserve the IP in your router so it stays).

enum JBLConfig {
    private static let hostKey = "barHost"

    /// Your bar's LAN IP. Change this if it differs, then rebuild.
    static let defaultHost = "192.168.31.232"

    static var host: String {
        get { UserDefaults.standard.string(forKey: hostKey) ?? defaultHost }
        set { UserDefaults.standard.set(newValue, forKey: hostKey) }
    }

    static var client: JBLClient { JBLClient(host: host) }
}
