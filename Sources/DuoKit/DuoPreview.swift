#if os(iOS)
import DuoKitCore
import SwiftUI

/// Puts a preview in an iPhone Duo posture. Use the `.duo(_:)` trait:
///
///     #Preview("Book", traits: .duo(.book)) {
///         ReaderScreen()
///     }
///
/// The preview does not need `.duoReady()` of its own. Open, book and tent
/// are easier to judge on an iPad canvas or with `DuoPreviewGallery`, which
/// gives each posture a frame of the right size.
@available(iOS 18.0, *)
public struct DuoPreviewPosture: PreviewModifier {
    private let simulation: DuoSimulation
    private let showsOverlay: Bool

    public init(_ simulation: DuoSimulation, overlay: Bool = false) {
        self.simulation = simulation
        self.showsOverlay = overlay
    }

    public func body(content: Content, context: Void) -> some View {
        content
            .duoDebugOverlay(showsOverlay)
            .duoReady()
            .duoSimulate(simulation)
    }
}

@available(iOS 18.0, *)
public extension PreviewTrait where T == Preview.ViewTraits {
    /// Previews the view in an iPhone Duo posture: `.closed`, `.open`,
    /// `.book` or `.tent`. `overlay` draws the crease and the safe area.
    @MainActor
    static func duo(_ simulation: DuoSimulation, overlay: Bool = false) -> PreviewTrait<Preview.ViewTraits> {
        .modifier(DuoPreviewPosture(simulation, overlay: overlay))
    }
}

/// The sizes `DuoPreviewGallery` draws, in points. They match the iPhone Duo
/// simulator in portrait. The gallery turns the inner display on its side
/// for tent, where the crease runs across.
public enum DuoPreviewDevice {
    /// The outer display.
    public static let outer = CGSize(width: 466, height: 678)
    /// The inner display.
    public static let inner = CGSize(width: 669, height: 951)
}

/// Every posture of one view, side by side, in a single preview.
///
///     #Preview("Every posture") {
///         DuoPreviewGallery {
///             ReaderScreen()
///         }
///     }
///
/// Each frame is the size of the display it stands for and gets its own
/// `.duoReady()`, so the content needs none. System containers inside a
/// frame still follow the canvas's real size class; DuoKit components follow
/// the frame.
public struct DuoPreviewGallery<Content: View>: View {
    private let postures: [DuoSimulation]
    private let scale: CGFloat
    private let showsOverlay: Bool
    private let content: () -> Content

    /// - Parameters:
    ///   - postures: Which postures to show, in order.
    ///   - scale: How large to draw each frame. 1 is actual size.
    ///   - overlay: Draws the crease and the safe area in each frame.
    public init(
        postures: [DuoSimulation] = [.closed, .open, .book, .tent],
        scale: CGFloat = 0.5,
        overlay: Bool = true,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.postures = postures
        self.scale = scale
        self.showsOverlay = overlay
        self.content = content
    }

    public var body: some View {
        ScrollView([.horizontal, .vertical]) {
            HStack(alignment: .top, spacing: 24) {
                ForEach(Array(postures.enumerated()), id: \.offset) { _, simulation in
                    frame(for: simulation)
                }
            }
            .padding(24)
        }
    }

    private func frame(for simulation: DuoSimulation) -> some View {
        let size = size(for: simulation)
        return VStack(alignment: .leading, spacing: 8) {
            content()
                .duoDebugOverlay(showsOverlay)
                .duoReady()
                .duoSimulate(simulation)
                .environment(\.horizontalSizeClass, simulation.posture.isOpen ? .regular : .compact)
                .frame(width: size.width, height: size.height)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 36))
                .overlay(RoundedRectangle(cornerRadius: 36).strokeBorder(.secondary.opacity(0.5), lineWidth: 2))
                .scaleEffect(scale, anchor: .topLeading)
                .frame(width: size.width * scale, height: size.height * scale, alignment: .topLeading)
            Text(simulation.name)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
    }

    private func size(for simulation: DuoSimulation) -> CGSize {
        guard simulation.posture.isOpen else { return DuoPreviewDevice.outer }
        let inner = DuoPreviewDevice.inner
        // The hinge runs along the long side, so a tent is the inner display on its side.
        return simulation.posture == .tent ? CGSize(width: inner.height, height: inner.width) : inner
    }
}

extension DuoSimulation {
    /// What a person would call this posture.
    var name: String {
        switch posture {
        case .compact: "Closed"
        case .expanded: "Open"
        case .book: "Book"
        case .tent: "Tent"
        }
    }
}
#endif
