import AppIntents
import WidgetKit

// App Intents power the interactive widget buttons, and also expose the
// actions to Shortcuts, Siri and the Action button.

// MARK: - Toggle intents used by the widget buttons

struct ToggleSmartModeIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Smart Mode"
    static var description = IntentDescription("Turns the soundbar's Smart Mode on or off.")

    func perform() async throws -> some IntentResult {
        let client = JBLConfig.client
        let current = (try? await client.getSmartMode()) ?? true
        try await client.setSmartMode(on: !current)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct TogglePureVoiceIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle PureVoice"
    static var description = IntentDescription("Turns the soundbar's PureVoice on or off.")

    func perform() async throws -> some IntentResult {
        let client = JBLConfig.client
        let current = (try? await client.getPureVoice()) ?? true
        try await client.setPureVoice(on: !current)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

// MARK: - Explicit set intents (nice for Shortcuts / Siri / Action button)

struct SetSmartModeIntent: AppIntent {
    static var title: LocalizedStringResource = "Set Smart Mode"
    @Parameter(title: "On") var on: Bool
    func perform() async throws -> some IntentResult {
        try await JBLConfig.client.setSmartMode(on: on)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct SetPureVoiceIntent: AppIntent {
    static var title: LocalizedStringResource = "Set PureVoice"
    @Parameter(title: "On") var on: Bool
    func perform() async throws -> some IntentResult {
        try await JBLConfig.client.setPureVoice(on: on)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

// Convenience OFF intents (one-tap "both off" is handy for the Action button).
struct SmartModeOffIntent: AppIntent {
    static var title: LocalizedStringResource = "Turn Smart Mode Off"
    func perform() async throws -> some IntentResult {
        try await JBLConfig.client.setSmartMode(on: false)
        WidgetCenter.shared.reloadAllTimelines(); return .result()
    }
}

struct PureVoiceOffIntent: AppIntent {
    static var title: LocalizedStringResource = "Turn PureVoice Off"
    func perform() async throws -> some IntentResult {
        try await JBLConfig.client.setPureVoice(on: false)
        WidgetCenter.shared.reloadAllTimelines(); return .result()
    }
}

struct BothOffIntent: AppIntent {
    static var title: LocalizedStringResource = "Turn Smart Mode & PureVoice Off"
    func perform() async throws -> some IntentResult {
        let c = JBLConfig.client
        try? await c.setSmartMode(on: false)
        try? await c.setPureVoice(on: false)
        WidgetCenter.shared.reloadAllTimelines(); return .result()
    }
}

// Expose to Shortcuts/Siri automatically.
struct JBLShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: BothOffIntent(), phrases: ["Turn off \(.applicationName)"],
                    shortTitle: "Both Off", systemImageName: "speaker.slash")
        AppShortcut(intent: SmartModeOffIntent(), phrases: ["Turn off Smart Mode in \(.applicationName)"],
                    shortTitle: "Smart Mode Off", systemImageName: "wand.and.stars.inverse")
        AppShortcut(intent: PureVoiceOffIntent(), phrases: ["Turn off Pure Voice in \(.applicationName)"],
                    shortTitle: "PureVoice Off", systemImageName: "waveform.slash")
    }
}
