import WidgetKit
import SwiftUI
import AppIntents

// Home Screen widget with two interactive toggle buttons. Each button runs an
// App Intent that flips the feature on the bar, then reloads the timeline so the
// widget reflects the new state.

struct BarEntry: TimelineEntry {
    let date: Date
    let smartMode: Bool?
    let pureVoice: Bool?
    let reachable: Bool
}

struct BarProvider: TimelineProvider {
    func placeholder(in context: Context) -> BarEntry {
        BarEntry(date: .now, smartMode: true, pureVoice: true, reachable: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (BarEntry) -> Void) {
        Task { completion(await fetch()) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BarEntry>) -> Void) {
        Task {
            let entry = await fetch()
            // Refresh state periodically; buttons also reload immediately on tap.
            let next = Calendar.current.date(byAdding: .minute, value: 30, to: .now) ?? .now
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }

    private func fetch() async -> BarEntry {
        let c = JBLConfig.client
        do {
            async let s = c.getSmartMode()
            async let p = c.getPureVoice()
            return BarEntry(date: .now, smartMode: try await s, pureVoice: try await p, reachable: true)
        } catch {
            return BarEntry(date: .now, smartMode: nil, pureVoice: nil, reachable: false)
        }
    }
}

struct BarWidgetView: View {
    let entry: BarEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("JBL Bar").font(.headline)
            featureRow(title: "Smart Mode", state: entry.smartMode, intent: ToggleSmartModeIntent())
            featureRow(title: "PureVoice", state: entry.pureVoice, intent: TogglePureVoiceIntent())
            if !entry.reachable {
                Text("Bar unreachable").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }

    @ViewBuilder
    private func featureRow(title: String, state: Bool?, intent: some AppIntent) -> some View {
        HStack {
            Text(title).font(.subheadline)
            Spacer()
            Button(intent: intent) {
                Label(labelText(state), systemImage: state == true ? "checkmark.circle.fill" : "circle")
                    .labelStyle(.titleAndIcon)
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .tint(state == true ? .green : .secondary)
        }
    }

    private func labelText(_ state: Bool?) -> String {
        switch state { case .some(true): return "On"; case .some(false): return "Off"; case nil: return "—" }
    }
}

struct JBLWidget: Widget {
    let kind = "JBLWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BarProvider()) { entry in
            BarWidgetView(entry: entry)
        }
        .configurationDisplayName("JBL Bar Toggles")
        .description("Turn Smart Mode and PureVoice on or off.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
