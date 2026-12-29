import Foundation

extension Calendar {
    static var agenda: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "it_IT")
        calendar.firstWeekday = 2
        calendar.timeZone = .autoupdatingCurrent
        return calendar
    }

    func shiftingMonth(_ day: Date, by offset: Int) -> Date {
        date(byAdding: .month, value: offset, to: day) ?? day
    }

    func daysOfMonth(containing day: Date) -> [Date] {
        guard let start = dateInterval(of: .month, for: day)?.start,
              let range = range(of: .day, in: .month, for: day) else { return [] }
        return range.compactMap { date(byAdding: .day, value: $0 - 1, to: start) }
    }
}

struct ClockTime: Equatable {
    let hour: Int
    let minute: Int

    init(_ hour: Int, _ minute: Int = 0) {
        self.hour = hour
        self.minute = minute
    }

    init(_ date: Date, in calendar: Calendar) {
        self.init(calendar.component(.hour, from: date), calendar.component(.minute, from: date))
    }

    // Reject both gaps and repeated wall times during a daylight-saving transition.
    func resolve(on day: Date, in calendar: Calendar) throws -> Date {
        func match(_ policy: Calendar.RepeatedTimePolicy) -> Date? {
            calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day,
                          matchingPolicy: .strict, repeatedTimePolicy: policy)
        }
        guard (0...23).contains(hour), (0...59).contains(minute),
              let first = match(.first), calendar.isDate(first, inSameDayAs: day),
              ClockTime(first, in: calendar) == self, first == match(.last)
        else { throw AgendaError.invalidTime }
        return first
    }
}

struct Event: Equatable, Identifiable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    var kind: EventKind = .notice
    var calendarName = ""
    var modified: Date?
    var allDay = false
    var readOnlyReason: String?

    func overlaps(_ interval: DateInterval) -> Bool {
        start < interval.end && end > interval.start
    }
}

struct Draft: Equatable {
    var title: String
    var kindOverride: EventKind?
    var kind: EventKind { kindOverride ?? .suggested(for: title) }
    var day: Date
    var start: ClockTime
    var endDay: Date
    var end: ClockTime

    init(title: String, start: Date, end: Date, calendar: Calendar) {
        self.title = title
        self.day = calendar.startOfDay(for: start)
        self.start = ClockTime(start, in: calendar)
        self.endDay = calendar.startOfDay(for: end)
        self.end = ClockTime(end, in: calendar)
    }

    init(_ event: Event, calendar: Calendar) {
        self.init(title: event.title, start: event.start, end: event.end, calendar: calendar)
        kindOverride = event.kind
    }

    static func new(on day: Date, now: Date, calendar: Calendar) -> Draft {
        let hour = calendar.isDate(day, inSameDayAs: now) ? calendar.component(.hour, from: now) + 1 : 9
        let start = calendar.date(bySettingHour: min(hour, 23), minute: 0, second: 0, of: day) ?? day
        return Draft(title: "", start: start, end: start.addingTimeInterval(3600), calendar: calendar)
    }

    mutating func changeDay(to date: Date, calendar: Calendar) {
        let days = calendar.dateComponents([.day], from: day, to: endDay).day ?? 0
        day = calendar.startOfDay(for: date)
        endDay = calendar.date(byAdding: .day, value: days, to: day) ?? day
    }

    func interval(in calendar: Calendar) throws -> DateInterval {
        let from = try start.resolve(on: day, in: calendar)
        let to = try end.resolve(on: endDay, in: calendar)
        guard to > from else { throw AgendaError.invalidEnd }
        return DateInterval(start: from, end: to)
    }
}

enum AgendaError: LocalizedError, Equatable {
    case emptyTitle, invalidEnd, invalidTime, invalidDay, unclearCommand
    case access, noCalendar, readOnly, missing, changed(Event), conflict([Event])

    var errorDescription: String? {
        switch self {
        case .emptyTitle: "Inserisci il titolo dell’evento."
        case .invalidEnd: "La fine deve essere successiva all’inizio. Per terminare domani, cambia anche la data di fine."
        case .invalidTime: "Orario inesistente o ambiguo. Controlla l’ora, anche in caso di cambio tra ora solare e legale."
        case .invalidDay: "Controlla la data. Puoi usare ad esempio 21/12/2026."
        case .unclearCommand: "Completa un impegno alla volta nella scheda oppure prova con “Domani palestra dalle 18 alle 19”."
        case .access: "Per leggere e salvare gli eventi serve l’accesso completo a Calendario."
        case .noCalendar: "Imposta un calendario predefinito modificabile nelle impostazioni di Calendario."
        case .readOnly: "Questo evento è di sola lettura."
        case .missing: "L’evento non è più disponibile. Scegli un evento dal calendario."
        case .changed: "L’evento è cambiato in Calendario. Controlla la nuova versione prima di continuare."
        case .conflict: "C’è già un impegno in questo orario."
        }
    }
}
