import SwiftUI

struct WriteScreen: View {
    @ObservedObject var model: AgendaModel
    @FocusState private var focused: Bool
    @Environment(\.dynamicTypeSize) private var size

    private var input: Binding<String> {
        Binding(get: { model.text }, set: {
            model.resetFeedback()
            model.text = $0
        })
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    focused = false
                    model.inCalendar = true
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "chevron.left").font(.body.weight(.semibold))
                        Text("Calendario")
                    }
                    .frame(minHeight: 48)
                }
                .accessibilityIdentifier("calendar")
                Spacer()
                if !size.isAccessibilitySize {
                    Text(Date.now.label("EEE d MMM"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Scrivi")
                        .font(.largeTitle.bold())
                        .accessibilityAddTraits(.isHeader)
                    composer
                    feedback
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 24)
                .padding(.bottom)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .padding(.horizontal, 20)
        .onAppear { focused = true }
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Domani palestra dalle 18 alle 19", text: input, axis: .vertical)
                .focused($focused)
                .font(.title3)
                .lineLimit(3...6)
                .submitLabel(.send)
                .onSubmit(submit)
                .accessibilityLabel("Scrivi un impegno")
                .accessibilityIdentifier("prompt")
                .disabled(model.busy)
            ViewThatFits(in: .horizontal) {
                HStack {
                    examples
                    Spacer()
                    send
                }
                VStack(alignment: .leading) {
                    examples
                    send
                }
            }
        }
        .padding(16)
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(Color.primary.opacity(focused ? 0.95 : 0.4), lineWidth: 1.25)
                .allowsHitTesting(false)
        }
    }

    private var examples: some View {
        Menu {
            ForEach(["Domani palestra dalle 18 alle 19", "Venerdì riunione alle 15:30",
                     "Sposta l’ultimo evento a domani alle 15", "Elimina l’ultimo evento"], id: \.self) { example in
                Button(example) {
                    input.wrappedValue = example
                    focused = true
                }
            }
        } label: {
            HStack(spacing: 5) {
                Text("Esempi")
                Image(systemName: "chevron.down").font(.caption.bold())
            }
            .font(.subheadline.weight(.medium))
            .frame(minHeight: 44)
        }
    }

    private func submit() {
        guard !model.busy, !model.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        focused = false
        Task { await model.submit() }
    }

    private var send: some View {
        Button(action: submit) {
            if model.busy {
                ProgressView().tint(Color(uiColor: .systemBackground))
            } else {
                HStack(spacing: 8) {
                    Text("Invia")
                    Image(systemName: "arrow.up").font(.body.bold())
                }
            }
        }
        .buttonStyle(SolidButton())
        .disabled(model.busy || model.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        .accessibilityIdentifier("submit")
    }

    @ViewBuilder private var feedback: some View {
        if let receipt = model.receipt {
            VStack(alignment: .leading, spacing: 0) {
                Label(receipt.message, systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.medium))
                EventRow(event: receipt.event) { model.open(receipt.event) }
                Divider()
            }
        } else if let message = model.message {
            if model.access == .denied || model.access == .restricted || model.access == .writeOnly {
                AccessPanel(model: model)
            } else {
                Text(message).font(.callout)
            }
            if !model.candidates.isEmpty {
                LazyVStack(spacing: 0) {
                    ForEach(model.candidates) { event in
                        EventRow(event: event) { model.choose(event) }
                        Divider()
                    }
                }
            } else if !model.text.isEmpty && model.access == .full {
                Button {
                    model.addManually(fromText: true)
                } label: {
                    Label("Usa il testo nella scheda", systemImage: "square.and.pencil")
                        .frame(minHeight: 44)
                }
            } else if model.access == .notDetermined {
                AccessPanel(model: model)
            }
        }
    }
}
