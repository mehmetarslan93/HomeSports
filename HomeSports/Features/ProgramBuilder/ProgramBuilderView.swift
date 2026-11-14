import SwiftUI
import SwiftData

/// Adım adım program oluşturucu: her ekranda tek soru, büyük seçim kutuları.
struct ProgramBuilderView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ProgramBuilderViewModel
    @FocusState private var nameFocused: Bool

    init(purpose: BuilderPurpose, existingCount: Int = 0) {
        _viewModel = State(initialValue: ProgramBuilderViewModel(purpose: purpose, existingCount: existingCount))
    }

    private var isFirstPerson: Bool {
        if case .firstPerson = viewModel.purpose { true } else { false }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                stepContent
                    .padding(.horizontal, 20)
                    .padding(.vertical, 24)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)
            .id(viewModel.step)
            .transition(.asymmetric(
                insertion: .move(edge: viewModel.isMovingForward ? .trailing : .leading).combined(with: .opacity),
                removal: .move(edge: viewModel.isMovingForward ? .leading : .trailing).combined(with: .opacity)
            ))
        }
        .background(Theme.background)
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .bottom) { bottomBar }
        .alert(L("Hata", "Error"), isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button(L("Tamam", "OK"), role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // MARK: Üst ve alt çubuk

    private var header: some View {
        HStack(spacing: 14) {
            Button {
                withAnimation(.snappy) { viewModel.back() }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .frame(width: 40, height: 40)
            }
            .opacity(viewModel.isFirstStep ? 0 : 1)
            .disabled(viewModel.isFirstStep)
            .accessibilityLabel(L("Geri", "Back"))

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.inset)
                    Capsule().fill(Theme.accentGradient)
                        .frame(width: proxy.size.width * viewModel.progress)
                }
            }
            .frame(height: 6)
            .animation(.snappy, value: viewModel.progress)

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline)
                    .frame(width: 40, height: 40)
            }
            .opacity(isFirstPerson ? 0 : 1)
            .disabled(isFirstPerson)
            .accessibilityLabel(L("Vazgeç", "Cancel"))
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    private var bottomBar: some View {
        Button {
            if viewModel.isLastStep {
                if viewModel.save(in: context), !isFirstPerson { dismiss() }
            } else {
                nameFocused = false
                withAnimation(.snappy) { viewModel.next() }
            }
        } label: {
            if viewModel.isLastStep {
                Label(L("PROGRAMI OLUŞTUR", "CREATE PROGRAM"), systemImage: "checkmark")
            } else {
                Text(L("DEVAM", "CONTINUE"))
            }
        }
        .buttonStyle(PrimaryButtonStyle())
        .disabled(!viewModel.canContinue)
        .padding()
        .background(.ultraThinMaterial)
    }

    // MARK: Adımlar

    @ViewBuilder
    private var stepContent: some View {
        switch viewModel.step {
        case .name: nameStep
        case .mode: modeStep
        case .pregnancy: pregnancyStep
        case .location: locationStep
        case .equipment: equipmentStep
        case .experience: experienceStep
        case .days: daysStep
        case .safety: safetyStep
        case .summary: summaryStep
        }
    }

    private var nameStep: some View {
        VStack(alignment: .leading, spacing: 28) {
            if isFirstPerson { LanguagePicker() }
            StepTitle(L("Kim antrenman yapacak?", "Who is training?"))

            HStack {
                Spacer()
                PersonAvatar(initial: viewModel.name.first.map { String($0).uppercased() } ?? "",
                             colorIndex: viewModel.colorIndex, size: 96)
                Spacer()
            }

            TextField(L("İsim", "Name"), text: $viewModel.name)
                .font(.title2.weight(.semibold))
                .textContentType(.givenName)
                .submitLabel(.next)
                .focused($nameFocused)
                .onSubmit { withAnimation(.snappy) { viewModel.next() } }
                .padding(.horizontal, 18)
                .frame(minHeight: 60)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

            HStack(spacing: 14) {
                ForEach(PersonPalette.colors.indices, id: \.self) { index in
                    Button {
                        viewModel.colorIndex = index
                    } label: {
                        Circle()
                            .fill(PersonPalette.color(index))
                            .frame(width: 36, height: 36)
                            .overlay {
                                if index == viewModel.colorIndex {
                                    Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(.white)
                                }
                            }
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel(L("Renk \(index + 1)", "Colour \(index + 1)"))
                }
            }
            .frame(maxWidth: .infinity)
        }
        .onAppear { if viewModel.name.isEmpty { nameFocused = true } }
    }

    private var modeStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            StepTitle(L("Ne için çalışacaksın?", "What are you training for?"))
            ChoiceCard(title: ProgramMode.standard.title, subtitle: L("Güç ve kondisyon", "Strength and fitness"),
                       icon: "figure.strengthtraining.traditional", isSelected: viewModel.mode == .standard) {
                viewModel.select(.standard)
            }
            ChoiceCard(title: ProgramMode.prenatal.title, subtitle: L("Trimestere göre güvenli hareketler", "Safe moves for each trimester"),
                       icon: "heart.fill", isSelected: viewModel.mode == .prenatal) {
                viewModel.select(.prenatal)
            }
        }
    }

    private var pregnancyStep: some View {
        VStack(spacing: 28) {
            StepTitle(L("Kaçıncı haftadasın?", "How many weeks along?"))
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 24) {
                RoundIconButton(icon: "minus", label: L("Hafta azalt", "Fewer weeks")) {
                    viewModel.pregnancyWeek = max(viewModel.pregnancyWeek - 1, PregnancyCalendar.weekRange.lowerBound)
                }
                Text("\(viewModel.pregnancyWeek)")
                    .font(.system(size: 84, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .frame(minWidth: 130)
                RoundIconButton(icon: "plus", label: L("Hafta artır", "More weeks")) {
                    viewModel.pregnancyWeek = min(viewModel.pregnancyWeek + 1, PregnancyCalendar.weekRange.upperBound)
                }
            }
            .animation(.snappy, value: viewModel.pregnancyWeek)

            TrimesterBar(current: viewModel.trimester)
        }
    }

    private var locationStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            StepTitle(L("Nerede çalışacaksın?", "Where will you train?"))
            ForEach(TrainingLocation.allCases) { location in
                ChoiceCard(title: location.title, subtitle: nil, icon: location.icon,
                           isSelected: viewModel.location == location) {
                    viewModel.location = location
                }
            }
        }
    }

    private var equipmentStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            StepTitle(L("Evde neler var?", "What do you have at home?"))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                ForEach(viewModel.selectableEquipment) { item in
                    SelectableTile(title: item.title, icon: item.icon, isSelected: viewModel.equipment.contains(item)) {
                        viewModel.toggle(item)
                    }
                }
            }
            Label(L("Hiçbiri yoksa da olur", "None is fine too"), systemImage: "checkmark.circle")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var experienceStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            StepTitle(L("Daha önce spor yaptın mı?", "Have you trained before?"))
            ForEach(viewModel.levelOptions) { level in
                ChoiceCard(title: level.experienceTitle(prenatal: viewModel.isPrenatal), subtitle: nil,
                           icon: level.experienceIcon, isSelected: viewModel.level == level) {
                    viewModel.level = level
                }
            }
        }
    }

    private var daysStep: some View {
        VStack(alignment: .leading, spacing: 28) {
            StepTitle(L("Haftada kaç gün?", "How many days a week?"))
            ChipPicker<Int>(
                options: viewModel.dayOptions.map { ChipPicker<Int>.Option(value: $0, title: "\($0)") },
                selection: $viewModel.daysPerWeek
            )
            .accessibilityLabel(L("Gün sayısı", "Number of days"))
            WeekPlanDots(days: viewModel.daysPerWeek)
        }
    }

    private struct SafetyRule: Hashable {
        let icon: String
        let text: String
    }

    private var safetyRules: [SafetyRule] {
        [
            SafetyRule(icon: "bubble.left.and.bubble.right.fill", text: L("Konuşabileceğin tempo", "A pace you can talk at")),
            SafetyRule(icon: "wind", text: L("Nefesini tutma", "Don't hold your breath")),
            SafetyRule(icon: "drop.fill", text: L("Bol su, serin ortam", "Water and a cool room")),
            SafetyRule(icon: "exclamationmark.octagon.fill", text: L("Ağrı, kanama, baş dönmesi: dur", "Pain, bleeding, dizziness: stop"))
        ]
    }

    private var safetyStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            StepTitle(L("Başlamadan önce", "Before you start"))

            VStack(alignment: .leading, spacing: 16) {
                ForEach(safetyRules, id: \.self) { rule in
                    HStack(spacing: 14) {
                        Image(systemName: rule.icon)
                            .font(.title3)
                            .foregroundStyle(Theme.accentSecondary)
                            .frame(width: 32)
                        Text(rule.text).font(.body.weight(.medium))
                    }
                }
            }
            .card()

            Toggle(isOn: $viewModel.doctorApproved) {
                Label(L("Doktorum onay verdi", "My doctor approved"), systemImage: "stethoscope")
                    .font(.body.weight(.semibold))
            }
            .tint(Theme.success)
            .card()

            NavigationLink {
                PrenatalSafetyView()
            } label: {
                Label(L("Güvenlik rehberi", "Safety guide"), systemImage: "heart.text.square.fill")
            }
            .buttonStyle(SecondaryButtonStyle(tint: Theme.accentSecondary, minHeight: 46))
        }
    }

    private var summaryStep: some View {
        let blueprint = viewModel.blueprint

        return VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 14) {
                PersonAvatar(initial: viewModel.name.first.map { String($0).uppercased() } ?? "",
                             colorIndex: viewModel.colorIndex, size: 56)
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.name).font(.title2.bold())
                    Text(blueprint.name).font(.subheadline).foregroundStyle(.secondary)
                }
            }

            ForEach(Array(blueprint.days.enumerated()), id: \.offset) { index, day in
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(day.title).font(.headline)
                        Spacer()
                        Text(L("\(day.exercises.count) hareket", "\(day.exercises.count) moves"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(day.exercises, id: \.exercise.id) { item in
                                ExerciseThumbnail(exercise: item.exercise, width: 92)
                            }
                        }
                    }
                }
                .card()
                .accessibilityLabel("\(L("Gün", "Day")) \(index + 1) · \(day.title)")
            }
        }
    }
}

