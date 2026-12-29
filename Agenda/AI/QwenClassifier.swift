import Foundation

#if canImport(llama)
import llama

actor QwenClassifier: IntentClassifier {
    private let file: URL
    private var session: Session?

    init(file: URL) {
        self.file = file
    }

    func unload() { session = nil }

    func classify(_ text: String) throws -> AgendaIntent {
        try Task.checkCancellation()
        if session == nil { session = try Session(file: file) }
        guard let session else { throw ClassifierError.unavailable }
        return try session.predict(text)
    }

    // Only the owning actor touches these pointers. Cache the static instructions,
    // then remove the user tokens after each call, including on cancellation.
    private final class Session {
        private static let backend: Void = {
            llama_log_set({ _, _, _ in }, nil)
            llama_backend_init()
        }()
        private let model: OpaquePointer
        private let context: OpaquePointer
        private let vocab: OpaquePointer
        private var prefixLength: Int32 = 0
        private let instructions = """
        <|im_start|>system
        Classify the ACTION of the Italian calendar command. Focus on the first verb. Return just one label.
        add = no verb, activity, new appointment.
        move = sposta, rinvia, posticipa, anticipa, rimanda, cambia or reschedule.
        delete = togli, leva, annulla, elimina, cancella or remove.
        ask = question or uncertain plan.
        <|im_end|>
        <|im_start|>user
        Sabato calcio alle 9<|im_end|>
        <|im_start|>assistant\n<think>\n\n</think>\n\nadd<|im_end|>
        <|im_start|>user
        Mi rinvii la partita a giovedì<|im_end|>
        <|im_start|>assistant\n<think>\n\n</think>\n\nmove<|im_end|>
        <|im_start|>user
        Togli il colloquio di martedì alle 11<|im_end|>
        <|im_start|>assistant\n<think>\n\n</think>\n\ndelete<|im_end|>
        <|im_start|>user

        """

        init(file: URL) throws {
            _ = Self.backend
            var params = llama_model_default_params()
            #if os(macOS) || targetEnvironment(simulator)
            // The benchmark and the simulator must work without a Metal device.
            params.n_gpu_layers = 0
            var noGPU: OpaquePointer?
            let loaded = withUnsafeMutablePointer(to: &noGPU) { devices in
                params.devices = devices
                return llama_model_load_from_file(file.path, params)
            }
            #else
            params.n_gpu_layers = 99
            let loaded = llama_model_load_from_file(file.path, params)
            #endif
            guard let loaded else {
                throw ClassifierError.unavailable
            }
            var options = llama_context_default_params()
            options.n_ctx = 512
            options.n_batch = 512
            options.n_ubatch = 128
            options.n_threads = 4
            options.n_threads_batch = 4
            guard let vocab = llama_model_get_vocab(loaded),
                  let context = llama_init_from_model(loaded, options) else {
                llama_model_free(loaded)
                throw ClassifierError.unavailable
            }
            model = loaded
            self.vocab = vocab
            self.context = context
        }

        deinit {
            llama_free(context)
            llama_model_free(model)
        }

        private func tokens(_ text: String, special: Bool = false) throws -> [llama_token] {
            var ids = [llama_token](repeating: 0, count: 512)
            let count = llama_tokenize(vocab, text, Int32(text.utf8.count), &ids, 512, false, special)
            guard count > 0 else { throw AgendaError.unclearCommand }
            return Array(ids.prefix(Int(count)))
        }

        private func decode(_ tokens: [llama_token]) throws {
            try Task.checkCancellation()
            var ids = tokens
            let status = ids.withUnsafeMutableBufferPointer {
                llama_decode(context, llama_batch_get_one($0.baseAddress, Int32($0.count)))
            }
            guard status == 0 else { throw ClassifierError.unavailable }
            try Task.checkCancellation()
        }

        func predict(_ text: String) throws -> AgendaIntent {
            guard text.count <= 300, text.utf8.count <= 1200 else { return .clarify }
            let memory = llama_get_memory(context)
            defer {
                if prefixLength == 0 || !llama_memory_seq_rm(memory, 0, prefixLength, -1) {
                    llama_memory_clear(memory, true)
                    prefixLength = 0
                }
            }
            if prefixLength == 0 {
                let prefix = try tokens(instructions, special: true)
                try decode(prefix)
                prefixLength = Int32(prefix.count)
            }
            let request = try tokens(text) + tokens("<|im_end|>\n<|im_start|>assistant\n<think>\n\n</think>\n\n", special: true)
            guard request.count + Int(prefixLength) <= 512 else { return .clarify }
            try decode(request)
            guard let logits = llama_get_logits_ith(context, -1) else { throw ClassifierError.unavailable }
            var scores: [(intent: AgendaIntent, score: Float)] = []
            for intent in AgendaIntent.allCases {
                let id = try tokens(intent.rawValue)
                guard id.count == 1 else { throw ClassifierError.unavailable }
                scores.append((intent, logits[Int(id[0])]))
            }
            scores.sort { $0.score > $1.score }
            guard scores[0].score - scores[1].score >= 0.3 else { return .clarify }
            return scores[0].intent
        }
    }
}
#endif
