import WidgetKit
import SwiftUI
import AppIntents

@main
struct JBLWidgetBundle: WidgetBundle {
    var body: some Widget {
        JBLWidget()
        if #available(iOS 18.0, *) {
            SmartModeControl()
            PureVoiceControl()
        }
    }
}

// MARK: - Control Center / Lock Screen controls (iOS 18+)

@available(iOS 18.0, *)
struct SmartModeControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "JBLSmartModeControl") {
            ControlWidgetButton(action: ToggleSmartModeIntent()) {
                Label("Smart Mode", systemImage: "wand.and.stars")
            }
        }
        .displayName("JBL Smart Mode")
    }
}

@available(iOS 18.0, *)
struct PureVoiceControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "JBLPureVoiceControl") {
            ControlWidgetButton(action: TogglePureVoiceIntent()) {
                Label("PureVoice", systemImage: "waveform")
            }
        }
        .displayName("JBL PureVoice")
    }
}
