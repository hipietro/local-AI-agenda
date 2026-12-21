import SwiftUI

struct CalendarScreen: View {
    @ObservedObject var model: AgendaModel
    @Environment(\.dynamicTypeSize) private var size

    private var calendar: Calendar { model.calendar }
    private var day: Date { model.selectedDay }
    private var events: [Event] { model.byDay[day] ?? [] }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if model.access != .full {
                        AccessPanel(model: model)
                    }
                    if size.isAccessibilitySize {
                        DatePicker("Giorno", selection: Binding(get: { day }, set: model.select),
                                   displayedComponents: .date)
                            .datePickerStyle(.compact)
                    } else {
                        monthHeader
                        grid
                    }
                    Divider()
                    Text(day.label("EEEE d MMMM"))
                        .font(.title3.bold())
                        .accessibilityAddTraits(.isHeader)
                    if model.access == .full {
                        if events.isEmpty {
                            Text("Nessun impegno per questo giorno.")
                                .foregroundStyle(.secondary)
                            Button {
                                model.addManually()
                            } label: {
                                Label("Aggiungi evento", systemImage: "plus")
                                    .font(.body.weight(.medium))
                                    .frame(minHeight: 44)
                            }
                        } else {
                            LazyVStack(spacing: 0) {
                                ForEach(events) { event in
                                    EventRow(event: event,
                                             showDate: !calendar.isDate(event.start, inSameDayAs: day)) {
                                        model.open(event)
                                    }
                                    Divider()
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 16)
                .padding(.bottom, 28)
            }
        }
        .padding(.horizontal, 16)
        .onAppear { model.refresh() }
    }

    private var header: some View {
        HStack {
            Button("Oggi") { model.select(.now) }
                .frame(minWidth: 44, minHeight: 48)
            Spacer()
            Button {
                model.inCalendar = false
            } label: {
                HStack(spacing: 7) {
                    Text("Scrivi")
                    Image(systemName: "chevron.right").font(.body.weight(.semibold))
                }
                .frame(minHeight: 48)
            }
            .accessibilityIdentifier("write")
            Spacer()
            Button {
                if model.access == .full {
                    model.addManually()
                } else {
                    Task {
                        await model.requestAccess()
                        if model.access == .full && model.inCalendar { model.addManually() }
                    }
                }
            } label: {
                Image(systemName: "plus")
                    .font(.title2.weight(.medium))
                    .frame(width: 44, height: 44)
                    .foregroundStyle(Color(uiColor: .systemBackground))
                    .background(Color.primary, in: Circle())
            }
            .disabled(model.busy || model.access == .denied || model.access == .restricted)
            .accessibilityLabel("Nuovo evento")
            .accessibilityIdentifier("add")
        }
        .padding(.vertical, 4)
    }

    private var monthHeader: some View {
        HStack(spacing: 0) {
            Text(day.label("MMMM yyyy"))
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            Spacer()
            changeMonth(by: -1)
            changeMonth(by: 1)
        }
    }

    private func changeMonth(by offset: Int) -> some View {
        Button {
            model.select(calendar.shiftingMonth(day, by: offset))
        } label: {
            Image(systemName: offset < 0 ? "chevron.left" : "chevron.right")
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel(offset < 0 ? "Mese precedente" : "Mese successivo")
    }

    private var grid: some View {
        let dates = calendar.daysOfMonth(containing: day)
        let offset = (calendar.component(.weekday, from: dates.first ?? day) - calendar.firstWeekday + 7) % 7
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 2) {
            ForEach(["Lun", "Mar", "Mer", "Gio", "Ven", "Sab", "Dom"], id: \.self) { name in
                Text(name).font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 6)
                    .accessibilityHidden(true)
            }
            ForEach(0..<offset, id: \.self) { _ in
                Color.clear.frame(height: 44).accessibilityHidden(true)
            }
            ForEach(dates, id: \.self) { date in
                dayButton(date)
            }
        }
    }

    private func dayButton(_ date: Date) -> some View {
        let selected = calendar.isDate(day, inSameDayAs: date)
        let today = calendar.isDateInToday(date)
        let count = model.byDay[date]?.count ?? 0
        let label = (today ? "Oggi, " : "") + date.label("EEEE d MMMM yyyy")
        let value = count == 1 ? "1 evento" : "\(count) eventi"
        return Button {
            model.select(date)
        } label: {
            ZStack {
                if selected {
                    Circle().fill(Color.primary).frame(width: 43, height: 43)
                } else if today {
                    Circle().strokeBorder(Color.primary, lineWidth: 1).frame(width: 43, height: 43)
                }
                ZStack {
                    Text("\(calendar.component(.day, from: date))")
                        .font(.body.weight(selected || today ? .bold : .regular))
                        .monospacedDigit()
                        .offset(y: count > 0 ? -2 : 0)
                    if count > 0 { Circle().frame(width: 4, height: 4).offset(y: 13) }
                }
                .foregroundStyle(selected ? Color(uiColor: .systemBackground) : Color.primary)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue(model.access == .full ? value : "")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
