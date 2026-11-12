import SwiftUI
import SwiftData

struct ExerciseLibraryView: View {
    @Query private var profiles: [UserProfile]
    @State private var searchText = ""
    @State private var onlyMyEquipment = true

    private var availableEquipment: Set<Equipment> {
        guard let profile = profiles.first else { return [] }
        return ProgramRequest(
            location: profile.location, equipment: profile.equipment,
            level: profile.level, daysPerWeek: profile.daysPerWeek, split: .fullBody
        ).effectiveEquipment
    }

    private var filtered: [Exercise] {
        let base = onlyMyEquipment ? ExerciseCatalog.available(for: availableEquipment) : ExerciseCatalog.all
        guard !searchText.isEmpty else { return base }
        return base.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        let exercises = filtered

        NavigationStack {
            List {
                Toggle("Sadece ekipmanıma uygun olanlar", isOn: $onlyMyEquipment)

                ForEach(MuscleGroup.allCases) { muscle in
                    let items = exercises.filter { $0.primaryMuscle == muscle }
                    if !items.isEmpty {
                        Section(muscle.title) {
                            ForEach(items) { exercise in
                                NavigationLink {
                                    ExerciseDetailView(exercise: exercise)
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(exercise.name)
                                        Text(exercise.equipment.isEmpty
                                             ? "Vücut ağırlığı"
                                             : exercise.equipment.map(\.title).sorted().joined(separator: " · "))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Hareket ara")
            .overlay {
                if exercises.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
            .navigationTitle("Kütüphane")
        }
    }
}
