import SwiftUI
import SwiftData
import UIKit

struct ActiveWorkoutView: View {
    @Environment(AppRouter.self) private var router
    @State private var viewModel: ActiveWorkoutViewModel
    @State private var showFinishDialog = false
    @State private var showExitDialog = false
    @State private var detailExercise: Exercise?

    init(session: WorkoutSession, context: ModelContext) {
        _viewModel = State(initialValue: ActiveWorkoutViewModel(session: session, context: context))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    WorkoutProgressBar(progress: viewModel.progress)
                    exerciseHeader
                    setList
                }
                .padding()
            }
            .background(Theme.background)
            .safeAreaInset(edge: .bottom) { controlPanel }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showExitDialog = true
                    } label: {
                        Label(L("Çık", "Exit"), systemImage: "xmark")
                            .labelStyle(.titleAndIcon)
                    }
                    .fontWeight(.semibold)
                }
                ToolbarItem(placement: .principal) {
                    Text(viewModel.session.startedAt, style: .timer)
                        .font(.headline)
                        .monospacedDigit()
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Bitir", "Finish")) { showFinishDialog = true }
                        .fontWeight(.bold)
                }
            }
            .confirmationDialog(L("Antrenmandan çık", "Leave workout"), isPresented: $showExitDialog, titleVisibility: .visible) {
                // Küçült: oturum açık kalır, ana sayfadaki "Devam Et" ile dönülür.
                Button(L("Sonra devam et", "Continue later")) { router.activeSession = nil }
                if viewModel.session.completedSetCount > 0 {
                    Button(L("Kaydet ve bitir", "Save and finish")) { finish() }
                }
                Button(L("Sil ve çık", "Delete and exit"), role: .destructive) { router.discard(viewModel.session) }
                Button(L("Antrenmana dön", "Back to workout"), role: .cancel) {}
            } message: {
                Text(L("Antrenman kaydedilmeden çıkarsan ana sayfadan devam edebilirsin.",
                       "If you leave without saving, you can resume it from the home screen."))
            }
            .confirmationDialog(L("Antrenmanı bitir?", "Finish workout?"), isPresented: $showFinishDialog, titleVisibility: .visible) {
                Button(L("Kaydet ve Bitir", "Save and Finish")) { finish() }
                Button(L("Kaydetmeden Sil", "Discard Without Saving"), role: .destructive) { router.discard(viewModel.session) }
                Button(L("Devam Et", "Keep Going"), role: .cancel) {}
            } message: {
                Text(L("\(viewModel.session.completedSetCount)/\(viewModel.session.totalSetCount) set tamamlandı.",
                       "\(viewModel.session.completedSetCount)/\(viewModel.session.totalSetCount) sets completed."))
            }
            .sheet(item: $detailExercise) { exercise in
                NavigationStack {
                    ExerciseDetailView(exercise: exercise)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button(L("Kapat", "Close")) { detailExercise = nil }
                            }
                        }
                }
                .environment(\.locale, L10n.locale)
            }
        }
        .sensoryFeedback(.success, trigger: viewModel.completedTick)
        .sensoryFeedback(.warning, trigger: viewModel.restFinishedTick)
        .task(id: viewModel.restEndDate) {
            // Dinlenme bitişini bekle; süre uzatılırsa/iptal edilirse task yeniden başlar.
            guard let end = viewModel.restEndDate else { return }
            let remaining = end.timeIntervalSinceNow
            if remaining > 0 {
                try? await Task.sleep(for: .seconds(remaining))
            }
            guard !Task.isCancelled, viewModel.restEndDate == end else { return }
            viewModel.restDidFinish()
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }   // antrenmanda ekran kapanmasın
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func finish() {
        if viewModel.finish() {
            router.activeSession = nil
        } else {
            router.discard(viewModel.session)
        }
    }

    // MARK: Hareket başlığı

    @ViewBuilder
    private var exerciseHeader: some View {
        if let exercise = viewModel.currentExercise {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    navButton("chevron.left", enabled: viewModel.canGoPrevious) {
                        viewModel.goToExercise(viewModel.exerciseIndex - 1)
                    }
                    VStack(spacing: 4) {
                        Eyebrow(text: "\(L("HAREKET", "EXERCISE")) \(viewModel.exerciseIndex + 1)/\(viewModel.exercises.count)")
                        Text(exercise.displayName)
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.7)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity)
                    navButton("chevron.right", enabled: viewModel.canGoNext) {
                        viewModel.goToExercise(viewModel.exerciseIndex + 1)
                    }
                }

                HStack {
                    Label("\(exercise.repsMin)–\(exercise.repsMax) \(L("tekrar", "reps"))", systemImage: "target")
                    Spacer()
                    Label("\(exercise.restSeconds) \(L("sn dinlenme", "s rest"))", systemImage: "timer")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                if let previous = exercise.previousSummary {
                    Label("\(L("Geçen sefer", "Last time")): \(previous)", systemImage: "clock.arrow.circlepath")
                        .font(.subheadline)
                }
                if exercise.suggestIncrease {
                    Label(L("Tüm setlerde üst sınıra ulaştın: ağırlığı artır ya da hareketi zorlaştır.",
                            "You hit the top of the range on every set: add weight or make the exercise harder."),
                          systemImage: "arrow.up.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.success)
                }

                if exercise.exercise?.isPrenatal == true {
                    Label(L("Konuşabileceğin tempo", "A pace you can talk at"), systemImage: "heart.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accentSecondary)
                }

                if let catalogExercise = exercise.exercise {
                    Button {
                        detailExercise = catalogExercise
                    } label: {
                        HStack(spacing: 12) {
                            ExerciseThumbnail(exercise: catalogExercise, width: 96, showsPlay: true)
                            Text(L("Nasıl yapılır?", "How to do it"))
                                .font(.headline)
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(.subheadline.bold())
                                .foregroundStyle(.secondary)
                        }
                        .padding(8)
                        .background(Theme.inset, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .card()
        }
    }

    private func navButton(_ icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title3.bold())
                .foregroundStyle(Theme.accent)
                .frame(width: 48, height: 48)
                .background(Theme.accent.opacity(0.14), in: Circle())
        }
        .buttonStyle(PressableStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.3)
    }

    // MARK: Set listesi

    private var setList: some View {
        VStack(spacing: 8) {
            ForEach(Array(viewModel.currentSets.enumerated()), id: \.element.persistentModelID) { index, set in
                Button {
                    viewModel.selectSet(index)
                } label: {
                    SetRow(index: index, set: set, isSelected: index == viewModel.selectedSetIndex)
                }
                .buttonStyle(PressableStyle())
            }

            Button {
                viewModel.addSet()
            } label: {
                Label(L("Set ekle", "Add set"), systemImage: "plus")
            }
            .buttonStyle(SecondaryButtonStyle(minHeight: 48))
        }
    }

    // MARK: Alt kontrol paneli

    private var controlPanel: some View {
        VStack(spacing: 10) {
            if let start = viewModel.restStartDate, let end = viewModel.restEndDate, start <= end {
                RestTimerBar(
                    range: start...end,
                    onExtend: { viewModel.extendRest(by: 15) },
                    onSkip: { viewModel.skipRest() }
                )
            }

            if let set = viewModel.selectedSet {
                // Vücut ağırlığı hareketlerinde KG satırı gösterilmez.
                if viewModel.currentExercise?.exercise?.isExternallyLoaded ?? true {
                BigStepper(
                    title: "KG",
                    value: set.weight.kgText,
                    onMinus: { viewModel.adjustWeight(by: -viewModel.weightStep) },
                    onPlus: { viewModel.adjustWeight(by: viewModel.weightStep) }
                )
                }
                BigStepper(
                    title: L("TEKRAR", "REPS"),
                    value: "\(set.reps)",
                    onMinus: { viewModel.adjustReps(by: -1) },
                    onPlus: { viewModel.adjustReps(by: 1) }
                )

                if viewModel.isEverythingDone && set.isCompleted {
                    Button {
                        finish()
                    } label: {
                        Label(L("ANTRENMANI BİTİR", "FINISH WORKOUT"), systemImage: "flag.checkered")
                    }
                    .buttonStyle(PrimaryButtonStyle(kind: .success))
                } else {
                    Button {
                        viewModel.toggleSelectedSet()
                    } label: {
                        if set.isCompleted {
                            Label(L("SETİ GERİ AL", "UNDO SET"), systemImage: "arrow.uturn.backward")
                        } else {
                            Label(L("SET \(viewModel.selectedSetIndex + 1) TAMAM", "SET \(viewModel.selectedSetIndex + 1) DONE"),
                                  systemImage: "checkmark")
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle(kind: set.isCompleted ? .neutral : .accent))
                }
            }
        }
        .padding(.horizontal)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Bileşenler

private struct WorkoutProgressBar: View {
    let progress: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.inset)
                Capsule()
                    .fill(Theme.successGradient)
                    .frame(width: max(8, proxy.size.width * min(max(progress, 0), 1)))
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: progress)
            }
        }
        .frame(height: 8)
        .accessibilityElement()
        .accessibilityLabel(L("Antrenman ilerlemesi", "Workout progress"))
        .accessibilityValue("\(Int(progress * 100))%")
    }
}

