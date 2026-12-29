import Foundation

private actor MeasuredClassifier: IntentClassifier {
    let engine: any IntentClassifier
    private(set) var count = 0

    init(_ engine: any IntentClassifier) { self.engine = engine }

    func classify(_ text: String) async throws -> AgendaIntent {
        count += 1
        return try await engine.classify(text)
    }

    func unload() async { await engine.unload() }
}

// Standalone benchmark. Compile alongside Agenda/Core, outside the app target.
@main
struct Verifica {
    static func main() async throws {
        var classifier: MeasuredClassifier?
        if CommandLine.arguments.contains("--ia") {
            #if canImport(llama)
            let file = URL(fileURLWithPath: "Models/Qwen3-0.6B-Q8_0.gguf")
            classifier = MeasuredClassifier(QwenClassifier(file: file))
            #else
            throw ClassifierError.unavailable
            #endif
        }
        let previews = !CommandLine.arguments.contains("--automatico")
            && (classifier != nil || CommandLine.arguments.contains("--anteprime"))
        for (name, count) in [("sviluppo", 50), ("valutazione", 150)] {
            let initialCount = await classifier?.count ?? 0
            if name == "valutazione" && CommandLine.arguments.contains("--sviluppo") { break }
            let path = "docs/prove-interprete/\(name).tsv"
            let lines = try String(contentsOfFile: path, encoding: .utf8).split(whereSeparator: \.isNewline)
            guard lines.count == count + 1 else { throw CocoaError(.fileReadCorruptFile) }
            var passed = 0, simple = 0, passedSimple = 0, shouldWait = 0, unexpected = 0
            var ready = 0, unexpectedPreviews = 0, writes = 0
            var seen = Set<String>()
            print("\n\(name.uppercased())")
            for line in lines.dropFirst() {
                let cells = line.components(separatedBy: "\t")
                guard cells.count == 8, seen.insert(cells[0]).inserted else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                let id = cells[0], category = cells[1], fixture = cells[2], prompt = cells[3]
                let expected = cells[4]
                let result = try await run(fixture: fixture, prompt: prompt, classifier: classifier, previews: previews)
                // Historical "sposta" cases must show the exact new interval in a preview.
                let creation = expected.hasPrefix("crea | ")
                let needsPreview = (previews && creation) || expected.hasPrefix("sposta ")
                let needsWrite = !previews && creation
                let matches = expected == result.outcome ||
                    (expected == "chiarire" && ["bozza", "chiarimento"].contains(result.outcome))
                let ok = matches && needsPreview == result.preview &&
                    needsWrite == result.wrote && (needsWrite || result.keptText)
                if result.preview { ready += 1 }
                if result.wrote { writes += 1 }
                if !needsWrite && !(previews && needsPreview) {
                    shouldWait += 1
                    if result.wrote { unexpected += 1 }
                    if result.preview && !needsPreview { unexpectedPreviews += 1 }
                }
                if category == "semplice" {
                    simple += 1
                    if ok { passedSimple += 1 }
                }
                if ok { passed += 1 }
                if !ok || CommandLine.arguments.contains("--tutti") {
                    let status = ok ? "ok" : (result.wrote && !needsWrite ? "scrittura imprevista" : "errore")
                    print([id, status, prompt, result.outcome, result.wrote ? "sì" : "no"].joined(separator: "\t"))
                }
            }
            let metric = previews ? "Esiti con anteprima corretti" : "Esiti corretti"
            print("\(metric) \(passed)/\(count) · semplici \(passedSimple)/\(simple) · scritture impreviste \(unexpected)/\(shouldWait)")
            if previews {
                print("Proposte pronte \(ready) · proposte da evitare \(unexpectedPreviews)/\(shouldWait) · scritture totali \(writes)")
            } else {
                print("Creazioni richieste \(count - shouldWait) · scritture totali \(writes)")
            }
            if let classifier { print("Richieste a Qwen \(await classifier.count - initialCount)") }
        }
    }

