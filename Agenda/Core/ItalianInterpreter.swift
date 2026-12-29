import Foundation

enum Target: Equatable {
    case last
    case title(String)
}

struct Command {
    enum Action: Equatable {
        case create(String)
        case move(Target)
        case delete(Target)
    }

    var action: Action
    let day: Date?
    let weekday: Bool
    let start: ClockTime?
    let end: ClockTime?
    var implicitAction = false
    var kindOverride: EventKind?

    // The model can select an operation, never supply a title, an ID or a date.
    func resolving(_ intent: AgendaIntent?) throws -> Command {
        guard implicitAction, case .create(var title) = action else { return self }
        var result = self
        switch intent {
        case .clarify:
            throw AgendaError.unclearCommand
        case .move, .delete:
            guard intent != .delete || end == nil else { throw AgendaError.unclearCommand }
            // Require an explicit target after the request, e.g. "rinviami la visita".
            guard title.take(#"^.+?\s+(?:(?:il|la|lo)\s+|l')"#) != nil,
                  !title.isEmpty else { throw AgendaError.unclearCommand }
            let target: Target = title.lowercased() == "ultimo evento" ? .last : .title(title)
            result.action = intent == .move ? .move(target) : .delete(target)
        case .create, nil:
            let request = #"^(?:mi|puoi|potresti|vorrei|togli\w*|leva\w*|via|spost\w*|modific\w*|rinvi\w*|rimand\w*|anticip\w*|posticip\w*|cambi\w*|elimin\w*|cancell\w*|rimuov\w*|annull\w*|porta (?:la|il|lo|l')|fammi vedere|sospendi)\b"#
            guard !title.matches(request) else { throw AgendaError.unclearCommand }
        }
        return result
    }

    struct Proposal {
        var draft: Draft
        let needsReview: Bool
        let hint: String?
    }

    func proposal(for event: Event? = nil, now: Date, calendar: Calendar) throws -> Proposal {
        var draft: Draft
        let review: Bool
        switch action {
        case .create(let title):
            draft = .new(on: day ?? now, now: now, calendar: calendar)
            draft.title = title
            draft.kindOverride = kindOverride
            review = title.isEmpty || day == nil || start == nil
        case .move(let target):
            guard let event else { throw AgendaError.missing }
            draft = Draft(event, calendar: calendar)
            review = target != .last || (day == nil && start == nil)
        case .delete:
            throw AgendaError.unclearCommand
        }
        if let day { draft.changeDay(to: day, calendar: calendar) }
        if let start { draft.start = start }
        var from = try draft.start.resolve(on: draft.day, in: calendar)
        var hint: String?
        if weekday && from < now {
            guard let nextWeek = calendar.date(byAdding: .day, value: 7, to: draft.day) else {
                throw AgendaError.invalidDay
            }
            draft.changeDay(to: nextWeek, calendar: calendar)
            from = try draft.start.resolve(on: nextWeek, in: calendar)
            hint = "L’orario di oggi è già passato. Intendevi lo stesso giorno della prossima settimana? Controlla la data prima di salvare."
        } else if event == nil, day != nil, start != nil, from < now {
            hint = "L’orario è già passato. Controlla giorno e ora prima di salvare."
        }
        if let end {
            draft.end = end
            draft.endDay = draft.day
        } else {
            let duration = event.map { $0.end.timeIntervalSince($0.start) } ?? 3600
            let to = from.addingTimeInterval(duration)
            draft.end = ClockTime(to, in: calendar)
            draft.endDay = calendar.startOfDay(for: to)
        }
        return Proposal(draft: draft, needsReview: review || hint != nil, hint: hint)
    }

    func matchesDeletion(_ event: Event, calendar: Calendar) -> Bool {
        if let day, !calendar.isDate(day, inSameDayAs: event.start) { return false }
        if let start, start != ClockTime(event.start, in: calendar) { return false }
        return true
    }
}

struct ItalianInterpreter {
    let calendar: Calendar
    private let weekdays = ["domenica", "lunedi", "martedi", "mercoledi", "giovedi", "venerdi", "sabato"]
    private let months = ["gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno",
                          "luglio", "agosto", "settembre", "ottobre", "novembre", "dicembre"]

