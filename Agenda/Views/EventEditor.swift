import SwiftUI

struct EventEditor: View {
    @ObservedObject var model: AgendaModel
    @State var session: EditorSession
    @State private var error: String?
    @State private var latest: Event?
    @State private var deleting = false
    @State private var finished = false
    @State private var showEndDay = false
    @FocusState private var editingTitle: Bool
    @Environment(\.dismiss) private var dismiss

    private var calendar: Calendar { model.calendar }
    private var original: Event? { session.original }
    private var draft: Draft { session.draft }
    private var readOnly: Bool { original?.readOnlyReason != nil }
    private var canEdit: Bool { !readOnly && model.access == .full && !finished }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(readOnly ? "Chiudi" : "Annulla") { dismiss() }
                    .frame(minHeight: 48)
                Spacer()
                if !readOnly {
                    Button("Salva") { save() }
                        .font(.headline)
                        .frame(minHeight: 48)
                        .disabled(!canEdit)
                        .accessibilityIdentifier("save")
                }
            }
            Divider()
            ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text(original == nil ? "Nuovo evento" : "Evento")
                            .font(.title.bold())
                            .accessibilityAddTraits(.isHeader)
                            .id("editorHeading")
                        if model.access != .full {
                            AccessPanel(model: model)
                        } else if let reason = original?.readOnlyReason, let original {
                            Text(original.summary).font(.headline)
                            Text(original.calendarName).foregroundStyle(.secondary)
                            Label(reason, systemImage: "lock")
                        } else {
                            if let hint = session.hint {
                                Text(hint).font(.callout)
                            }
                            if let latest {
                                changedPanel(latest)
                            } else if !session.conflicts.isEmpty {
                                conflictPanel
                            }
                            fields
                            if let name = original?.calendarName ?? model.service.store.destination {
                                Label(name, systemImage: "calendar").font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            if original != nil {
                                Button {
                                    editingTitle = false
                                    deleting = true
                                } label: {
                                    Label("Elimina evento", systemImage: "trash")
                                        .frame(maxWidth: .infinity, minHeight: 50)
                                        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder())
                                }
                                .disabled(!canEdit)
                                .padding(.top, 12)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 24)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: session.conflicts) { _, events in
                    if !events.isEmpty { reader.scrollTo("editorHeading", anchor: .top) }
                }
                .onChange(of: latest) { _, event in
                    if event != nil { reader.scrollTo("editorHeading", anchor: .top) }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .presentationDragIndicator(.visible)
        .onAppear {
            if session.confirmDelete {
                session.confirmDelete = false
                deleting = true
            } else if draft.title.isEmpty {
                editingTitle = true
            }
        }
        .onChange(of: session.draft) { _, _ in
            session.conflicts = []
            session.hint = nil
        }
        .alert("Eliminare questo evento?", isPresented: $deleting) {
            Button("Annulla", role: .cancel) {}
            Button("Elimina", role: .destructive) { delete() }
        } message: {
            Text(original?.summary ?? "")
        }
        .alert("Controlla l’evento", isPresented: Binding(
            get: { error != nil }, set: { if !$0 { error = nil } }
        )) {
            Button("OK") { error = nil }
        } message: {
            Text(error ?? "")
        }
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Titolo").font(.headline)
            TextField("Titolo dell’evento", text: $session.draft.title, axis: .vertical)
                .lineLimit(1...4)
                .padding(14)
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.primary.opacity(0.55)))
                .focused($editingTitle)
                .accessibilityIdentifier("title")
                .padding(.bottom, 6)
            HStack {
                Label("Tipo", systemImage: draft.kind.symbol)
                Spacer()
                Picker("Tipo", selection: $session.draft.kindOverride) {
                    Text("Automatico · \(EventKind.suggested(for: draft.title).name)")
                        .tag(EventKind?.none)
                    ForEach(EventKind.allCases, id: \.self) { kind in
                        Label(kind.name, systemImage: kind.symbol).tag(Optional(kind))
                    }
                }
                .labelsHidden()
                .accessibilityLabel("Tipo di impegno")
                .accessibilityIdentifier("kind")
            }
            .frame(minHeight: 44)
            if draft.kind.alertsAtStart && original?.kind != draft.kind {
                Text(model.demo ? "In demo non vengono inviate notifiche." : "Avviso di Calendario all’inizio dell’evento.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Divider()
            DatePicker("Giorno", selection: Binding(get: { draft.day }, set: {
                session.draft.changeDay(to: $0, calendar: calendar)
            }), displayedComponents: .date)
            .frame(minHeight: 44)
            Divider()
            DatePicker("Inizio", selection: clockBinding(start: true), displayedComponents: .hourAndMinute)
                .frame(minHeight: 44)
            Divider()
            DatePicker("Fine", selection: clockBinding(start: false), displayedComponents: .hourAndMinute)
                .frame(minHeight: 44)
            if showEndDay || !calendar.isDate(draft.day, inSameDayAs: draft.endDay) {
                DatePicker("Data di fine", selection: $session.draft.endDay, displayedComponents: .date)
                    .frame(minHeight: 44)
            } else {
                Button("Cambia data di fine") { showEndDay = true }
                    .font(.subheadline)
                    .frame(minHeight: 44)
            }
        }
        .datePickerStyle(.compact)
    }

    // Pick a wall time independently of the selected date, then validate it on save.
    private func clockBinding(start: Bool) -> Binding<Date> {
        let anchor = Date(timeIntervalSinceReferenceDate: 0)
        return Binding(get: {
            let time = start ? draft.start : draft.end
            return (try? time.resolve(on: anchor, in: calendar)) ?? anchor
        }, set: { date in
            let time = ClockTime(date, in: calendar)
            if start {
                let duration = (try? draft.interval(in: calendar).duration) ?? 3600
                session.draft.start = time
                if let from = try? time.resolve(on: draft.day, in: calendar) {
                    let to = from.addingTimeInterval(duration)
                    session.draft.end = ClockTime(to, in: calendar)
                    session.draft.endDay = calendar.startOfDay(for: to)
                }
            } else {
                session.draft.end = time
            }
        })
    }

    private var conflictPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Orari sovrapposti", systemImage: "clock.badge.exclamationmark")
                .font(.headline)
            if let range = try? draft.interval(in: calendar) {
                Text(Event(id: "", title: draft.title, start: range.start, end: range.end).summary)
                    .font(.callout.weight(.medium))
            }
            ForEach(session.conflicts) { conflict in
                Divider()
                Text(conflict.summary).font(.callout)
            }
            Text("Cambia l’orario qui sotto oppure conferma la sovrapposizione.")
                .font(.subheadline)
            Button(session.conflicts.count == 1 ? "Mantieni entrambi" : "Mantieni tutti") {
                save(accepting: session.conflicts)
            }
            .buttonStyle(SolidButton())
            .disabled(!canEdit)
        }
        .padding(16)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }

    private func changedPanel(_ event: Event) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(AgendaError.changed(event).localizedDescription).font(.headline)
            Text(event.summary)
            Button("Carica versione aggiornata") {
                session.original = event
                session.draft = Draft(event, calendar: calendar)
                latest = nil
            }
            .buttonStyle(SolidButton())
        }
        .padding(16)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }

    private func save(accepting conflicts: [Event] = []) {
        guard canEdit else { return }
        editingTitle = false
        do {
            let saved = try model.service.save(draft, replacing: original, accepting: conflicts)
            finished = true
            model.finish(saved: saved, session: session)
        } catch {
            handle(error)
        }
    }

    private func delete() {
        guard canEdit, let original else { return }
        do {
            try model.service.delete(original)
            finished = true
            model.finish(saved: nil, session: session)
        } catch {
            handle(error)
        }
    }

    private func handle(_ problem: Error) {
        switch problem {
        case AgendaError.conflict(let events):
            session.conflicts = events
        case AgendaError.changed(let event):
            latest = event
        case AgendaError.access:
            model.refresh()
        default:
            error = problem.localizedDescription
        }
    }
}
