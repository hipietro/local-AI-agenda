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
        _model = StateObject(wrappedValue: AgendaModel(store: store))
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
            }
            .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)
                .debounce(for: .milliseconds(200), scheduler: RunLoop.main)) { _ in
                    model.refresh()
                }
        }
    }
}