    func parse(_ input: String, now: Date) throws -> Command {
        guard input.utf8.count <= 1200, input.count <= 300 else { throw AgendaError.unclearCommand }
        var text = input.replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let verb = text.take(#"^(?:sposta|modifica|rimanda|anticipa|posticipa|elimina|cancella|rimuovi|annulla|aggiungi|crea|segna|inserisci|imposta)(?:mi)?\b"#)?
            .lowercased().replacingOccurrences(of: "mi$", with: "", options: .regularExpression) ?? ""
        let move = ["sposta", "modifica", "rimanda", "anticipa", "posticipa"].contains(verb)
        let delete = ["elimina", "cancella", "rimuovi", "annulla"].contains(verb)

        let datePattern = #"\b(?:(?:entro il|entro|per il|per|a|al|il|del|di)\s+)?(?:oggi|domani|dopodomani|luned[ìi]|marted[ìi]|mercoled[ìi]|gioved[ìi]|venerd[ìi]|sabato|domenica|\d{1,2}/\d{1,2}(?:/\d{4})?|\d{1,2} (?:gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|ottobre|novembre|dicembre)(?: \d{4})?)\b"#
        var dateText = text.take(datePattern) ?? ""
        let dueDay = dateText.lowercased().hasPrefix("entro ")
        _ = dateText.take(#"^(?:entro il|entro|per il|per|a|al|il|del|di)\s+"#)
        let (day, weekday) = try resolveDay(dateText, now: now)

        let timePattern = #"\b(?:dalle|alle|ore|all'|dall'|entro le|entro l')\s*\d{1,2}(?:[:.]\d{2})?(?:\s*(?:alle|all'|[-–])\s*\d{1,2}(?:[:.]\d{2})?)?\b"#
        let timeText = text.take(timePattern) ?? ""
        let times = try timeText.split { !$0.isNumber && $0 != ":" && $0 != "." }.map(parseTime)
        if timeText.lowercased().hasPrefix("dall") && times.count != 2 { throw AgendaError.unclearCommand }
        if times.count == 2 && !timeText.lowercased().hasPrefix("dall") && !timeText.matches("[-–]") {
            throw AgendaError.unclearCommand
        }
        if delete && times.count > 1 { throw AgendaError.unclearCommand }
        let deadline = dueDay || timeText.lowercased().hasPrefix("entro ")
        guard !deadline || (!move && !delete && times.count <= 1) else { throw AgendaError.unclearCommand }

        text = text.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: ",. ")))
        let kind = move || delete ? nil : creationKind(in: &text, deadline: deadline)

        // Do not turn dangling instructions, multiple dates or a second activity into a title.
        let ambiguousTime = #"\b(?:alle|dalle|ore|ogni|prossim[oa]|settimana|tra|fra|minuti|ora|mezz[oa]|fino|ieri|mattina|sera|pomeriggio|stanotte|mezzogiorno|mezzanotte|am|pm)\b|[\d/;?!:]"#
        let otherInstruction = #"\b(?:poi|oppure|anche|e|o|anziché|non|sposta|elimina|cancella|modifica|rimanda|rimuovi|annulla|ripeti|rinomina|cambia|anticipa|posticipa|cerca|mostra|quando|quali)\b"#
        let uncertainty = #"\b(?:forse|se|circa|verso|eventualmente|probabilmente|magari|qualcosa|cosa|sono libero|ho impegni|anzi|meglio|intorno|più o meno|potrei|indicativamente|da confermare|saltat[oa]|annullat[oa]|volevo dire|correggi|verifica disponibilità|che impegni|fammi vedere|sospendi)\b"#
        let unsupported = #"\b(?:entro|mezzoretta|settimane|settimanale|giornalier[oa]|mensile|annual[ei]|tutt[ie] (?:i|le)|prima di|dopo le)\b"#
        guard !text.matches(datePattern), !text.matches(ambiguousTime),
              !text.matches(otherInstruction), !text.matches(uncertainty), !text.matches(unsupported) else {
            throw AgendaError.unclearCommand
        }

