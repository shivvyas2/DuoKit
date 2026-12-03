import DuoKit
import SwiftUI

/// Two panes whose arrangement is chosen per posture, and a header that is a
/// different view on the outer and inner displays.
struct PanesView: View {
    @State private var preset = Preset(rawValue: UserDefaults.standard.string(forKey: "duoPanes") ?? "") ?? .automatic
    @State private var primaryLast = UserDefaults.standard.bool(forKey: "duoPrimaryLast")
    @Environment(\.duoLayout) private var duo

    enum Preset: String, CaseIterable, Identifiable {
        case automatic, sidebar, controls

        var id: String { rawValue }

        var style: DuoPaneStyle {
            switch self {
            case .automatic: .automatic
            case .sidebar: .sidebar
            case .controls: .contentAndControls
            }
        }
    }

    private var style: DuoPaneStyle {
        var style = preset.style
        style.primaryPlacement = primaryLast ? .last : .first
        return style
    }

    var body: some View {
        VStack(spacing: 0) {
            DuoScreen {
                Text("Outer display").font(.headline)
            } inner: {
                Text("Inner display · \(duo.posture.pick(outer: "folded", inner: "open", book: "book", tent: "tent"))")
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)

            DuoPanes(style) {
                PaneCard(title: "Primary", tint: Palette.lime)
            } secondary: {
                PaneCard(title: "Secondary", tint: Palette.violet)
            }

            VStack(spacing: 10) {
                Picker("Style", selection: $preset) {
                    ForEach(Preset.allCases) { Text($0.rawValue.capitalized).tag($0) }
                }
                .pickerStyle(.segmented)
                Toggle("Primary last", isOn: $primaryLast)
            }
            .padding()
        }
    }
}

/// Shows what `duoPane` tells each pane.
private struct PaneCard: View {
    let title: String
    let tint: Color
    @Environment(\.duoPane) private var pane

    var body: some View {
        VStack(spacing: 6) {
            Text(title).font(.title2.bold())
            if let pane {
                Text(pane.isAlone ? "alone" : "with the other pane")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(tint.opacity(0.18), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(tint.opacity(0.6)))
        .padding(8)
    }
}

#Preview("Every posture") {
    DuoPreviewGallery {
        PanesView()
    }
}

@available(iOS 18.0, *)
#Preview("Book", traits: .duo(.book, overlay: true)) {
    PanesView()
}

@available(iOS 18.0, *)
#Preview("Closed", traits: .duo(.closed)) {
    PanesView()
}