// MARK: - Bileşenler

private struct StepTitle: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.largeTitle.bold())
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Tam genişlikte büyük seçim kutusu.
private struct ChoiceCard: View {
    let title: String
    let subtitle: String?
    let icon: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)

        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.7)) { action() }
        } label: {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 28, weight: .semibold))
                    .frame(width: 56, height: 56)
                    .background(isSelected ? Color.white.opacity(0.2) : Theme.inset, in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.title3.weight(.semibold))
                    if let subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .opacity(0.8)
                    }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .opacity(isSelected ? 1 : 0.3)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .background {
                if isSelected {
                    shape.fill(Theme.accentGradient)
                } else {
                    shape.fill(Theme.card)
                }
            }
            .overlay { shape.strokeBorder(Color.primary.opacity(isSelected ? 0 : 0.08), lineWidth: 1) }
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Izgara içinde çoklu seçim kutusu (ekipman).
struct SelectableTile: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.7)) { action() }
        } label: {
            VStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.title)
                    .symbolEffect(.bounce, value: isSelected)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 104)
            .padding(8)
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .background {
                if isSelected {
                    shape.fill(Theme.accentGradient)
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

private struct RoundIconButton: View {
    let icon: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title2.bold())
                .frame(width: 64, height: 64)
                .foregroundStyle(Theme.accent)
                .background(Theme.accent.opacity(0.14), in: Circle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }
}

/// Üç parçalı trimester göstergesi.
struct TrimesterBar: View {
    let current: Trimester

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Trimester.allCases) { trimester in
                let isCurrent = trimester == current
                VStack(spacing: 8) {
                    Capsule()
                        .fill(trimester.rawValue <= current.rawValue ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Theme.inset))
                        .frame(height: 10)
                    Text(trimester.title)
                        .font(.caption.weight(isCurrent ? .bold : .regular))
                        .foregroundStyle(isCurrent ? Color.primary : Color.secondary)
                }
            }
        }
        .animation(.snappy, value: current)
    }
}

