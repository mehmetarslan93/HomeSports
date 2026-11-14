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
        // İki dilde de aranabilsin: kullanıcı "şınav" da yazsa "push-up" da yazsa bulur.
        return base.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
                || $0.baseName.localizedCaseInsensitiveContains(searchText)
                || $0.primaryMuscle.title.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        let exercises = filtered

        NavigationStack {
            List {
                Toggle(L("Sadece ekipmanıma uygun olanlar", "Only what fits my equipment"), isOn: $onlyMyEquipment)
                    .tint(Theme.accent)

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
                                        Text(exercise.equipment.summaryText(separator: " · "))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: L("Hareket veya kas ara", "Search exercise or muscle"))
            .overlay {
                if exercises.isEmpty {
                    ContentUnavailableView(
                        L("Sonuç yok", "No results"),
                        systemImage: "magnifyingglass",
                        description: Text(L("Aramayı değiştir ya da ekipman filtresini kapat.",
                                            "Change the search or turn off the equipment filter."))
                    )
                }
            }
            .navigationTitle(L("Kütüphane", "Library"))
        }
    }
}
