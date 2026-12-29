import Combine
import EventKit
import SwiftUI

@main
struct AgendaApp: App {
    @StateObject private var model: AgendaModel
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init() {
        let demo = ProcessInfo.processInfo.arguments.contains("--demo")
        let store: AgendaStore = demo ? MemoryStore() : EventKitStore()
        var classifier: (any IntentClassifier)?
        #if canImport(llama)
        if let file = Bundle.main.url(forResource: "Qwen3-0.6B-Q8_0", withExtension: "gguf", subdirectory: "Models") {
            classifier = QwenClassifier(file: file)
        }
        #endif
        _model = StateObject(wrappedValue: AgendaModel(store: store, classifier: classifier))
    }

    var body: some Scene {
        WindowGroup {
            VStack(spacing: 0) {
                if model.demo {
                    Text("Prova in memoria · Dati temporanei")
                        .font(.caption.weight(.medium))
                        .padding(.vertical, 5)
                        .frame(maxWidth: .infinity)
                        .background(Color.primary.opacity(0.06))
                }
                ZStack {
                    if model.inCalendar {
                        CalendarScreen(model: model)
                            .transition(.move(edge: .leading))
                    } else {
                        WriteScreen(model: model)
                            .transition(.move(edge: .trailing))
                    }
                }
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: model.inCalendar)
            }
            .sheet(item: $model.editor) { session in
                EventEditor(model: model, session: session)
            }
            .environment(\.locale, Locale(identifier: "it_IT"))
            .environment(\.calendar, model.calendar)
            .tint(.primary)
            .onChange(of: phase) { _, value in
                if value == .active { model.refresh() }
                if value == .background { model.releaseAI() }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)) { _ in
                model.releaseAI()
            }
            .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)
                .debounce(for: .milliseconds(200), scheduler: RunLoop.main)) { _ in
                    model.refresh()
                }
        }
    }
}
