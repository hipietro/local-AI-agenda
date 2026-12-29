import Foundation

enum EventKind: String, CaseIterable {
    case notice, deadline, reminder, meeting, appointment, study

    var name: String {
        switch self {
        case .notice: "Avviso"
        case .deadline: "Scadenza"
        case .reminder: "Promemoria"
        case .meeting: "Riunione"
        case .appointment: "Appuntamento"
        case .study: "Studio"
        }
    }

    var symbol: String {
        switch self {
        case .notice: "bell"
        case .deadline: "flag"
        case .reminder: "checklist"
        case .meeting: "person.2"
        case .appointment: "calendar"
        case .study: "book"
        }
    }

    var alertsAtStart: Bool {
        self == .notice || self == .deadline || self == .reminder
    }

    static func suggested(for title: String) -> Self {
        let text = title.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "it_IT"))
        let words = Set(text.split { !$0.isLetter }.map(String.init))
        if !words.isDisjoint(with: ["scadenza", "scade", "scadono", "deadline", "entro", "consegnare", "consegna"]) {
            return .deadline
        }
        if !words.isDisjoint(with: ["reminder", "promemoria", "ricordami", "avvisami", "rammentami"]) {
            return .reminder
        }
        if !words.isDisjoint(with: ["riunione", "meeting", "call", "briefing", "videoconferenza", "videocall"]) {
            return .meeting
        }
        if !words.isDisjoint(with: ["appuntamento", "visita", "dentista", "medico", "colloquio", "parrucchiere", "fisioterapia", "incontro"]) {
            return .appointment
        }
        if !words.isDisjoint(with: ["studio", "studiare", "lezione", "esame", "ripasso", "laboratorio", "seminario"]) {
            return .study
        }
        return .notice
    }
}

// Store only the category and calendar identifier. Leave titles, notes and URLs intact.
struct EventKinds {
    let defaults: UserDefaults

    private func key(_ id: String) -> String { "agenda.kind." + id }

    func kind(for id: String, title: String) -> EventKind {
        defaults.string(forKey: key(id)).flatMap(EventKind.init(rawValue:)) ?? .suggested(for: title)
    }

    func save(_ kind: EventKind, id: String, replacing oldID: String?) {
        defaults.set(kind.rawValue, forKey: key(id))
        if let oldID, oldID != id { remove(oldID) }
    }

    func remove(_ id: String) {
        defaults.removeObject(forKey: key(id))
    }
}
