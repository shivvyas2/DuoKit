#if os(iOS)
import DuoKitCore
import SwiftUI

/// What a pane can know about its place in a `DuoPanes`.
public struct DuoPaneContext: Sendable, Equatable {
    public enum Role: Sendable { case primary, secondary }

    /// Which pane this is.
    public var role: Role
    /// True when the other pane is not on screen, so this pane may need a way
    /// back or forward that is not needed when both show.
    public var isAlone: Bool
    /// The arrangement in use right now.
    public var arrangement: DuoPaneArrangement
}

extension EnvironmentValues {
    /// Set inside each pane of a `DuoPanes`. Nil everywhere else.
    @Entry public var duoPane: DuoPaneContext? = nil
}

/// Two panes whose arrangement you choose for each posture: what the outer
/// display shows, how the inner display is divided, and which pane takes the
/// left or right page, or the top or bottom half, when partially folded.
///
///     DuoPanes(.sidebar) {
///         ChapterList()
///     } secondary: {
///         Reader()
///     }
///
/// Start from `.automatic`, `.sidebar` or `.contentAndControls` and change
/// any posture:
///
///     var style = DuoPaneStyle.automatic
///     style.compact = .secondaryOnly          // outer display: the reader alone
///     style.book = .aroundFold                // a page each
///     style.primaryPlacement = .last          // primary on the right page
///
/// Both panes keep their place in the view tree while they are on screen, so
/// folding does not reset their state. A pane that an arrangement hides is
/// removed, so keep what must survive in a model above the panes.
public struct DuoPanes<Primary: View, Secondary: View>: View {
    private let style: DuoPaneStyle
    private let primary: Primary
    private let secondary: Secondary

    @Environment(\.duoLayout) private var layout
    @Environment(\.duoSimulatedFold) private var simulatedFold
    @Environment(\.layoutDirection) private var direction

    public init(
        _ style: DuoPaneStyle = .automatic,
        @ViewBuilder primary: () -> Primary,
        @ViewBuilder secondary: () -> Secondary
    ) {
        self.style = style
        self.primary = primary()
        self.secondary = secondary()
    }

    public var body: some View {
        GeometryReader { proxy in
            let arrangement = style.arrangement(for: layout.posture)
            let split = DuoPaneMetrics.split(
                in: proxy.size,
                arrangement: arrangement,
                fold: fold(in: proxy),
                primaryPlacement: style.primaryPlacement,
                spacing: style.spacing
            )
            let primaryFirst = style.primaryPlacement == .first
            let horizontal = split?.axis == .horizontal
            let stack = horizontal ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))

            stack {
                if primaryFirst {
                    if arrangement != .secondaryOnly {
                        pane(primary, .primary, arrangement, length: split?.first, horizontal: horizontal)
                    }
                    if let split { gap(split.gap, horizontal: horizontal) }
                    if arrangement != .primaryOnly {
                        pane(secondary, .secondary, arrangement, length: split?.second, horizontal: horizontal)
                    }
                } else {
                    if arrangement != .primaryOnly {
                        pane(secondary, .secondary, arrangement, length: split?.first, horizontal: horizontal)
                    }
                    if let split { gap(split.gap, horizontal: horizontal) }
                    if arrangement != .secondaryOnly {
                        pane(primary, .primary, arrangement, length: split?.second, horizontal: horizontal)
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
    }

    private func pane<Content: View>(
        _ content: Content,
        _ role: DuoPaneContext.Role,
        _ arrangement: DuoPaneArrangement,
        length: CGFloat?,
        horizontal: Bool
    ) -> some View {
        let alone = arrangement == .primaryOnly || arrangement == .secondaryOnly
        return content
            .environment(\.duoPane, DuoPaneContext(role: role, isAlone: alone, arrangement: arrangement))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .frame(width: horizontal ? length : nil, height: horizontal ? nil : length)
            .clipped()
    }

    private func gap(_ length: CGFloat, horizontal: Bool) -> some View {
        Color.clear.frame(width: horizontal ? length : nil, height: horizontal ? nil : length)
    }

    /// The crease in this container's leading-based coordinates.
    private func fold(in proxy: GeometryProxy) -> CGRect? {
        guard let fold = DuoProbe.fold(in: proxy, simulated: simulatedFold) else { return nil }
        guard direction == .rightToLeft else { return fold }
        return CGRect(x: proxy.size.width - fold.maxX, y: fold.minY, width: fold.width, height: fold.height)
    }
}
#endif
