import Foundation
import Observation
import SwiftData

/// Uygulama genelinde aktif antrenman sunumunu yöneten koordinatör.
@MainActor
@Observable
final class AppRouter {
    /// nil değilse antrenman ekranı tam ekran açılır.
    var activeSession: WorkoutSession?

    /// Ekran kapandıktan sonra silinecek oturum (görünüm hâlâ modeli okurken silmemek için).
    private var pendingDiscard: WorkoutSession?

    /// Yarım kalmış bir antrenman varsa onu açar, yoksa verilen gün için yenisini başlatır.
    func start(day: ProgramDay, in context: ModelContext) {
        let service = WorkoutSessionService(context: context)
        activeSession = service.unfinishedSession(owner: day.program?.ownerID) ?? service.start(day: day)
    }

    func resume(_ session: WorkoutSession) {
        activeSession = session
    }

    func discard(_ session: WorkoutSession) {
        pendingDiscard = session
        activeSession = nil
    }

    func flushPendingDiscard(in context: ModelContext) {
        guard let session = pendingDiscard else { return }
        pendingDiscard = nil
        context.delete(session)
        try? context.save()
    }
}