/// Seçilen gün sayısını haftaya yayılmış olarak gösterir (ör. 3 gün: Pzt, Çar, Cum).
private struct WeekPlanDots: View {
    let days: Int

    private var activeIndices: Set<Int> {
        switch days {
        case 2: [0, 3]
        case 3: [0, 2, 4]
        case 4: [0, 1, 3, 4]
        case 5: [0, 1, 2, 4, 5]
        default: [0, 1, 2, 3, 4, 5]
        }
    }

    var body: some View {
        let calendar = Calendar(identifier: .gregorian)
        let monday = calendar.date(from: DateComponents(year: 2024, month: 1, day: 1))!   // bir pazartesi

        HStack {
            ForEach(0..<7, id: \.self) { index in
                let isActive = activeIndices.contains(index)
                let date = calendar.date(byAdding: .day, value: index, to: monday)!
                VStack(spacing: 8) {
                    Circle()
                        .fill(isActive ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Theme.inset))
                        .frame(width: 34, height: 34)
                        .overlay {
                            Image(systemName: isActive ? "dumbbell.fill" : "moon.zzz.fill")
                                .font(.caption2)
                                .foregroundStyle(isActive ? Color.white : Color.secondary)
                        }
                    Text(date.formatted(.dateTime.weekday(.narrow).locale(L10n.locale)))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .animation(.snappy, value: days)
        .accessibilityHidden(true)
    }
}

extension ExperienceLevel {
    func experienceTitle(prenatal: Bool) -> String {
        switch self {
        case .beginner: L("Yeni başlıyorum", "I'm just starting")
        case .intermediate: prenatal ? L("Önceden düzenli yapıyordum", "I trained regularly before") : L("Biraz deneyimim var", "I have some experience")
        case .advanced: L("Düzenli yapıyorum", "I train regularly")
        }
    }

    var experienceIcon: String {
        switch self {
        case .beginner: "leaf.fill"
        case .intermediate: "figure.walk"
        case .advanced: "flame.fill"
        }
    }
}

/// Kişi avatarı: renkli daire içinde baş harf.
struct PersonAvatar: View {
    let initial: String
    let colorIndex: Int
    var size: CGFloat = 44
    var isSelected = false

    var body: some View {
        Circle()
            .fill(PersonPalette.color(colorIndex).gradient)
            .frame(width: size, height: size)
            .overlay {
                if initial.isEmpty {
                    Image(systemName: "person.fill")
                        .font(.system(size: size * 0.42))
                        .foregroundStyle(.white)
                } else {
                    Text(initial)
                        .font(.system(size: size * 0.44, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
            .overlay {
                if isSelected {
                    Circle().strokeBorder(PersonPalette.color(colorIndex), lineWidth: 2.5).padding(-5)
                }
            }
            .padding(isSelected ? 5 : 0)
    }
}
