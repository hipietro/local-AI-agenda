import EventKit
import Foundation

final class EventKitStore: AgendaStore {
    private let database = EKEventStore()
    private let referenceKey = "lastCreatedEventID"
    private let kinds = EventKinds(defaults: .standard)

    var access: CalendarAccess {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .full
        case .notDetermined: .notDetermined
        case .writeOnly: .writeOnly
        case .denied: .denied
        case .restricted: .restricted
        @unknown default: .restricted
        }
    }

    func requestAccess() async throws {
        guard try await database.requestFullAccessToEvents() else { throw AgendaError.access }
    }

    var destination: String? {
        guard access == .full, let calendar = database.defaultCalendarForNewEvents,
              calendar.allowsContentModifications else { return nil }
        return calendar.title
    }

    var lastCreatedID: String? {
        get { UserDefaults.standard.string(forKey: referenceKey) }
        set { UserDefaults.standard.set(newValue, forKey: referenceKey) }
    }

    func events(in range: DateInterval) -> [Event] {
        guard access == .full else { return [] }
        let query = database.predicateForEvents(withStart: range.start, end: range.end, calendars: nil)
        return database.events(matching: query).compactMap(snapshot).filter { $0.overlaps(range) }
    }

    func event(id: String) -> Event? {
        guard access == .full, let item = database.event(withIdentifier: id) else { return nil }
        return snapshot(item)
    }

    private func snapshot(_ item: EKEvent) -> Event? {
        guard let identifier = item.eventIdentifier, let start = item.startDate, let end = item.endDate,
              let calendar = item.calendar, item.status != .canceled else { return nil }
        var id = identifier
        let reason: String?
        if item.hasRecurrenceRules || item.isDetached {
            // EventKit shares an identifier across occurrences of the same series.
            id += "@\(start.timeIntervalSinceReferenceDate)"
            reason = "Per modificare una serie o una sua occorrenza, usa Calendario."
        } else if item.isAllDay {
            reason = "Puoi modificare gli eventi di giornata intera in Calendario."
        } else if item.hasAttendees || item.organizer?.isCurrentUser == false {
            reason = "Per gestire gli inviti, usa Calendario."
        } else if !calendar.allowsContentModifications {
            reason = "Il calendario è di sola lettura."
        } else {
            reason = nil
        }
        let title = item.title ?? "Senza titolo"
        return Event(id: id, title: title, start: start, end: end, kind: kinds.kind(for: id, title: title),
                     calendarName: calendar.title, modified: item.lastModifiedDate,
                     allDay: item.isAllDay, readOnlyReason: reason)
    }

    private func editable(_ original: Event) throws -> EKEvent {
        guard access == .full else { throw AgendaError.access }
        guard original.readOnlyReason == nil else { throw AgendaError.readOnly }
        guard let item = database.event(withIdentifier: original.id),
              let latest = snapshot(item) else { throw AgendaError.missing }
        guard latest == original else { throw AgendaError.changed(latest) }
        return item
    }

    func save(title: String, kind: EventKind, interval: DateInterval, replacing original: Event?) throws -> Event {
        let item: EKEvent
        if let original {
            item = try editable(original)
        } else {
            guard access == .full else { throw AgendaError.access }
            guard let calendar = database.defaultCalendarForNewEvents,
                  calendar.allowsContentModifications else { throw AgendaError.noCalendar }
            item = EKEvent(eventStore: database)
            item.calendar = calendar
        }
        item.title = title
        item.startDate = interval.start
        item.endDate = interval.end
        // Never replace existing alarms, including ones set outside Agenda.
        if kind.alertsAtStart, original?.kind != kind,
           item.alarms?.contains(where: { $0.absoluteDate == nil && $0.relativeOffset == 0 }) != true {
            item.addAlarm(EKAlarm(relativeOffset: 0))
        }
        do {
            try database.save(item, span: .thisEvent, commit: true)
        } catch {
            database.reset()
            throw error
        }
        guard var saved = snapshot(item) else { throw AgendaError.missing }
        kinds.save(kind, id: saved.id, replacing: original?.id)
        saved.kind = kind
        return saved
    }

    func delete(_ event: Event) throws {
        let item = try editable(event)
        try database.remove(item, span: .thisEvent, commit: true)
        kinds.remove(event.id)
    }
}
