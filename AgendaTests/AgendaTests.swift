import Foundation
import XCTest
@testable import Agenda

final class AgendaTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar.agenda
        calendar.timeZone = TimeZone(identifier: "Europe/Rome")!
        return calendar
    }

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0, month: Int = 12, year: Int = 2026) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private var now: Date { date(21, 12) }
    private var interpreter: ItalianInterpreter { ItalianInterpreter(calendar: calendar) }
    private let store = MemoryStore()
    private var service: AgendaService { AgendaService(store: store, calendar: calendar) }

    private func draft(_ title: String = "Lezione", day: Int = 21, at hour: Int = 15) -> Draft {
        Draft(title: title, start: date(day, hour), end: date(day, hour + 1), calendar: calendar)
    }

    private func parse(_ text: String) throws -> Command {
        try interpreter.parse(text, now: now)
    }

    func testPromptToManualAndBack() throws {
        let proposal = try parse("Domani palestra dalle 18 alle 19").proposal(now: now, calendar: calendar)
        XCTAssertFalse(proposal.needsReview)
        let event = try service.save(proposal.draft)
        XCTAssertEqual(event.title, "Palestra")
        XCTAssertEqual(event.start, date(22, 18))
        XCTAssertEqual(event.end, date(22, 19))
        var edit = Draft(event, calendar: calendar)
        edit.title = "Piscina"
        _ = try service.save(edit, replacing: event)
        XCTAssertEqual(store.records.map(\.title), ["Piscina"])
        XCTAssertEqual(store.records.first?.id, event.id)
    }

    func testLastCreatedSurvivesServiceRecreationAndKeepsCurrentDuration() throws {
        let earlier = try service.save(draft(day: 28))
        var manual = draft()
        manual.end = ClockTime(15, 45)
        let latest = try service.save(manual)
        _ = try service.save(draft("Meccanica", day: 28), replacing: earlier)
        let move = try parse("Sposta l’ultimo evento a venerdì alle 15")
        XCTAssertEqual(move.action, .move(.last))
        let found = try XCTUnwrap(service.candidates(for: .last, now: now).first)
        XCTAssertEqual(found.id, latest.id)
        let proposal = try move.proposal(for: found, now: now, calendar: calendar)
        XCTAssertFalse(proposal.needsReview)
        let result = try service.save(proposal.draft, replacing: found)
        XCTAssertEqual(result.start, date(25, 15))
        XCTAssertEqual(result.end, date(25, 15, 45))
        XCTAssertEqual(store.records.count, 2)
        try service.delete(result)
        XCTAssertNil(store.lastCreatedID)
        XCTAssertThrowsError(try service.candidates(for: .last, now: now))
    }

    func testNamedCommandRequiresChoiceAndReview() throws {
        let a = try service.save(draft("Riunione", day: 24))
        let b = try service.save(draft("Riunione di progetto", day: 22))
        let command = try parse("Sposta la riunione")
        guard case .move(let target) = command.action else { return XCTFail() }
        XCTAssertEqual(try service.candidates(for: target, now: now), [b, a])
        XCTAssertTrue(try command.proposal(for: b, now: now, calendar: calendar).needsReview)
        let deletion = try parse("Elimina la riunione di domani alle 15")
        XCTAssertEqual(deletion.action, .delete(.title("riunione")))
        XCTAssertTrue(deletion.matchesDeletion(b, calendar: calendar))
        XCTAssertFalse(deletion.matchesDeletion(a, calendar: calendar))
        XCTAssertEqual(store.records.count, 2)
    }

    func testMissingFieldsAndAmbiguousCommands() throws {
        for text in ["Domani alle 10", "Domani palestra", "Dentista alle 10"] {
            XCTAssertTrue(try parse(text).proposal(now: now, calendar: calendar).needsReview, text)
        }
        for text in ["Un giorno andiamo al mare", "31/02/2027 Club alle 10", "Domani visita alle 25",
                     "Lunedì domani visita alle 15", "Domani cena alle 20 e cinema alle 21",
                     "Domani corsa alle 9:75", "Oggi corso dalle 15", "Ogni lunedì palestra alle 19",
                     "Sposta l'ultimo evento da martedì a venerdì alle 15"] {
            XCTAssertThrowsError(try parse(text), text)
        }
        let ambiguous = try parse("Lunedì palestra alle 10").proposal(now: now, calendar: calendar)
        XCTAssertTrue(ambiguous.needsReview)
        XCTAssertEqual(ambiguous.draft.day, date(28, 0))
    }

    func testDatesAndMidnight() throws {
        for text in ["Il 31 dicembre 2026 festa alle 23:30", "Festa 31/12 alle 23.30"] {
            let p = try parse(text).proposal(now: now, calendar: calendar)
            let interval = try p.draft.interval(in: calendar)
            XCTAssertEqual(interval.start, date(31, 23, 30))
            XCTAssertEqual(interval.end, date(1, 0, 30, month: 1, year: 2027))
        }
        XCTAssertEqual(try parse("Cena 02/01 alle 20").day, date(2, 0, month: 1, year: 2027))
        XCTAssertEqual(calendar.shiftingMonth(date(31, 0, month: 1), by: 1), date(28, 0, month: 2))
        XCTAssertEqual(calendar.daysOfMonth(containing: date(3, 0, month: 2, year: 2028)).count, 29)
    }

    func testDaylightSavingTransitions() throws {
        for (day, month) in [(29, 3), (25, 10)] {
            let transition = date(day, 0, month: month)
            XCTAssertThrowsError(try ClockTime(2, 30).resolve(on: transition, in: calendar))
            XCTAssertNoThrow(try ClockTime(3, 30).resolve(on: transition, in: calendar))
        }
    }

    func testValidationAndPermissions() throws {
        XCTAssertThrowsError(try service.save(draft("  ")))
        var invalid = draft()
        invalid.end = ClockTime(14)
        XCTAssertThrowsError(try service.save(invalid))
        invalid.end = ClockTime(15)
        XCTAssertThrowsError(try service.save(invalid))
        store.destination = nil
        XCTAssertThrowsError(try service.save(draft()))
        for access in [CalendarAccess.restricted, .denied, .writeOnly, .notDetermined] {
            store.access = access
            XCTAssertThrowsError(try service.save(draft())) { XCTAssertEqual($0 as? AgendaError, .access) }
        }
        XCTAssertTrue(store.records.isEmpty)
    }

    func testConflictAcceptsOnlyShownEvents() throws {
        let first = try service.save(draft())
        let second = try service.save(draft("Adiacente", at: 16))
        XCTAssertNoThrow(try service.save(draft(), replacing: first))
        var other = draft("Altro")
        other.end = ClockTime(16, 15)
        XCTAssertThrowsError(try service.save(other, accepting: [first])) {
            XCTAssertEqual($0 as? AgendaError, .conflict([first, second]))
        }
        _ = try service.save(other, accepting: [first, second])
        XCTAssertEqual(store.records.count, 3)
    }

    func testStaleEditDeleteAndReadOnly() throws {
        let original = try service.save(draft())
        let changed = try service.save(draft("Rinominato"), replacing: original)
        XCTAssertThrowsError(try service.save(draft(day: 24), replacing: original)) {
            XCTAssertEqual($0 as? AgendaError, .changed(changed))
        }
        XCTAssertThrowsError(try service.delete(original))
        store.records[0].readOnlyReason = "Serie"
        XCTAssertThrowsError(try service.delete(store.records[0]))
        store.records.removeAll()
        XCTAssertThrowsError(try service.save(draft(), replacing: changed))
        XCTAssertThrowsError(try service.candidates(for: .last, now: now))
    }
}

