import SwiftUI
import SwiftData

struct ProgramBuilderView: View {
    let isOnboarding: Bool

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var profiles: [UserProfile]
    @State private var viewModel = ProgramBuilderViewModel()

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 12)]

    var body: some View {
        let blueprint = viewModel.blueprint

        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if isOnboarding {
                    VStack(alignment: .leading, spacing: 14) {
                        LanguagePicker()
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L("Hoş geldin 👋", "Welcome 👋")).font(.largeTitle.bold())
                            Text(L("Birkaç soruyla sana uygun programı hazırlayalım.",
                                   "A few questions and your program is ready."))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                locationSection
                if viewModel.location == .home { equipmentSection }
                levelSection
                frequencySection
                previewSection(blueprint)
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle(isOnboarding ? "" : L("Program Oluştur", "Build Program"))
        .navigationBarTitleDisplayMode(.inline)
        // Başlıksız onboarding'de kaydırılan içerik saat/pil satırının altından görünmesin.
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            if !isOnboarding {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Vazgeç", "Cancel")) { dismiss() }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                if viewModel.save(in: context), !isOnboarding { dismiss() }
            } label: {
                Label(isOnboarding ? L("PROGRAMI OLUŞTUR", "CREATE PROGRAM") : L("PROGRAMI DEĞİŞTİR", "REPLACE PROGRAM"),
                      systemImage: "sparkles")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(blueprint.days.allSatisfy(\.exercises.isEmpty))
            .padding()
            .background(.ultraThinMaterial)
        }
        .alert(L("Hata", "Error"), isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button(L("Tamam", "OK"), role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .onAppear { viewModel.loadIfNeeded(profile: profiles.first) }
    }

    // MARK: Bölümler

    private var locationSection: some View {
        section(L("Nerede çalışacaksın?", "Where will you train?")) {
            HStack(spacing: 12) {
                ForEach(TrainingLocation.allCases) { location in
                    SelectableTile(
                        title: location.title,
                        icon: location.icon,
                        isSelected: viewModel.location == location
                    ) {
                        viewModel.location = location
                    }
                }
            }
        }
    }

    private var equipmentSection: some View {
        section(L("Evde hangi ekipmanların var?", "What equipment do you have at home?")) {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(Equipment.homeSelectable) { item in
                    SelectableTile(
                        title: item.title,
                        icon: item.icon,
                        isSelected: viewModel.equipment.contains(item)
                    ) {
                        viewModel.toggle(item)
                    }
                }
            }
            Text(viewModel.isBodyweightOnly
                 ? L("Hiçbir şey seçmedin: program sadece vücut ağırlığı hareketlerinden oluşacak.",
                     "Nothing selected: the program will use bodyweight exercises only.")
                 : L("Seçmediğin ekipmanı gerektiren hiçbir hareket önerilmez.",
                     "No exercise that needs equipment you didn't select will be suggested."))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var levelSection: some View {
        section(L("Seviyen", "Your level")) {
            ChipPicker<ExperienceLevel>(
                options: ExperienceLevel.allCases.map { ChipPicker<ExperienceLevel>.Option(value: $0, title: $0.title) },
                selection: $viewModel.level
            )
        }
    }

    private var frequencySection: some View {
        section(L("Haftada kaç gün?", "How many days a week?")) {
            ChipPicker<Int>(
                options: (2...6).map { ChipPicker<Int>.Option(value: $0, title: "\($0)") },
                selection: $viewModel.daysPerWeek
            )
            .accessibilityLabel(L("Gün sayısı", "Number of days"))

            Text(L("Bölünme", "Split")).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            ChipPicker<SplitType?>(
                options: [ChipPicker<SplitType?>.Option(value: nil, title: L("Otomatik", "Auto"))]
                    + SplitType.allCases.map { ChipPicker<SplitType?>.Option(value: $0, title: $0.shortTitle) },
                selection: $viewModel.splitOverride
            )

            Text(L("Önerilen: \(viewModel.recommendedSplit.title) — her kas grubu haftada yaklaşık 2 kez çalışır.",
                   "Recommended: \(viewModel.recommendedSplit.title) — each muscle group is trained about twice a week."))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func previewSection(_ blueprint: ProgramBlueprint) -> some View {
        section("\(L("Önizleme", "Preview")) · \(blueprint.name)") {
            ForEach(Array(blueprint.days.enumerated()), id: \.offset) { index, day in
                VStack(alignment: .leading, spacing: 10) {
                    Text("\(L("Gün", "Day")) \(index + 1) · \(day.title)").font(.headline)
                    Text(day.focus).font(.subheadline).foregroundStyle(.secondary)
                    Divider()
                    ForEach(day.exercises, id: \.exercise.id) { item in
                        HStack(alignment: .firstTextBaseline) {
                            Text(item.exercise.name)
                            Spacer(minLength: 8)
                            Text("\(item.sets) × \(item.repsMin)–\(item.repsMax)")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        .font(.subheadline)
                    }
                }
                .card()
            }

            if !blueprint.unfilledPatterns.isEmpty {
                Label(
                    L("Mevcut ekipmanla şu kalıplar için hareket bulunamadı: ",
                      "No exercise found for these patterns with your equipment: ")
                        + blueprint.unfilledPatterns.map(\.title).joined(separator: ", "),
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(.footnote)
                .foregroundStyle(.orange)
            }

            Text(L("İpucu: Ağırlığın hafif kalıyorsa önce tekrarın üst sınırına çık, sonra inişi 3–4 saniyeye yavaşlat ve tek taraflı varyasyonlara geç. Her seti tükenişe 1–2 tekrar kala bitir.",
                   "Tip: If your weights feel light, first reach the top of the rep range, then slow the lowering phase to 3–4 seconds and move to single-limb variations. End each set 1–2 reps short of failure."))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.title3.bold())
            content()
        }
    }
}

private struct SelectableTile: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.7)) { action() }
        } label: {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .symbolEffect(.bounce, value: isSelected)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 88)
            .padding(8)
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .background {
                if isSelected {
                    shape.fill(Theme.accentGradient)
                        .shadow(color: Theme.accentSecondary.opacity(0.35), radius: 10, y: 5)
                } else {
                    shape.fill(Theme.card)
                }
            }
            .overlay(alignment: .topTrailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(8)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .overlay { shape.strokeBorder(Color.primary.opacity(isSelected ? 0 : 0.08), lineWidth: 1) }
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
