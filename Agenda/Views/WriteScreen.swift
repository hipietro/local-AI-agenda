import SwiftUI

struct WriteScreen: View {
    @ObservedObject var model: AgendaModel
    @State private var focused = false
    @AppStorage private var createImmediately: Bool
    @Environment(\.dynamicTypeSize) private var size

    init(model: AgendaModel) {
        self.model = model
        // Enabling one-tap creation in the demo must not change a real calendar.
        _createImmediately = AppStorage(wrappedValue: model.demo,
                                        model.demo ? "createOnSubmit.demo" : "createOnSubmit.calendar")
    }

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
                    let heading = size.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading))
                        : AnyLayout(HStackLayout())
                    heading {
                        Text("Scrivi")
                            .font(.largeTitle.bold())
                            .accessibilityAddTraits(.isHeader)
                        if !size.isAccessibilitySize { Spacer() }
                        if model.hasAI { interpreterMenu }
                    }
                    composer
                    Toggle(isOn: $createImmediately) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Salva all’invio").font(.body.weight(.medium))
                            Text("Solo nuovi impegni con titolo, giorno e ora, senza sovrapposizioni.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    .tint(Color(uiColor: .darkGray))
                    .disabled(model.busy)
                    .accessibilityIdentifier("createOnSubmit")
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

    private var interpreterMenu: some View {
        Menu {
            Picker("Interprete", selection: Binding(get: { model.useAI }, set: model.setAI)) {
                Text("IA locale · Qwen3").tag(true)
                Text("Solo regole").tag(false)
            }
        } label: {
            HStack(spacing: 5) {
                Text(model.useAI ? "IA locale" : "Solo regole")
                Image(systemName: "chevron.down").font(.caption.bold())
            }
            .font(.subheadline.weight(.medium))
            .frame(minHeight: 44)
        }
        .disabled(model.busy)
        .accessibilityIdentifier("interpreter")
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 12) {
            PromptField(text: input, focused: $focused, submit: submit)
                .disabled(model.busy)
                .overlay(alignment: .topLeading) {
                    if model.text.isEmpty {
                        Text("Domani palestra dalle 18 alle 19")
                            .font(.title3)
                            .foregroundStyle(.tertiary)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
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
                     "Ricordami di chiamare Luca domani alle 10",
                     "Consegnare la relazione entro venerdì alle 16",
                     "Imposta un reminder per dopodomani alle 17 con titolo fai esercizio",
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
        .disabled(model.busy)
    }

    private func submit() {
        guard !model.busy, !model.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        focused = false
        let immediate = createImmediately
        Task {
            await model.submit(createImmediately: immediate)
            if model.text.isEmpty && !model.inCalendar && model.editor == nil { focused = true }
        }
    }

    private var send: some View {
        Button(action: submit) {
            if model.busy {
                ProgressView().tint(Color(uiColor: .systemBackground))
                    .accessibilityLabel("Elaborazione in corso")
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

// Keep multiline wrapping, but handle the Return key before a newline enters the draft.
private struct PromptField: UIViewRepresentable {
    @Binding var text: String
    @Binding var focused: Bool
    let submit: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.delegate = context.coordinator
        view.backgroundColor = .clear
        view.font = .preferredFont(forTextStyle: .title3)
        view.adjustsFontForContentSizeCategory = true
        view.textContainer.lineFragmentPadding = 0
        view.textContainerInset = .zero
        view.returnKeyType = .send
        view.accessibilityLabel = "Scrivi un impegno"
        view.accessibilityIdentifier = "prompt"
        return view
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? {
        guard let width = proposal.width, let line = uiView.font?.lineHeight else { return nil }
        let height = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height
        return CGSize(width: width, height: ceil(min(line * 6, max(line * 3, height))))
    }

    func updateUIView(_ view: UITextView, context: Context) {
        context.coordinator.field = self
        if view.text != text { view.text = text }
        if view.isEditable != context.environment.isEnabled {
            view.isEditable = context.environment.isEnabled
        }
        if focused && view.isEditable && !view.isFirstResponder {
            view.becomeFirstResponder()
        } else if !focused && view.isFirstResponder {
            view.resignFirstResponder()
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var field: PromptField
        init(_ field: PromptField) { self.field = field }

        func textViewDidBeginEditing(_ textView: UITextView) {
            if !field.focused { field.focused = true }
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            if field.focused { field.focused = false }
        }

        func textViewDidChange(_ textView: UITextView) {
            field.text = textView.text
        }

        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange,
                      replacementText text: String) -> Bool {
            guard text == "\n" || text == "\r", textView.markedTextRange == nil else { return true }
            field.submit()
            return false
        }
    }
}