extension AgendaTests {
    @MainActor
    func testCalendarRoundTripAndCancelledEdit() async throws {
        let model = AgendaModel(store: store, calendar: calendar, now: now)
        model.text = "Domani alle 10"
        for _ in 1...2 {
            model.inCalendar = true
            model.refresh()
            model.select(date(23, 0))
            model.addManually()
            XCTAssertEqual(model.editor?.draft.day, date(23, 0))
            model.editor?.draft.title = "Prova"
            model.editor = nil
            model.inCalendar = false
        }
        XCTAssertEqual(model.text, "Domani alle 10")
        XCTAssertTrue(store.records.isEmpty)
        await model.submit(now: now)
        XCTAssertEqual(model.editor?.draft.start, ClockTime(10))
        XCTAssertEqual(model.editor?.draft.title, "")
        XCTAssertTrue(store.records.isEmpty)
    }

    @MainActor
    func testNoDoubleSubmissionAndDeleteWaitsForConfirmation() async throws {
        let model = AgendaModel(store: store, calendar: calendar, now: now)
        model.text = "Domani palestra dalle 18 alle 19"
        await model.submit(now: now, createImmediately: true)
        await model.submit(now: now, createImmediately: true)
        let event = try XCTUnwrap(model.receipt?.event)
        XCTAssertEqual(store.records, [event])
        XCTAssertTrue(model.text.isEmpty)
        XCTAssertEqual(model.selectedDay, date(22, 0))
        model.text = "Elimina l’ultimo evento"
        await model.submit(now: now, createImmediately: true)
        XCTAssertEqual(model.editor?.confirmDelete, true)
        XCTAssertEqual(model.editor?.original, event)
        model.editor = nil
        XCTAssertEqual(store.records, [event])
        XCTAssertEqual(model.text, "Elimina l’ultimo evento")
    }

