import SwiftUI
import WidgetKit

@MainActor
final class BarViewModel: ObservableObject {
    @Published var host: String = JBLConfig.host
    @Published var smartMode: Bool?
    @Published var pureVoice: Bool?
    @Published var status: String = ""
    @Published var busy = false

    func saveHost() {
        JBLConfig.host = host.trimmingCharacters(in: .whitespaces)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func refresh() async {
        busy = true; defer { busy = false }
        saveHost()
        do {
            async let s = JBLConfig.client.getSmartMode()
            async let p = JBLConfig.client.getPureVoice()
            smartMode = try await s
            pureVoice = try await p
            status = "Updated \(Date().formatted(date: .omitted, time: .standard))"
        } catch {
            status = "\(error)"
        }
    }

    func setSmart(_ on: Bool) async {
        busy = true; defer { busy = false }
        do { try await JBLConfig.client.setSmartMode(on: on); smartMode = on; status = "Smart Mode \(on ? "on" : "off")" }
        catch { status = "\(error)" }
        WidgetCenter.shared.reloadAllTimelines()
    }

    func setVoice(_ on: Bool) async {
        busy = true; defer { busy = false }
        do { try await JBLConfig.client.setPureVoice(on: on); pureVoice = on; status = "PureVoice \(on ? "on" : "off")" }
        catch { status = "\(error)" }
        WidgetCenter.shared.reloadAllTimelines()
    }
}

struct ContentView: View {
    @StateObject private var vm = BarViewModel()

    var body: some View {
        NavigationStack {
            Form {
                Section("Soundbar") {
                    HStack {
                        TextField("Bar IP, e.g. 192.168.31.232", text: $vm.host)
                            .keyboardType(.numbersAndPunctuation)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                        Button("Connect") { Task { await vm.refresh() } }
                    }
                }

                Section("Features (turn OFF here; not saved across a bar reboot)") {
                    toggleRow("Smart Mode", isOn: vm.smartMode) { on in Task { await vm.setSmart(on) } }
                    toggleRow("PureVoice", isOn: vm.pureVoice) { on in Task { await vm.setVoice(on) } }
                }

                Section {
                    Button {
                        Task { await vm.refresh() }
                    } label: {
                        Label("Refresh state", systemImage: "arrow.clockwise")
                    }
                    if vm.busy { ProgressView() }
                    if !vm.status.isEmpty {
                        Text(vm.status).font(.footnote).foregroundStyle(.secondary)
                    }
                } footer: {
                    Text("The iPhone must be on the same Wi-Fi as the bar. First launch asks for Local Network access — allow it, or the widget cannot reach the bar.")
                }
            }
            .navigationTitle("JBL Bar")
            .task { await vm.refresh() }   // triggers the Local Network permission prompt
        }
    }

    @ViewBuilder
    private func toggleRow(_ title: String, isOn: Bool?, set: @escaping (Bool) -> Void) -> some View {
        HStack {
            Text(title)
            Spacer()
            if let isOn {
                Toggle("", isOn: Binding(get: { isOn }, set: { set($0) })).labelsHidden()
            } else {
                Text("—").foregroundStyle(.secondary)
            }
        }
    }
}
