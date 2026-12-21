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
        await model.submit(now: now)
        await model.submit(now: now)
        let event = try XCTUnwrap(model.receipt?.event)
        XCTAssertEqual(store.records, [event])
        XCTAssertTrue(model.text.isEmpty)
        XCTAssertEqual(model.selectedDay, date(22, 0))
        model.text = "Elimina l’ultimo evento"
        await model.submit(now: now)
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
        await model.submit(now: now)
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
