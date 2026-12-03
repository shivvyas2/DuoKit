#if os(iOS)
import DuoKitCore
import SwiftUI

/// One screen for the outer display and another for the inner display.
///
///     DuoScreen {
///         CompactDashboard()      // folded
///     } inner: {
///         WideDashboard()         // open, book and tent
///     }
///     .duoContent(in: [.tent]) {
///         GlanceDashboard()       // tent only
///     }
///
/// The two screens are different views, so state held inside one is lost when
/// the Duo is opened or closed. Keep what must survive in a model above.
public struct DuoScreen<Outer: View, Inner: View>: View {
    private let outer: Outer
    private let inner: Inner

    @Environment(\.duoLayout) private var layout

    public init(@ViewBuilder outer: () -> Outer, @ViewBuilder inner: () -> Inner) {
        self.outer = outer()
        self.inner = inner()
    }

    public var body: some View {
        if layout.posture.isOpen {
            inner
        } else {
            outer
        }
    }
}

public extension View {
    /// Shows `content` in place of this view while the posture is one of
    /// `postures`. Apply several to give each posture its own screen; the
    /// outermost match wins.
    ///
    ///     PhoneHome()
    ///         .duoContent(in: .inner) { TabletHome() }
    ///         .duoContent(in: [.book]) { BookHome() }
    func duoContent<Content: View>(
        in postures: Set<DuoPosture>,
        @ViewBuilder _ content: () -> Content
    ) -> some View {
        modifier(DuoContentOverride(postures: postures, replacement: content()))
    }

    /// Keeps this view only while the posture is one of `postures`. The view
    /// is removed otherwise, not hidden, so it takes no space.
    ///
    ///     ChartLegend().duoVisible(in: .inner)
    func duoVisible(in postures: Set<DuoPosture>) -> some View {
        modifier(DuoVisibility(postures: postures))
    }

    /// Runs `action` when the posture changes, with the old and new values.
    /// For side effects such as pausing playback when the Duo is closed.
    /// Layout should read `duoLayout` and not depend on this.
    func onDuoPostureChange(_ action: @escaping (_ old: DuoPosture, _ new: DuoPosture) -> Void) -> some View {
        modifier(DuoPostureObserver(action: action))
    }
}

private struct DuoContentOverride<Replacement: View>: ViewModifier {
    let postures: Set<DuoPosture>
    let replacement: Replacement

    @Environment(\.duoLayout) private var layout

    func body(content: Content) -> some View {
        if postures.contains(layout.posture) {
            replacement
        } else {
            content
        }
    }
}

private struct DuoVisibility: ViewModifier {
    let postures: Set<DuoPosture>

    @Environment(\.duoLayout) private var layout

    func body(content: Content) -> some View {
        if postures.contains(layout.posture) {
            content
        }
    }
}

private struct DuoPostureObserver: ViewModifier {
    let action: (DuoPosture, DuoPosture) -> Void

    @Environment(\.duoLayout) private var layout

    func body(content: Content) -> some View {
        content.onChange(of: layout.posture) { old, new in
            action(old, new)
        }
    }
}
#endif