    @MainActor
    func testPromptConflictAndManualFallback() async throws {
        let existing = try service.save(draft(day: 22))
        let model = AgendaModel(store: store, calendar: calendar, now: now)
        model.text = "Domani visita alle 15"
        await model.submit(now: now)
        XCTAssertEqual(model.editor?.conflicts, [existing])
        XCTAssertEqual(store.records, [existing])
        model.editor = nil
        model.text = "Un giorno andiamo al mare"
        await model.submit(now: now)
        XCTAssertNotNil(model.message)
        XCTAssertNil(model.editor)
        model.addManually(fromText: true)
        XCTAssertEqual(model.editor?.draft.title, model.text)
        XCTAssertEqual(store.records, [existing])
    }

    @MainActor
    func testAmbiguityAndAccessRevocation() async throws {
        let first = try service.save(draft("Riunione", day: 22))
        let second = try service.save(draft("Riunione", day: 23))
        let model = AgendaModel(store: store, calendar: calendar, now: now)
        model.text = "Sposta la riunione"
        await model.submit(now: now)
        XCTAssertEqual(model.candidates, [first, second])
        XCTAssertNil(model.editor)
        model.choose(second)
        XCTAssertEqual(model.editor?.original, second)
        model.inCalendar = true
        model.refresh()
        XCTAssertEqual(model.byDay[date(23, 0)], [second])
        store.access = .denied
        model.refresh()
        XCTAssertEqual(model.access, .denied)
        XCTAssertTrue(model.byDay.isEmpty)
        XCTAssertTrue(model.candidates.isEmpty)
        XCTAssertEqual(model.editor?.draft.title, second.title)
        XCTAssertEqual(store.records, [first, second])
    }

    @MainActor
    func testMovingDayReloadsListsAndReceipt() async throws {
        let model = AgendaModel(store: store, calendar: calendar, now: now)
        model.text = "Domani palestra alle 15"
        await model.submit(now: now, createImmediately: true)
        let old = try XCTUnwrap(model.receipt?.event)
        model.inCalendar = true
        model.refresh()
        model.open(old)
        var session = try XCTUnwrap(model.editor)
        session.draft.changeDay(to: date(23, 0), calendar: calendar)
        let updated = try service.save(session.draft, replacing: old)
        model.finish(saved: updated, session: session)
        XCTAssertEqual(model.receipt?.event, updated)
        XCTAssertEqual(model.selectedDay, date(23, 0))
        XCTAssertEqual(model.byDay[date(22, 0)], [])
        XCTAssertEqual(model.byDay[date(23, 0)], [updated])
        try service.delete(updated)
        model.refresh()
        XCTAssertNil(model.receipt)
        XCTAssertEqual(model.byDay[date(23, 0)], [])
    }
}

