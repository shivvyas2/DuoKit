import CoreGraphics

/// How two panes share a container.
public enum DuoPaneArrangement: Sendable, Hashable {
    /// Only the primary pane is shown.
    case primaryOnly
    /// Only the secondary pane is shown.
    case secondaryOnly
    /// One pane above the other. The primary pane takes `primaryFraction` of the height.
    case stacked(primaryFraction: CGFloat = 0.5)
    /// The panes next to each other. The primary pane takes `primaryFraction` of the width.
    case sideBySide(primaryFraction: CGFloat = 0.5)
    /// One pane on each side of the crease, whichever way it runs: left and
    /// right pages held like a book, top and bottom propped like a tent.
    /// Without a crease the panes split evenly along the longer side.
    case aroundFold
}

/// Which pane comes first: on the leading side, or on top.
public enum DuoPanePlacement: Sendable, Hashable {
    /// The primary pane is on the leading side, or on top.
    case first
    /// The primary pane is on the trailing side, or at the bottom.
    case last
}

/// The arrangement to use in each posture. Every posture can be set on its own.
///
///     var style = DuoPaneStyle.automatic
///     style.compact = .primaryOnly
///     style.expanded = .sideBySide(primaryFraction: 0.35)
public struct DuoPaneStyle: Sendable, Hashable {
    /// The outer display, or any compact-width window.
    public var compact: DuoPaneArrangement
    /// The inner display, flat.
    public var expanded: DuoPaneArrangement
    /// The inner display, held like a book.
    public var book: DuoPaneArrangement
    /// The inner display, propped like a tent.
    public var tent: DuoPaneArrangement
    /// Where the primary pane goes.
    public var primaryPlacement: DuoPanePlacement
    /// The gap between the panes. Around a crease the gap is never narrower than the crease.
    public var spacing: CGFloat

    public init(
        compact: DuoPaneArrangement = .stacked(),
        expanded: DuoPaneArrangement = .sideBySide(),
        book: DuoPaneArrangement = .aroundFold,
        tent: DuoPaneArrangement = .aroundFold,
        primaryPlacement: DuoPanePlacement = .first,
        spacing: CGFloat = 0
    ) {
        self.compact = compact
        self.expanded = expanded
        self.book = book
        self.tent = tent
        self.primaryPlacement = primaryPlacement
        self.spacing = spacing
    }

    /// Stacked on the outer display, side by side when open, one pane per
    /// side of the crease when partially folded.
    public static let automatic = DuoPaneStyle()

    /// A narrow navigation pane beside its content. On the outer display only
    /// the primary pane shows, so set `compact` to `.secondaryOnly` when the
    /// person has picked something.
    public static let sidebar = DuoPaneStyle(compact: .primaryOnly, expanded: .sideBySide(primaryFraction: 0.36))

    /// Content with controls: content on top or on the leading side, and each
    /// on its own side of the crease when partially folded.
    public static let contentAndControls = DuoPaneStyle(
        compact: .stacked(primaryFraction: 0.6),
        expanded: .sideBySide(primaryFraction: 0.6)
    )

    public func arrangement(for posture: DuoPosture) -> DuoPaneArrangement {
        switch posture {
        case .compact: compact
        case .expanded: expanded
        case .book: book
        case .tent: tent
        }
    }
}

/// Where the line between two panes falls.
public struct DuoPaneSplit: Sendable, Equatable {
    public enum Axis: Sendable { case horizontal, vertical }

    /// Horizontal: the panes are side by side. Vertical: one is above the other.
    public var axis: Axis
    /// The length of the first pane (leading, or top) along the axis.
    public var first: CGFloat
    /// The space between the panes.
    public var gap: CGFloat
    /// The length of the second pane (trailing, or bottom) along the axis.
    public var second: CGFloat

    public init(axis: Axis, first: CGFloat, gap: CGFloat, second: CGFloat) {
        self.axis = axis
        self.first = first
        self.gap = gap
        self.second = second
    }
}

