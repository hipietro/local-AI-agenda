import Foundation
import Combine

struct EditorSession: Identifiable {
    let id = UUID()
    var draft: Draft
    var original: Event?
    var fromPrompt = false
    var hint: String?
    var conflicts: [Event] = []
    var confirmDelete = false
}

struct Receipt {
    let message: String
    let event: Event
}

@MainActor
final class AgendaModel: ObservableObject {
    @Published var text = ""
    @Published var inCalendar = false
    @Published var editor: EditorSession?
    @Published private(set) var access: CalendarAccess
    @Published private(set) var busy = false
    @Published private(set) var selectedDay: Date
    @Published private(set) var byDay: [Date: [Event]] = [:]
    @Published private(set) var receipt: Receipt?
    @Published private(set) var message: String?
    @Published private(set) var candidates: [Event] = []
    private var pending: Command?

    let service: AgendaService
    let demo: Bool
    var calendar: Calendar { service.calendar }

    init(store: AgendaStore, calendar: Calendar = .agenda, now: Date = .now) {
        service = AgendaService(store: store, calendar: calendar)
        demo = store is MemoryStore
        access = store.access
        selectedDay = service.calendar.startOfDay(for: now)
    }

    func select(_ day: Date) {
        let changedMonth = !calendar.isDate(day, equalTo: selectedDay, toGranularity: .month)
        selectedDay = calendar.startOfDay(for: day)
        if changedMonth { loadMonth() }
    }

    private func loadMonth() {
        let events = service.events(inMonthOf: selectedDay)
        var grouped: [Date: [Event]] = [:]
        for day in calendar.daysOfMonth(containing: selectedDay) {
            guard let interval = calendar.dateInterval(of: .day, for: day) else { continue }
            grouped[day] = events.filter { $0.overlaps(interval) }
        }
        byDay = grouped
    }

    func refresh() {
        access = service.store.access
        if access != .full {
            byDay = [:]
            candidates = []
            pending = nil
            receipt = nil
            return
        }
        if inCalendar { loadMonth() }
        if let receipt {
            self.receipt = service.store.event(id: receipt.event.id).map {
                Receipt(message: receipt.message, event: $0)
            }
        }
    }

    func resetFeedback() {
        message = nil
        candidates = []
        pending = nil
        receipt = nil
    }

    func requestAccess() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            try await service.store.requestAccess()
            if message == AgendaError.access.localizedDescription { message = nil }
        } catch {
            message = AgendaError.access.localizedDescription
        }
        refresh()
    }

    func addManually(fromText: Bool = false) {
        var draft = Draft.new(on: fromText ? .now : selectedDay, now: .now, calendar: calendar)
        if fromText { draft.title = text.trimmingCharacters(in: .whitespacesAndNewlines) }
        editor = EditorSession(draft: draft, fromPrompt: fromText)
    }

    func open(_ event: Event) {
        editor = EditorSession(draft: Draft(event, calendar: calendar), original: event)
    }

    func submit(now: Date = .now) async {
        guard !busy, !inCalendar, editor == nil,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        resetFeedback()
        let input = text
        do {
            let command = try ItalianInterpreter(calendar: calendar).parse(input, now: now)
            if service.store.access == .notDetermined || service.store.access == .writeOnly {
                await requestAccess()
            }
            guard input == text, !inCalendar else { return }
            access = service.store.access
            guard access == .full else { throw AgendaError.access }
            switch command.action {
            case .create:
                try apply(command, to: nil, now: now)
            case .move(let target), .delete(let target):
                var events = try service.candidates(for: target, now: now)
                if case .delete = command.action {
                    events = events.filter { command.matchesDeletion($0, calendar: calendar) }
                }
                if events.count == 1 {
                    try apply(command, to: events[0], now: now)
                } else if events.isEmpty {
                    message = "Nessun evento corrispondente da oggi ai prossimi 12 mesi. Controlla il calendario."
                } else {
                    pending = command
                    candidates = events
                    message = "Quale evento intendi?"
                }
            }
        } catch {
            message = error.localizedDescription
        }
    }

    func choose(_ event: Event) {
        guard let pending else { return }
        do {
            try apply(pending, to: event, now: .now)
        } catch {
            message = error.localizedDescription
        }
    }

    private func apply(_ command: Command, to event: Event?, now: Date) throws {
        if let event {
            if event.readOnlyReason != nil {
                open(event)
                return
            }
            try service.validateCurrent(event)
            if case .delete = command.action {
                editor = EditorSession(draft: Draft(event, calendar: calendar), original: event,
                                       fromPrompt: true, confirmDelete: true)
                return
            }
        }
        let proposal = try command.proposal(for: event, now: now, calendar: calendar)
        var session = EditorSession(draft: proposal.draft, original: event, fromPrompt: true)
        if proposal.needsReview {
            session.hint = proposal.hint ?? "Controlla i dati e completa i campi mancanti prima di salvare."
            editor = session
            return
        }
        do {
            let saved = try service.save(proposal.draft, replacing: event)
            finish(saved: saved, session: session)
        } catch AgendaError.conflict(let events) {
            session.conflicts = events
            editor = session
        } catch {
            session.hint = error.localizedDescription
            editor = session
        }
    }

    func finish(saved: Event?, session: EditorSession) {
        editor = nil
        if session.fromPrompt {
            text = ""
            resetFeedback()
        }
        if let saved {
            selectedDay = calendar.startOfDay(for: saved.start)
            if session.fromPrompt || saved.id == receipt?.event.id {
                receipt = Receipt(message: session.original == nil ? "Evento creato" : "Evento aggiornato",
                                  event: saved)
            }
        } else {
            if receipt?.event.id == session.original?.id { receipt = nil }
            if session.fromPrompt { message = "Evento eliminato." }
        }
        if inCalendar { loadMonth() }
    }
}