private struct FixedClassifier: IntentClassifier {
    let answer: AgendaIntent?
    func classify(_ text: String) async throws -> AgendaIntent {
        guard let answer else { throw ClassifierError.unavailable }
        return answer
    }
    func unload() async {}
}

private actor DelayedClassifier: IntentClassifier {
    private var completion: CheckedContinuation<AgendaIntent, Never>?
    private var started: CheckedContinuation<Void, Never>?

    func classify(_ text: String) async throws -> AgendaIntent {
        await withCheckedContinuation {
            completion = $0
            started?.resume()
            started = nil
        }
    }

    func waitForStart() async {
        if completion == nil {
            await withCheckedContinuation { started = $0 }
        }
    }

    func finish() {
        completion?.resume(returning: .create)
        completion = nil
    }
    func unload() async {}
}

extension AgendaTests {
    @MainActor
    func testIntentProtectionWithRulesOnly() async throws {
        let lesson = try service.save(draft(day: 22))
        let model = AgendaModel(store: store, calendar: calendar, now: now)
        for text in ["Forse domani palestra alle 18", "Se riesco domani dentista alle 9",
                     "Ho qualcosa domani alle 12", "Domani cena alle 20 circa",
                     "Domani prova alle 16 alle 18", "Spostala a venerdì alle 19",
                     "Togli la lezione di domani alle 15"] {
            model.text = text
            await model.submit(now: now)
            XCTAssertEqual(model.text, text)
            XCTAssertNotNil(model.message, text)
            XCTAssertNil(model.editor, text)
            XCTAssertEqual(store.records, [lesson])
        }
        model.text = "Spostami la lezione a venerdì alle 15"
        await model.submit(now: now)
        XCTAssertEqual(model.editor?.original, lesson)
        XCTAssertEqual(model.editor?.draft.day, date(25, 0))
        XCTAssertEqual(store.records, [lesson])
        XCTAssertEqual(try parse("Segna corso per il 28 dicembre alle 15").action, .create("Corso"))
    }

    @MainActor
    func testAIProposalDoesNotWriteAndRechecksConflictsOnSave() async throws {
        let model = AgendaModel(store: store, calendar: calendar, now: now, classifier: FixedClassifier(answer: .create))
        model.text = "Domani palestra dalle 18 alle 19"
        await model.submit(now: now)
        let preview = try XCTUnwrap(model.editor)
        XCTAssertTrue(preview.awaitingSave)
        XCTAssertEqual(preview.draft.title, "Palestra")
        XCTAssertTrue(store.records.isEmpty)
        let other = try service.save(draft(day: 22, at: 18))
        XCTAssertThrowsError(try model.service.save(preview.draft)) {
            XCTAssertEqual($0 as? AgendaError, .conflict([other]))
        }
        model.editor = nil
        await model.submit(now: now)
        XCTAssertEqual(model.editor?.conflicts, [other])
        XCTAssertEqual(store.records, [other])
    }

    @MainActor
    func testAIActionOnlyUsesExplicitTarget() async throws {
        let lesson = try service.save(draft(day: 22))
        for intent in [AgendaIntent.move, .delete] {
            let model = AgendaModel(store: store, calendar: calendar, now: now, classifier: FixedClassifier(answer: intent))
            model.text = "Domani palestra alle 18"
            await model.submit(now: now)
            XCTAssertNil(model.editor)
            XCTAssertNotNil(model.message)
            model.text = intent == .move ? "Puoi rinviare la lezione a venerdì alle 16" : "Togli la lezione di domani"
            await model.submit(now: now)
            XCTAssertEqual(model.editor?.original, lesson)
            XCTAssertEqual(model.editor?.confirmDelete, intent == .delete)
            XCTAssertEqual(model.editor?.draft.day, date(intent == .move ? 25 : 22, 0))
            XCTAssertEqual(store.records, [lesson])
        }
    }