public enum DuoPaneMetrics {
    /// The narrowest share of the container either pane may be given.
    public static let minimumFraction: CGFloat = 0.1

    /// The split for `arrangement` in a container of `size`, or nil when only
    /// one pane is shown. `fold` is the crease in the container's coordinates.
    public static func split(
        in size: CGSize,
        arrangement: DuoPaneArrangement,
        fold: CGRect? = nil,
        primaryPlacement: DuoPanePlacement = .first,
        spacing: CGFloat = 0
    ) -> DuoPaneSplit? {
        switch arrangement {
        case .primaryOnly, .secondaryOnly:
            return nil
        case .stacked(let fraction):
            return fractional(.vertical, length: size.height, fraction: fraction, placement: primaryPlacement, spacing: spacing)
        case .sideBySide(let fraction):
            return fractional(.horizontal, length: size.width, fraction: fraction, placement: primaryPlacement, spacing: spacing)
        case .aroundFold:
            if let split = aroundFold(in: size, fold: fold, spacing: spacing) { return split }
            let axis: DuoPaneSplit.Axis = size.width >= size.height ? .horizontal : .vertical
            let length = axis == .horizontal ? size.width : size.height
            return fractional(axis, length: length, fraction: 0.5, placement: .first, spacing: spacing)
        }
    }

    private static func fractional(
        _ axis: DuoPaneSplit.Axis,
        length: CGFloat,
        fraction: CGFloat,
        placement: DuoPanePlacement,
        spacing: CGFloat
    ) -> DuoPaneSplit {
        let gap = min(max(spacing, 0), max(length, 0))
        let available = max(length - gap, 0)
        let clamped = min(max(fraction, minimumFraction), 1 - minimumFraction)
        let primary = (available * clamped).rounded()
        let other = available - primary
        return placement == .first
            ? DuoPaneSplit(axis: axis, first: primary, gap: gap, second: other)
            : DuoPaneSplit(axis: axis, first: other, gap: gap, second: primary)
    }

    /// Nil when there is no crease, or it does not cross the container with
    /// room for a pane on both sides.
    private static func aroundFold(in size: CGSize, fold: CGRect?, spacing: CGFloat) -> DuoPaneSplit? {
        guard let fold, fold.intersects(CGRect(origin: .zero, size: size)) else { return nil }
        let vertical = fold.height >= fold.width
        let length = vertical ? size.width : size.height
        var start = vertical ? fold.minX : fold.minY
        var end = vertical ? fold.maxX : fold.maxY
        // Widen to the requested spacing, centred on the crease.
        let extra = max(spacing - (end - start), 0) / 2
        start -= extra
        end += extra
        let minimum = length * minimumFraction
        guard start >= minimum, length - end >= minimum else { return nil }
        return DuoPaneSplit(axis: vertical ? .horizontal : .vertical, first: start, gap: end - start, second: length - end)
    }
}

public extension DuoPosture {
    /// Picks a value by display: `outer` on the outer display, `inner` on the
    /// inner display. `book` and `tent` override `inner` when given.
    ///
    ///     let columns = duo.posture.pick(outer: 1, inner: 3, book: 2)
    func pick<Value>(outer: Value, inner: Value, book: Value? = nil, tent: Value? = nil) -> Value {
        switch self {
        case .compact: outer
        case .expanded: inner
        case .book: book ?? inner
        case .tent: tent ?? inner
        }
    }
}

public extension Set where Element == DuoPosture {
    /// The outer display, or any compact-width window.
    static var outer: Set<DuoPosture> { [.compact] }
    /// The inner display in any posture.
    static var inner: Set<DuoPosture> { [.expanded, .book, .tent] }
    /// The inner display, partially folded either way.
    static var partiallyFolded: Set<DuoPosture> { [.book, .tent] }
}