private struct SetRow: View {
    let index: Int
    let set: LoggedSet
    let isSelected: Bool

    var body: some View {
        HStack {
            Text("Set \(index + 1)")
                .font(.headline)
            Spacer()
            Text(SetFormat.text(weight: set.weight, reps: set.reps))
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(set.isCompleted ? .primary : .secondary)
            Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(set.isCompleted ? Theme.success : .secondary)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 56)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(isSelected ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.clear), lineWidth: 2)
        }
        .contentShape(Rectangle())
    }
}

/// Basılı tutunca tekrar eden, 64pt'lik dev +/- butonlu giriş satırı.
private struct BigStepper: View {
    let title: String
    let value: String
    let onMinus: () -> Void
    let onPlus: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            stepButton("minus", action: onMinus)
            VStack(spacing: 0) {
                Text(value)
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            stepButton("plus", action: onPlus)
        }
        .accessibilityElement(children: .contain)
    }

    private func stepButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title.bold())
                .foregroundStyle(Theme.accent)
                .frame(width: 84, height: 64)
                .background(Theme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Theme.accent.opacity(0.35), lineWidth: 1)
                }
        }
        .buttonStyle(PressableStyle())
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(icon == "plus" ? L("\(title) artır", "Increase \(title)") : L("\(title) azalt", "Decrease \(title)"))
    }
}

private struct RestTimerBar: View {
    let range: ClosedRange<Date>
    let onExtend: () -> Void
    let onSkip: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Label(L("Dinlenme", "Rest"), systemImage: "timer")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.calm)
                Text(timerInterval: range, countsDown: true)
                    .font(.title2.weight(.heavy))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(L("+15 sn", "+15 s"), action: onExtend)
                    .buttonStyle(PillButtonStyle())
                Button(L("Geç", "Skip"), action: onSkip)
                    .buttonStyle(PillButtonStyle(filled: true))
            }
            ProgressView(timerInterval: range, countsDown: true) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .tint(Theme.calm)
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
