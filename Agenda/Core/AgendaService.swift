import Foundation

enum CalendarAccess {
    case notDetermined, writeOnly, denied, restricted, full
}

protocol AgendaStore: AnyObject {
    var access: CalendarAccess { get }
    func requestAccess() async throws
    var destination: String? { get }
    var lastCreatedID: String? { get set }
    func events(in range: DateInterval) -> [Event]
    func event(id: String) -> Event?
    func save(title: String, kind: EventKind, interval: DateInterval, replacing original: Event?) throws -> Event
    func delete(_ event: Event) throws
}

struct AgendaService {
    let store: AgendaStore
    var calendar = Calendar.agenda

    func events(inMonthOf day: Date) -> [Event] {
        guard store.access == .full, let range = calendar.dateInterval(of: .month, for: day) else { return [] }
        return store.events(in: range).sorted { $0.start < $1.start }
    }

    func candidates(for target: Target, now: Date) throws -> [Event] {
        guard store.access == .full else { throw AgendaError.access }
        switch target {
        case .last:
            guard let id = store.lastCreatedID, let event = store.event(id: id) else {
                throw AgendaError.missing
            }
            return [event]
        case .title(let title):
            let start = calendar.startOfDay(for: now)
            let end = calendar.date(byAdding: .year, value: 1, to: start)!
            return store.events(in: DateInterval(start: start, end: end))
                .filter { $0.title.localizedCaseInsensitiveContains(title) }
                .sorted { $0.start < $1.start }
        }
    }

    func validateCurrent(_ original: Event) throws {
        guard store.access == .full else { throw AgendaError.access }
        guard let current = store.event(id: original.id) else { throw AgendaError.missing }
        guard current == original else { throw AgendaError.changed(current) }
        guard current.readOnlyReason == nil else { throw AgendaError.readOnly }
    }

    func check(_ draft: Draft, replacing original: Event?) throws -> (interval: DateInterval, overlaps: [Event]) {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { throw AgendaError.emptyTitle }
        let interval = try draft.interval(in: calendar)
        guard store.access == .full else { throw AgendaError.access }
        if let original {
            try validateCurrent(original)
        } else if store.destination == nil {
            throw AgendaError.noCalendar
        }
        let overlaps = store.events(in: interval).filter {
            $0.id != original?.id && $0.overlaps(interval)
        }.sorted { $0.start < $1.start }
        return (interval, overlaps)
    }

    // Revalidate at save time. Only the exact conflicts shown may be accepted.
    func save(_ draft: Draft, replacing original: Event? = nil, accepting conflicts: [Event] = []) throws -> Event {
        let (interval, overlaps) = try check(draft, replacing: original)
        if overlaps.contains(where: { !conflicts.contains($0) }) {
            throw AgendaError.conflict(overlaps)
        }
        let event = try store.save(title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
                                   kind: draft.kind, interval: interval, replacing: original)
        if original == nil || store.lastCreatedID == original?.id {
            store.lastCreatedID = event.id
        }
        return event
    }

    func delete(_ event: Event) throws {
        try validateCurrent(event)
        try store.delete(event)
        if store.lastCreatedID == event.id { store.lastCreatedID = nil }
    }
}

final class MemoryStore: AgendaStore {
    var access = CalendarAccess.full
    func requestAccess() async throws {}
    var destination: String? = "Prova in memoria"
    var lastCreatedID: String?
    var records: [Event] = []

    func events(in range: DateInterval) -> [Event] {
        records.filter { $0.overlaps(range) }
    }

    func event(id: String) -> Event? {
        records.first { $0.id == id }
    }

    func save(title: String, kind: EventKind, interval: DateInterval, replacing original: Event?) throws -> Event {
        let event = Event(id: original?.id ?? UUID().uuidString, title: title,
                          start: interval.start, end: interval.end, kind: kind, calendarName: destination ?? "")
        records.removeAll { $0.id == event.id }
        records.append(event)
        return event
    }

    func delete(_ event: Event) throws {
        records.removeAll { $0.id == event.id }
    }
}
