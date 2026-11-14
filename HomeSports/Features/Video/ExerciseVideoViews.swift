import SwiftUI
import WebKit

struct YouTubeVideo: Hashable {
    let id: String
    let title: String
    let channel: String
    let seconds: Int

    var thumbnailURL: URL? { URL(string: "https://i.ytimg.com/vi/\(id)/mqdefault.jpg") }
    var watchURL: URL? { URL(string: "https://www.youtube.com/watch?v=\(id)") }
}

extension Exercise {
    var video: YouTubeVideo? { ExerciseVideos.byExerciseID[id] }
}

// MARK: - Oynatıcı

/// YouTube'un gömülü oynatıcısı. Uygulama içinde, tam ekrana geçmeden oynar.
/// YouTube gömülü videolarda geçerli bir sayfa kaynağı (referer) ister; bu yüzden HTML bir https taban adresiyle yüklenir.
struct YouTubePlayerView: UIViewRepresentable {
    let video: YouTubeVideo

    private static let origin = "https://\(Bundle.main.bundleIdentifier ?? "com.example.app")"

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let view = WKWebView(frame: .zero, configuration: config)
        view.isOpaque = false
        view.backgroundColor = .black
        view.scrollView.isScrollEnabled = false
        load(into: view)
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        if view.accessibilityIdentifier != video.id { load(into: view) }
    }

    private func load(into view: WKWebView) {
        view.accessibilityIdentifier = video.id
        let params = "playsinline=1&rel=0&modestbranding=1&loop=1&playlist=\(video.id)&origin=\(Self.origin)"
        let html = """
        <!doctype html><html><head>
        <meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">
        <style>html,body{margin:0;height:100%;background:#000}iframe{position:absolute;inset:0;width:100%;height:100%;border:0}</style>
        </head><body>
        <iframe src="https://www.youtube-nocookie.com/embed/\(video.id)?\(params)"
          allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen
          referrerpolicy="strict-origin-when-cross-origin"></iframe>
        </body></html>
        """
        view.loadHTMLString(html, baseURL: URL(string: Self.origin))
    }
}

/// Hareket detayındaki video kartı: oynatıcı + kaynak satırı.
struct ExerciseVideoCard: View {
    let video: YouTubeVideo

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            YouTubePlayerView(video: video)
                .aspectRatio(16 / 9, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            HStack(spacing: 8) {
                Image(systemName: "play.rectangle.fill").foregroundStyle(.red)
                Text(video.channel)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 8)
                if let url = video.watchURL {
                    Link(destination: url) {
                        Image(systemName: "arrow.up.right.square")
                    }
                    .accessibilityLabel(L("YouTube'da aç", "Open in YouTube"))
                }
            }
        }
    }
}

// MARK: - Küçük resim

/// Listelerde hareketin video küçük resmi. Video yoksa kas grubunun simgesi gösterilir.
struct ExerciseThumbnail: View {
    let exercise: Exercise
    var width: CGFloat = 72
    var showsPlay = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: width * 0.16, style: .continuous)

        ZStack {
            shape.fill(Theme.inset)
            if let url = exercise.video?.thumbnailURL {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        Image(systemName: exercise.primaryMuscle.symbol).foregroundStyle(.secondary)
                    }
                }
            } else {
                Image(systemName: exercise.primaryMuscle.symbol).foregroundStyle(.secondary)
            }
            if showsPlay {
                Image(systemName: "play.fill")
                    .font(.system(size: width * 0.18, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(width * 0.1)
                    .background(.black.opacity(0.45), in: Circle())
            }
        }
        .frame(width: width, height: width * 9 / 16)
        .clipShape(shape)
        .accessibilityHidden(true)
    }
}

extension MuscleGroup {
    /// Video küçük resmi yüklenemezse kullanılan simge.
    var symbol: String {
        switch self {
        case .chest, .triceps: "figure.strengthtraining.traditional"
        case .back, .biceps: "figure.rower"
        case .shoulders: "figure.arms.open"
        case .quads, .hamstrings, .calves: "figure.step.training"
        case .glutes: "figure.cross.training"
        case .core: "figure.core.training"
        }
    }
}
