import Foundation

enum AgendaIntent: String, CaseIterable, Sendable {
    case create = "add", move, delete, clarify = "ask"
}

// Neither calendar contents nor write access cross this boundary.
protocol IntentClassifier: Sendable {
    func classify(_ text: String) async throws -> AgendaIntent
    func unload() async
}

enum ClassifierError: LocalizedError {
    case unavailable

    var errorDescription: String? {
        "L’IA locale non è disponibile. Scegli «Solo regole» o completa la scheda a mano."
    }
}