        let action: Command.Action
        if move || delete {
            _ = text.take(#"^(?:(?:il |l')?evento\s+)?(?:(?:il|la|lo|un|una)\s+|l')"#)
            _ = text.take(#"^evento\s+"#)
            guard !text.isEmpty else { throw AgendaError.unclearCommand }
            let target: Target = text.lowercased() == "ultimo evento" ? .last : .title(text)
            action = move ? .move(target) : .delete(target)
        } else {
            guard day != nil || !times.isEmpty || !verb.isEmpty || kind != nil else { throw AgendaError.unclearCommand }
            let title = text.prefix(1).uppercased() + text.dropFirst()
            action = .create(title)
        }
        return Command(action: action, day: day, weekday: weekday,
                       start: times.first, end: times.count == 2 ? times[1] : nil,
                       implicitAction: verb.isEmpty && kind == nil && !text.isEmpty, kindOverride: kind)
    }

    // Remove command words only. Keep meaningful nouns such as "riunione" in the title.
    private func creationKind(in text: inout String, deadline: Bool) -> EventKind? {
        _ = text.take(#"^(?:un )?evento\b"#)
        var kind: EventKind?
        if text.take(#"^(?:(?:un )?(?:reminder|promemoria)|ricordami|rammentami|avvisami)\b"#) != nil {
            kind = .reminder
        } else if text.take(#"^(?:una )?(?:scadenza|deadline)\b"#) != nil {
            kind = .deadline
        } else if text.take(#"^(?:un )?avviso\b"#) != nil {
            kind = .notice
        } else if text.take(#"^(?:una )?riunione(?=\s*(?::|con (?:il )?titolo\b))"#) != nil {
            kind = .meeting
        } else if text.take(#"^(?:un )?appuntamento(?=\s*(?::|con (?:il )?titolo\b))"#) != nil {
            kind = .appointment
        }
        if kind != nil {
            _ = text.take(#"^(?:di|per)\s+"#)
            _ = text.take(#"^:"#)
        }
        _ = text.take(#"^(?:con (?:il )?titolo|dal titolo|titolo)\b\s*:?"#)
        return kind ?? (deadline ? .deadline : nil)
    }

    private func parseTime(_ token: Substring) throws -> ClockTime {
        let numbers = token.split { $0 == ":" || $0 == "." }.compactMap { Int($0) }
        guard let hour = numbers.first, hour < 24, (numbers.last ?? 0) < 60 else {
            throw AgendaError.invalidTime
        }
        return ClockTime(hour, numbers.count == 2 ? numbers[1] : 0)
    }

    private func resolveDay(_ value: String, now: Date) throws -> (Date?, Bool) {
        let name = value.lowercased().folding(options: .diacriticInsensitive, locale: calendar.locale)
        let today = calendar.startOfDay(for: now)
        if name.isEmpty { return (nil, false) }
        if let days = ["oggi", "domani", "dopodomani"].firstIndex(of: name) {
            return (calendar.date(byAdding: .day, value: days, to: today), false)
        }
        if let index = weekdays.firstIndex(of: name) {
            let offset = (index + 1 - calendar.component(.weekday, from: today) + 7) % 7
            return (calendar.date(byAdding: .day, value: offset, to: today), true)
        }
        let parts = name.components(separatedBy: name.contains("/") ? "/" : " ")
        guard (2...3).contains(parts.count), let day = Int(parts[0]),
              let month = Int(parts[1]) ?? months.firstIndex(of: parts[1]).map({ $0 + 1 })
        else { throw AgendaError.invalidDay }
        var year = parts.count == 3 ? Int(parts[2]) ?? 0 : calendar.component(.year, from: today)
        if parts.count == 2, month * 100 + day < calendar.component(.month, from: today) * 100 + calendar.component(.day, from: today) {
            year += 1
        }
        let components = DateComponents(year: year, month: month, day: day)
        guard (1...9999).contains(year), components.isValidDate(in: calendar),
              let date = calendar.date(from: components) else { throw AgendaError.invalidDay }
        return (date, false)
    }
}

private extension String {
    func matches(_ pattern: String) -> Bool {
        range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    mutating func take(_ pattern: String) -> String? {
        guard let range = range(of: pattern, options: [.regularExpression, .caseInsensitive]) else { return nil }
        let match = String(self[range])
        replaceSubrange(range, with: " ")
        self = trimmingCharacters(in: .whitespaces)
        return match
    }
}