    @MainActor
    func testAIAbstentionAndFailureKeepTextAndManualMode() async throws {
        for answer in [AgendaIntent.clarify, nil] {
            let model = AgendaModel(store: store, calendar: calendar, now: now, classifier: FixedClassifier(answer: answer))
            model.text = "Domani corsa alle 15"
            await model.submit(now: now)
            XCTAssertNotNil(model.message)
            XCTAssertFalse(model.busy)
            XCTAssertEqual(model.text, "Domani corsa alle 15")
            XCTAssertNil(model.editor)
            model.addManually(fromText: true)
            XCTAssertEqual(model.editor?.draft.title, model.text)
            XCTAssertTrue(store.records.isEmpty)
        }
    }

    @MainActor
    func testNoAIOverrideOfExplicitCommandsOrInvalidDates() async throws {
        let model = AgendaModel(store: store, calendar: calendar, now: now, classifier: FixedClassifier(answer: .delete))
        model.text = "Riunione il 31/02 alle 14"
        await model.submit(now: now)
        XCTAssertEqual(model.message, AgendaError.invalidDay.localizedDescription)
        model.text = "Crea palestra domani alle 18"
        await model.submit(now: now)
        XCTAssertEqual(model.editor?.draft.title, "Palestra")
        XCTAssertTrue(store.records.isEmpty)
        model.editor = nil
        model.setAI(false)
        await model.submit(now: now)
        XCTAssertTrue(store.records.isEmpty)
        let preview = try XCTUnwrap(model.editor)
        XCTAssertTrue(preview.awaitingSave)
        let event = try model.service.save(preview.draft)
        model.finish(saved: event, session: preview)
        XCTAssertEqual(model.receipt?.event, event)
        XCTAssertEqual(store.records.map(\.title), ["Palestra"])
    }

    @MainActor
    func testDiscardLateInferenceOnCalendarRoundTrip() async {
        let classifier = DelayedClassifier()
        let model = AgendaModel(store: store, calendar: calendar, now: now, classifier: classifier)
        model.text = "Domani corsa alle 15"
        let submission = Task { await model.submit(now: now) }
        await classifier.waitForStart()
        XCTAssertTrue(model.busy)
        await model.submit(now: now)
        model.inCalendar = true
        model.inCalendar = false
        await classifier.finish()
        await submission.value
        XCTAssertFalse(model.busy)
        XCTAssertNil(model.editor)
        XCTAssertNil(model.message)
        XCTAssertEqual(model.text, "Domani corsa alle 15")
        XCTAssertTrue(store.records.isEmpty)
    }
}

extension AgendaTests {
    func testCategoryAndTitleExtraction() throws {
        let cases: [(String, String, EventKind)] = [
            ("Imposta un reminder per dopodomani alle 17 con titolo fai esercizio", "Fai esercizio", .reminder),
            ("Domani alle 9 ricordami di chiamare Luca", "Chiamare Luca", .reminder),
            ("Promemoria: spesa domani alle 16", "Spesa", .reminder),
            ("Un avviso domani alle 10 per la riunione", "La riunione", .notice),
            ("Aggiungi una scadenza per il 28 dicembre alle 17 con titolo relazione", "Relazione", .deadline),
            ("Consegnare la relazione entro venerdì alle 16", "Consegnare la relazione", .deadline),
            ("Pagare la bolletta domani entro le 17", "Pagare la bolletta", .deadline),
            ("Scadenza: iscrizione venerdì alle 10", "Iscrizione", .deadline),
            ("Venerdì riunione di progetto alle 15", "Riunione di progetto", .meeting),
            ("Crea una riunione con titolo Progetto domani alle 15", "Progetto", .meeting),
            ("Visita oculistica il 26 dicembre alle 10", "Visita oculistica", .appointment),
            ("Esame di logica domani alle 12", "Esame di logica", .study),
            ("Domani palestra alle 15", "Palestra", .notice)
        ]
        for (text, title, kind) in cases {
            let result = try parse(text).proposal(now: now, calendar: calendar)
            XCTAssertEqual(result.draft.title, title, text)
            XCTAssertEqual(result.draft.kind, kind, text)
            XCTAssertFalse(result.needsReview, text)
        }
    }

