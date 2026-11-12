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
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Hoş geldin 👋").font(.largeTitle.bold())
                        Text("Birkaç soruyla sana uygun programı hazırlayalım.")
                            .foregroundStyle(.secondary)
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
        .navigationTitle(isOnboarding ? "" : "Program Oluştur")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !isOnboarding {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button(isOnboarding ? "PROGRAMI OLUŞTUR" : "PROGRAMI DEĞİŞTİR") {
                if viewModel.save(in: context), !isOnboarding { dismiss() }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(blueprint.days.allSatisfy(\.exercises.isEmpty))
            .padding()
            .background(.ultraThinMaterial)
        }
        .alert("Hata", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .onAppear { viewModel.loadIfNeeded(profile: profiles.first) }
    }

    // MARK: Bölümler

    private var locationSection: some View {
        section("Nerede çalışacaksın?") {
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
        section("Evde hangi ekipmanların var?") {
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
                 ? "Hiçbir şey seçmedin: program sadece vücut ağırlığı hareketlerinden oluşacak."
                 : "Seçmediğin ekipmanı gerektiren hiçbir hareket önerilmez.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var levelSection: some View {
        section("Seviyen") {
            Picker("Seviye", selection: $viewModel.level) {
                ForEach(ExperienceLevel.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }

    private var frequencySection: some View {
        section("Haftada kaç gün?") {
            HStack {
                Text("\(viewModel.daysPerWeek) gün")
                    .font(.title2.bold())
                    .monospacedDigit()
                Spacer()
                Stepper("Gün sayısı", value: $viewModel.daysPerWeek, in: 2...6)
                    .labelsHidden()
            }
            .card()

            Picker("Bölünme", selection: $viewModel.splitOverride) {
                Text("Otomatik").tag(SplitType?.none)
                ForEach(SplitType.allCases) { Text($0.shortTitle).tag(SplitType?.some($0)) }
            }
            .pickerStyle(.segmented)

            Text("Önerilen: \(viewModel.recommendedSplit.title) — her kas grubu haftada yaklaşık 2 kez çalışır.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func previewSection(_ blueprint: ProgramBlueprint) -> some View {
        section("Önizleme · \(blueprint.name)") {
            ForEach(Array(blueprint.days.enumerated()), id: \.offset) { index, day in
                VStack(alignment: .leading, spacing: 10) {
                    Text("Gün \(index + 1) · \(day.title)").font(.headline)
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
                    "Mevcut ekipmanla şu kalıplar için hareket bulunamadı: "
                        + blueprint.unfilledPatterns.map(\.title).joined(separator: ", "),
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(.footnote)
                .foregroundStyle(.orange)
            }

            Text("İpucu: Ağırlığın hafif kalıyorsa önce tekrarın üst sınırına çık, sonra inişi 3–4 saniyeye yavaşlat ve tek taraflı varyasyonlara geç. Her seti tükenişe 1–2 tekrar kala bitir.")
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
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.title2)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 84)
            .padding(8)
            .foregroundStyle(isSelected ? .white : .primary)
            .background(
                isSelected ? Theme.accent : Theme.card,
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
