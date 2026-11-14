import Foundation
import Observation
import SwiftData
import SwiftUI

/// Seçili kişi. Her kişinin kendi programı, geçmişi ve ağırlıkları vardır.
@Observable
final class PeopleStore {
    static let shared = PeopleStore()
    static let storageKey = "activePersonID"

    private(set) var activeID: UUID?

    private init() {
        activeID = UserDefaults.standard.string(forKey: Self.storageKey).flatMap(UUID.init(uuidString:))
    }

    func select(_ id: UUID?) {
        activeID = id
        UserDefaults.standard.set(id?.uuidString, forKey: Self.storageKey)
    }
}

extension Array where Element == UserProfile {
    var byCreation: [UserProfile] { sorted { $0.createdAt < $1.createdAt } }

    /// Seçili kişi; seçim yoksa ya da silinmişse ilk eklenen kişi.
    var active: UserProfile? {
        let id = PeopleStore.shared.activeID
        return first { $0.uuid == id } ?? byCreation.first
    }
}

extension Array where Element == WorkoutProgram {
    func owned(by person: UserProfile?) -> [WorkoutProgram] {
        guard let person else { return [] }
        return filter { $0.ownerID == person.uuid }
    }
}

extension Array where Element == WorkoutSession {
    func owned(by person: UserProfile?) -> [WorkoutSession] {
        guard let person else { return [] }
        return filter { $0.ownerID == person.uuid }
    }
}

enum PersonPalette {
    static let colors: [Color] = [
        Color(red: 1.0, green: 0.45, blue: 0.2),
        Color(red: 0.93, green: 0.25, blue: 0.5),
        Color(red: 0.2, green: 0.55, blue: 0.95),
        Color(red: 0.16, green: 0.7, blue: 0.45),
        Color(red: 0.55, green: 0.35, blue: 0.9),
        Color(red: 0.95, green: 0.7, blue: 0.1)
    ]

    static func color(_ index: Int) -> Color { colors[((index % colors.count) + colors.count) % colors.count] }
}

/// Tek kişilik eski sürümden geçiş: sahipsiz program ve antrenmanları ilk kişiye bağlar.
@MainActor
enum PeopleMigration {
    static func run(in context: ModelContext) {
        guard var profiles = try? context.fetch(FetchDescriptor<UserProfile>()) else { return }
        let programs = (try? context.fetch(FetchDescriptor<WorkoutProgram>())) ?? []
        let sessions = (try? context.fetch(FetchDescriptor<WorkoutSession>())) ?? []

        let orphanPrograms = programs.filter { $0.ownerID == nil }
        let orphanSessions = sessions.filter { $0.ownerID == nil }

        if profiles.isEmpty, !orphanPrograms.isEmpty {
            let profile = UserProfile(location: .home, equipment: [], level: .beginner, daysPerWeek: 3)
            context.insert(profile)
            profiles = [profile]
        }

        // Varsayılan değerli yeni sütun tüm eski satırlara aynı UUID'yi vermiş olabilir.
        var seen = Set<UUID>()
        for profile in profiles.byCreation {
            if seen.contains(profile.uuid) { profile.uuid = UUID() }
            seen.insert(profile.uuid)
        }

        guard let first = profiles.byCreation.first else { return }
        if first.displayName.isEmpty { first.displayName = L("Ben", "Me") }
        for program in orphanPrograms { program.ownerID = first.uuid }
        for session in orphanSessions { session.ownerID = first.uuid }
        if !orphanPrograms.isEmpty || !orphanSessions.isEmpty { try? context.save() }
    }
}