    @MainActor
    func testReminderCanBeCreatedInOneSubmissionWithOrWithoutAI() async throws {
        let prompt = "imposta un reminder per dopodomani alle 17 con titolo fai esercizio"
        for classifier: FixedClassifier? in [nil, FixedClassifier(answer: nil)] {
            let memory = MemoryStore()
            let model = AgendaModel(store: memory, calendar: calendar, now: now, classifier: classifier)
            model.text = prompt
            await model.submit(now: now, createImmediately: true)
            let saved = try XCTUnwrap(model.receipt?.event)
            XCTAssertEqual(saved.kind, .reminder)
            XCTAssertEqual(saved.title, "Fai esercizio")
            XCTAssertEqual(saved.start, date(23, 17))
            XCTAssertEqual(memory.records, [saved])
            XCTAssertNil(model.editor)
            XCTAssertEqual(model.text, "")
        }
    }

    @MainActor
    func testOnlyNewCompleteEventsCanSkipReview() async throws {
        let model = AgendaModel(store: store, calendar: calendar, now: now, classifier: FixedClassifier(answer: .create))
        model.text = "Domani dentista alle 14"
        await model.submit(now: now)
        XCTAssertEqual(model.editor?.draft.kind, .appointment)
        XCTAssertTrue(store.records.isEmpty)
        model.editor = nil
        await model.submit(now: now, createImmediately: true)
        let saved = try XCTUnwrap(model.receipt?.event)
        XCTAssertEqual(saved.kind, .appointment)

        for text in ["Oggi palestra alle 10", "Promemoria domani alle 12", "Ricordami la spesa per venerdì",
                     "Scadenza bolletta", "Sposta l'ultimo evento a sabato alle 10", "Cancella l'ultimo evento",
                     "Domani call alle 14", "Domani piano alle 9 da confermare", "Domani yoga alle 8 ogni settimana",
                     "Forse domani palestra alle 18", "Domani alle 9, correggi in palestra", "Cosa ho domani alle 14?"] {
            model.text = text
            await model.submit(now: now, createImmediately: true)
            XCTAssertEqual(store.records, [saved], text)
            XCTAssertEqual(model.text, text)
            XCTAssertTrue(model.message != nil || model.editor != nil, text)
            if text == "Domani call alle 14" { XCTAssertEqual(model.editor?.conflicts, [saved]) }
            model.editor = nil
        }
    }

    @MainActor
    func testManualKindChangeSurvivesMoveAndReopening() async throws {
        var manual = draft("Esame", day: 22)
        XCTAssertEqual(manual.kind, .study)
        manual.kindOverride = .deadline
        let event = try service.save(manual)
        XCTAssertEqual(event.kind, .deadline)
        let model = AgendaModel(store: store, calendar: calendar, now: now)
        model.text = "Sposta l’ultimo evento a venerdì alle 13"
        await model.submit(now: now, createImmediately: true)
        let preview = try XCTUnwrap(model.editor)
        XCTAssertEqual(preview.draft.kind, .deadline)
        XCTAssertEqual(store.records, [event])
        let moved = try service.save(preview.draft, replacing: event)
        model.open(moved)
        XCTAssertEqual(model.editor?.draft.kind, .deadline)
        model.editor?.draft.kindOverride = nil
        XCTAssertEqual(model.editor?.draft.kind, .study)
    }

    func testLocalCategoryMigrationAndRemoval() throws {
        let suite = "test.agenda." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let kinds = EventKinds(defaults: defaults)
        kinds.save(.reminder, id: "original", replacing: nil)
        XCTAssertEqual(EventKinds(defaults: defaults).kind(for: "original", title: "Visita"), .reminder)
        kinds.save(.deadline, id: "new", replacing: "original")
        XCTAssertEqual(kinds.kind(for: "original", title: "Visita"), .appointment)
        XCTAssertEqual(kinds.kind(for: "new", title: "Prova"), .deadline)
        kinds.remove("new")
        XCTAssertEqual(kinds.kind(for: "new", title: "Prova"), .notice)
    }
}
