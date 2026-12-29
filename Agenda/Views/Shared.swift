import SwiftUI

extension Date {
    func label(_ pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "it_IT")
        formatter.calendar = .agenda
        formatter.dateFormat = pattern
        let text = formatter.string(from: self)
        return text.prefix(1).uppercased() + text.dropFirst()
    }
}

extension Event {
    var timeLabel: String {
        if allDay { return "Tutto il giorno" }
        let sameDay = Calendar.agenda.isDate(start, inSameDayAs: end)
        return start.label("HH:mm") + " – " + end.label(sameDay ? "HH:mm" : "d MMM, HH:mm")
    }
    var details: String { start.label("EEE d MMM yyyy") + " · " + timeLabel }
    var summary: String { "\(title)\n\(kind.name) · \(details)" }
}

struct SolidButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .padding(.horizontal, 18)
            .frame(minHeight: 46)
            .foregroundStyle(Color(uiColor: .systemBackground))
            .background(Color.primary, in: Capsule())
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}

struct EventRow: View {
    let event: Event
    var showDate = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if !showDate && !event.allDay && Calendar.agenda.isDate(event.start, inSameDayAs: event.end) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 18) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(event.start.label("HH:mm")).font(.body.monospacedDigit())
                                Text(event.end.label("HH:mm")).font(.subheadline.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            .fixedSize()
                            eventInfo(includeTime: false)
                        }
                        eventInfo(includeTime: true)
                    }
                } else {
                    eventInfo(includeTime: true)
                }
                Spacer(minLength: 0)
                Image(systemName: event.readOnlyReason == nil ? "chevron.right" : "lock")
                    .font(.subheadline.weight(.medium))
                    .accessibilityHidden(true)
            }
            .multilineTextAlignment(.leading)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(event.readOnlyReason == nil ? "Apri evento" : "Apri in sola lettura")
    }

    private func eventInfo(includeTime: Bool) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(event.title).font(.headline)
            if includeTime {
                Text(showDate ? event.details : event.timeLabel).font(.subheadline.monospacedDigit())
            }
            Label(event.calendarName.isEmpty ? event.kind.name : "\(event.kind.name) · \(event.calendarName)",
                  systemImage: event.kind.symbol)
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct AccessPanel: View {
    @ObservedObject var model: AgendaModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Accesso al calendario", systemImage: "calendar.badge.exclamationmark")
                .font(.headline)
            switch model.access {
            case .notDetermined, .writeOnly:
                Text("Per mostrare e modificare gli impegni serve l’accesso completo. I nuovi eventi vanno nel calendario predefinito di iPhone.")
                Button("Consenti accesso") {
                    Task { await model.requestAccess() }
                }
                .buttonStyle(SolidButton())
                .disabled(model.busy)
            case .denied:
                Text("L’accesso è disattivato. In Impostazioni scegli Calendari e consenti l’accesso completo.")
                Button("Apri Impostazioni") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(SolidButton())
            case .restricted:
                Text("Le restrizioni di questo iPhone impediscono l’accesso agli eventi.")
            case .full:
                EmptyView()
            }
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
    }
}