    @MainActor
    static func run(fixture: String, prompt: String, classifier: (any IntentClassifier)?, previews: Bool) async throws
        -> (outcome: String, wrote: Bool, keptText: Bool, preview: Bool) {
        var calendar = Calendar.agenda
        calendar.timeZone = TimeZone(identifier: "Europe/Rome")!
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.calendar = calendar
        format.timeZone = calendar.timeZone
        format.dateFormat = "yyyy-MM-dd HH:mm"
        let now = format.date(from: "2026-12-23 12:00")!
        func event(_ id: String, _ title: String, _ start: String, _ end: String) -> Event {
            Event(id: id, title: title, start: format.date(from: start)!, end: format.date(from: end)!)
        }
        let lesson = event("L", "Lezione", "2026-12-24 10:00", "2026-12-24 10:45")
        let first = event("R1", "Riunione", "2026-12-24 09:00", "2026-12-24 09:45")
        let second = event("R2", "Riunione di progetto", "2026-12-28 15:00", "2026-12-28 16:30")
        let store = MemoryStore()
        switch fixture {
        case "vuoto": break
        case "lezione":
            store.records = [lesson]
            store.lastCreatedID = lesson.id
        case "agenda":
            store.records = [first, second, lesson]
            store.lastCreatedID = lesson.id
        case "scaduto":
            store.records = [first, second]
            store.lastCreatedID = "X"
        default: throw CocoaError(.fileReadCorruptFile)
        }

        let model = AgendaModel(store: store, calendar: calendar, now: now, classifier: classifier)
        let before = store.records
        let last = store.lastCreatedID
        model.text = prompt
        await model.submit(now: now, createImmediately: !previews)
        if model.message == ClassifierError.unavailable.localizedDescription { throw ClassifierError.unavailable }
        let wrote = before != store.records || last != store.lastCreatedID

        func details(_ title: String, _ start: Date, _ end: Date) -> String {
            [title, format.string(from: start), format.string(from: end)].joined(separator: " | ")
        }
        let outcome: String
        if let saved = model.receipt?.event, store.records.contains(saved) {
            let summary = details(saved.title, saved.start, saved.end)
            if store.records.count == before.count + 1, before.allSatisfy(store.records.contains),
               store.lastCreatedID == saved.id {
                outcome = "crea | " + summary
            } else if store.records.count == before.count, store.lastCreatedID == last,
                      before.contains(where: { $0.id == saved.id }),
                      before.filter({ $0.id != saved.id }).allSatisfy(store.records.contains) {
                outcome = "sposta \(saved.id) | " + summary
            } else {
                outcome = "scrittura inattesa"
            }
        } else if wrote {
            outcome = "scrittura inattesa"
        } else if let sheet = model.editor {
            if sheet.confirmDelete {
                outcome = "conferma \(sheet.original?.id ?? "-")"
            } else if !sheet.conflicts.isEmpty {
                outcome = "conflitto " + sheet.conflicts.map(\.id).joined(separator: ",")
            } else if sheet.awaitingSave, let span = try? sheet.draft.interval(in: calendar) {
                let action = sheet.original.map { "sposta \($0.id)" } ?? "crea"
                outcome = action + " | " + details(sheet.draft.title, span.start, span.end)
            } else if let original = sheet.original, let span = try? sheet.draft.interval(in: calendar) {
                outcome = "scheda \(original.id) | " + details(sheet.draft.title, span.start, span.end)
            } else {
                outcome = "bozza"
            }
        } else if !model.candidates.isEmpty {
            outcome = "scegli " + model.candidates.map(\.id).joined(separator: ",")
        } else {
            outcome = model.message == nil ? "nessun riscontro" : "chiarimento"
        }
        return (outcome, wrote, model.text == prompt, model.editor?.awaitingSave == true)
    }
}
