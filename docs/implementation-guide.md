# DuoKit implementation guide

## Purpose

This document tells an iOS developer how to make an existing SwiftUI app lay out correctly on iPhone Duo using DuoKit. It assumes a working app and no prior knowledge of foldables. Every code block is complete and can be pasted as written. A developer who follows the six steps in order will have a Duo-ready app and a way to prove it without owning the device.

To have an AI coding agent do this work, give it the [agent prompt](ai-prompt.md) instead.

## Background

iPhone Duo has two displays. The outer display behaves like an ordinary iPhone. The inner display is tablet-sized, and it can be used flat, half folded with the crease running top to bottom (book), or half folded with the crease running side to side (tent).

Rebuilding an app with the iOS 27.1 SDK is enough to fill the inner display, and Apple's standard containers adapt by themselves. Custom interface does not. A hand-built tab bar stays at the bottom, a card list stays one column wide, and a button can land on the crease. DuoKit replaces those specific pieces with ones that adapt, and leaves the rest of the app alone.

DuoKit is a Swift package that is compiled into your app. It is not an app, a service or a runtime. It has no dependencies, collects no data and makes no network requests.

## What changes for your users

| Posture | How the phone is held | What DuoKit does |
| --- | --- | --- |
| Closed | Folded, outer display | Nothing changes, except that a custom tab bar becomes a rail on the edge where the system stands its own bars |
| Open | Inner display, flat | Tabs become a sidebar, card grids gain columns, paired views sit side by side |
| Book | Half folded, vertical crease | As open, with the crease kept in a gutter between columns and the sidebar filling the left page |
| Tent | Half folded, horizontal crease | Content sits above the crease and controls below it |

On every other iPhone and iPad, and on iOS earlier than 27.1, the components fall back to ordinary layouts. Adopting DuoKit does not change how the app looks on those devices.

## Requirements

| Item | Version | Note |
| --- | --- | --- |
| Xcode | 27.1 | Needed to build against the Duo APIs |
| Deployment target | iOS 17.0 or later | Duo behaviour switches on at iOS 27.1 |
| Swift | 6.0 | |
| UI framework | SwiftUI | UIKit screens are not adapted. See the FAQ |

## Step 1. Add the package

In Xcode choose File › Add Package Dependencies, paste the URL below, and add the `DuoKit` library to your app target.

```
https://github.com/shivvyas2/DuoKit
```

For a `Package.swift` project:

```swift
dependencies: [
    .package(url: "https://github.com/shivvyas2/DuoKit", from: "0.2.0"),
],
targets: [
    .target(name: "YourApp", dependencies: [.product(name: "DuoKit", package: "DuoKit")]),
]
```

For an XcodeGen `project.yml`:

```yaml
packages:
  DuoKit:
    url: https://github.com/shivvyas2/DuoKit
    from: 0.2.0
targets:
  YourApp:
    dependencies:
      - package: DuoKit
```

## Step 2. Switch it on

Add `.duoReady()` to the root view of each scene. This one modifier measures the device and publishes the result to every DuoKit component below it. Nothing else in DuoKit works without it.

```swift
import SwiftUI
import DuoKit

@main
struct YourApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .duoReady()
        }
    }
}
```

If the app uses the system `TabView`, this is already a visible improvement: on the inner display the tabs move to a sidebar. Pass `.duoReady(sidebar: false)` to keep the tab bar.

## Step 3. Add a test switch

You need to see each posture without the hardware. Paste this type anywhere in the app:

```swift
import SwiftUI
import DuoKit

/// `-duo closed|open|book|tent` as a launch argument fakes a posture. Debug builds only.
enum DuoLaunch {
    static var simulation: DuoSimulation? {
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "duo") {
        case "closed": .closed
        case "open": .open
        case "book": .book
        case "tent": .tent
        default: nil
        }
        #else
        nil
        #endif
    }

    static var showsOverlay: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "duoOverlay")
        #else
        false
        #endif
    }
}
```

Then extend the root from Step 2. The order matters: the overlay goes inside `.duoReady()`, the simulation goes outside it.

```swift
ContentView()
    .duoDebugOverlay(DuoLaunch.showsOverlay)
    .duoReady()
    .duoSimulate(DuoLaunch.simulation)
```

In Xcode open Product › Scheme › Edit Scheme › Run › Arguments and add `-duo book -duoOverlay YES`. Run on an iPad simulator for open, book and tent, and on an iPhone simulator for closed. The overlay draws the safe area in blue, the crease in red and the inner camera in orange, and prints the posture in the corner.

Release builds ignore both arguments, so this code can ship.

### Xcode previews

The same postures are available in the preview canvas, with no launch arguments and no `.duoReady()` in the preview. `DuoPreviewGallery` shows all four at once, each in a frame the size of the display it stands for:

```swift
#Preview("Every posture") {
    DuoPreviewGallery {
        ReaderScreen()
    }
}
```

To preview one posture at full size, use the trait. It needs iOS 18 or later, so mark the preview if your deployment target is lower:

```swift
@available(iOS 18.0, *)
#Preview("Book", traits: .duo(.book, overlay: true)) {
    ReaderScreen()
}
```

`DuoPreviewGallery(postures: [.closed, .book], scale: 0.75, overlay: false) { ... }` chooses the postures, the drawing scale and whether the crease is drawn. Inside a gallery frame DuoKit components follow the frame. System containers such as `TabView` still follow the canvas's real size class, so judge those with the trait on an iPad canvas or in the simulator.

## Step 4. Replace the pieces that do not adapt

Find your case in the table, then paste the matching recipe. Most apps need two or three of them.

| Your screen has | Recipe |
| --- | --- |
| Cards or tiles in a column | 4.1 `DuoGrid` |
| A picture, video or artwork with controls under it | 4.2 `DuoTentLayout` |
| A list that opens a detail, or any two views that belong together | 4.3 `DuoSplit` |
| A hand-built tab bar | 4.4 `DuoTabShell` |
| A hand-built row of icon buttons | 4.5 `DuoBar` |
| A button, card or alert that can sit in the middle of the screen | 4.6 `.avoidsFold()` |
| Two areas you want to arrange differently in each posture | 4.7 `DuoPanes` |
| A screen that should be a different view on each display | 4.8 `DuoScreen` |
| A layout of your own that none of these fit | 4.9 Read the posture |

### 4.1 Card grid

Replace the `VStack` or `LazyVGrid` that holds the cards. The grid shows one or two columns folded and an even number open. In book posture each page gets its own columns, so the crease never crosses a card. Mark a row that must stay full width with `.duoGridSpan(.full)`.

```swift
ScrollView {
    DuoGrid(minColumnWidth: 170, spacing: 12) {
        SummaryHeader().duoGridSpan(.full)
        SleepCard()
        StressCard()
        StepsCard()
        HeartCard()
    }
    .padding()
}
```

`minColumnWidth` is the narrowest a card may become. Set it to the width at which your card still reads well. `maxColumns:` caps the count if four columns is too many.

### 4.2 Content above, controls below

Use this for players, cameras, timers and anything a person props up on a table. In tent posture the first block ends exactly at the crease and the second starts below it. In every other posture the two blocks stack.

```swift
DuoTentLayout {
    Artwork()
} bottom: {
    PlaybackControls()
}
```

### 4.3 Two views that belong together

On iOS 27.1 this is Apple's `ArrangementView` in its split style, which keeps the fold between the two views. On earlier systems the views sit side by side when open and stack when folded.

```swift
DuoSplit {
    MessageList(selection: $selected)
} secondary: {
    MessageDetail(id: selected)
}
```

### 4.4 Custom tab bar

`DuoTabShell` takes over where the bar goes and leaves how it looks to you. It is a bottom bar on an ordinary phone, a rail when the Duo stands its bars vertically, and a sidebar when open. Pages are created once and kept, so scroll position and state survive both tab switches and folding.

```swift
enum AppTab: Hashable, CaseIterable {
    case home, inbox, settings

    var title: String {
        switch self {
        case .home: "Home"
        case .inbox: "Inbox"
        case .settings: "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .home: "house.fill"
        case .inbox: "tray.fill"
        case .settings: "gearshape.fill"
        }
    }
}

struct RootTabs: View {
    @State private var tab = AppTab.home

    var body: some View {
        DuoTabShell(selection: $tab, tabs: AppTab.allCases) { tab in
            switch tab {
            case .home: HomeScreen()
            case .inbox: InboxScreen()
            case .settings: SettingsScreen()
            }
        } item: { tab, context in
            DuoTabLabel(tab.title, systemImage: tab.symbol, context: context)
        }
    }
}
```

This form uses a system-material bar. To keep your own bar's look, add a third closure that wraps the items:

```swift
} chrome: { placement, items in
    items
        .padding(6)
        .background(.thinMaterial, in: Capsule())
        .padding(8)
}
```

To draw your own tab items, read `context.isSelected` and `context.placement` (`.bottomBar`, `.rail`, `.sidebar`) in the `item` closure in place of `DuoTabLabel`. If your pages already add bottom padding for the bar, pass `bottomBar: .overlaysContent` and read `@Environment(\.duoTabPlacement)` to pad only while the bar is at the bottom.

### 4.5 Row of icon buttons

`DuoBar` lays its buttons in a row, or in a column when the system stands its bars on an edge. `.duoBarInset` pins it to the correct edge and insets the content so nothing is hidden under it. Use it for icon buttons only. Text buttons and segmented controls should stay horizontal.

```swift
Canvas()
    .duoBarInset {
        DuoBar(spacing: 16) {
            Button("Undo", systemImage: "arrow.uturn.backward") { undo() }
            Button("Draw", systemImage: "pencil.tip") { draw() }
            Button("Share", systemImage: "square.and.arrow.up") { share() }
        }
        .labelStyle(.iconOnly)
        .padding()
    }
```

### 4.6 Keep a control off the crease

One modifier. When the Duo is half folded and the view overlaps the crease, the view moves just clear of it toward the nearer side. Use it on buttons, cards and alerts. Do not use it on scrolling content, which is allowed to run across the fold.

```swift
Button("Start session") { start() }
    .buttonStyle(.borderedProminent)
    .avoidsFold()
```

### 4.7 Two panes, arranged per posture

`DuoPanes` is the general form of 4.2 and 4.3. You give it two views and say how they share the screen in each posture. It handles the crease.

```swift
DuoPanes(.sidebar) {
    ChapterList()
} secondary: {
    Reader()
}
```

There are three presets.

| Preset | Outer display | Open | Book | Tent |
| --- | --- | --- | --- | --- |
| `.automatic` | Stacked | Side by side | Left and right pages | Above and below the crease |
| `.sidebar` | Primary pane alone | Side by side, primary narrow | Left and right pages | Above and below the crease |
| `.contentAndControls` | Stacked, primary larger | Side by side, primary larger | Left and right pages | Above and below the crease |

Every posture can be changed. The arrangements are `.primaryOnly`, `.secondaryOnly`, `.stacked(primaryFraction:)`, `.sideBySide(primaryFraction:)` and `.aroundFold`. `primaryPlacement` chooses the side: `.first` is the left page or the top, `.last` is the right page or the bottom.

```swift
struct ReaderScreen: View {
    @State private var chapter: Int?

    private var style: DuoPaneStyle {
        var style = DuoPaneStyle.sidebar
        // Outer display: the list until a chapter is picked, then the reader.
        style.compact = chapter == nil ? .primaryOnly : .secondaryOnly
        // Open: the list takes 30 percent.
        style.expanded = .sideBySide(primaryFraction: 0.3)
        // Book: the reader on the left page, the list on the right.
        style.primaryPlacement = .last
        return style
    }

    var body: some View {
        DuoPanes(style) {
            ChapterList(selection: $chapter)
        } secondary: {
            Reader(chapter: chapter)
        }
    }
}
```

A pane can ask where it is. `isAlone` is true when the other pane is off screen, which is when a Back button is needed.

```swift
struct Reader: View {
    var chapter: Int?
    @Environment(\.duoPane) private var pane

    var body: some View {
        Text("Chapter \(chapter ?? 1)")
            .toolbar {
                if pane?.isAlone == true {
                    Button("Chapters") { }
                }
            }
    }
}
```

A pane that an arrangement hides is removed from the screen, so keep what must survive, such as a selection, in state above the panes as `ReaderScreen` does.

### 4.8 A different view on each display

Use `DuoScreen` when the outer and inner displays should show different views, not the same view rearranged. Add `.duoContent(in:)` to override a single posture.

```swift
DuoScreen {
    CompactDashboard()          // outer display
} inner: {
    WideDashboard()             // open, book and tent
}
.duoContent(in: [.tent]) {
    GlanceDashboard()           // tent only
}
```

For one view or one value, there are smaller tools:

```swift
ChartLegend()
    .duoVisible(in: .inner)                           // only on the inner display

let padding = duo.posture.pick(outer: 16, inner: 32)  // a value per display

PlayerView()
    .onDuoPostureChange { old, new in                 // a side effect
        if new == .compact { pausePreview() }
    }
```

The posture sets are `.outer`, `.inner` and `.partiallyFolded`, or any set you write, such as `[.book, .tent]`. The two views in a `DuoScreen` are separate, so state inside one is lost when the Duo is opened or closed. Keep it in a model above.

### 4.9 A layout of your own

Read the posture from the environment and branch on it. Prefer `isOpen` to naming a posture, so the layout also works flat.

```swift
struct Dashboard: View {
    @Environment(\.duoLayout) private var duo

    var body: some View {
        if duo.posture.isOpen {
            WideDashboard()
        } else {
            NarrowDashboard()
        }
    }
}
```

`duo.posture` is one of `.compact`, `.expanded`, `.book` or `.tent`. `duo.isFoldable` is true only on hardware with a hinge. `duo.hingeAngle` is in degrees, 180 when flat, and is meant for visual effects, not for layout.

## Step 5. Find what else will break

DuoKit ships a check that reads your source and reports what goes wrong on a foldable. Once the package is added, there is nothing else to install.

In an Xcode project, right-click the project in the navigator and choose DuoLint. In a Swift package, run:

```sh
swift package duo-lint
```

To lint a folder without adding the package, clone DuoKit and run `swift run duo-lint /path/to/YourApp` from the clone.

| Rule | Severity | What it catches | Fix |
| --- | --- | --- | --- |
| `main-screen` | Error | `UIScreen.main` | Read size from the view's geometry. The device has two screens |
| `idiom-layout` | Warning | Layout chosen by `userInterfaceIdiom` | An open Duo reports `.phone`. Use size classes or `duoLayout.posture.isOpen` |
| `orientation-layout` | Warning | Layout chosen by device or interface orientation | Use size classes |
| `fixed-width` | Warning | `.frame(width:)` of 300 points or more | Use `maxWidth`, a flexible layout or `DuoGrid` |
| `portrait-only` | Warning | Portrait-only in Info.plist, project.yml or build settings | The inner display ignores it. Make the layout work in landscape |
| `requires-full-screen` | Warning | `UIRequiresFullScreen` | Remove it |

The output is in Xcode's warning format, with a file and line for each finding. The command exits with status 1 when it finds an error, which lets it gate a CI job.

## Step 6. Verify

Work through this list for every screen you changed. A screen passes when all five rows hold.

| Launch argument | Simulator | Expect |
| --- | --- | --- |
| none | iPhone | The screen looks exactly as it did before DuoKit |
| `-duo closed` | iPhone | A custom tab bar is a rail on the right edge. Everything else is unchanged |
| `-duo open` | iPad | Sidebar, more grid columns, split views side by side |
| `-duo book -duoOverlay YES` | iPad | No card or button under the red crease |
| `-duo tent -duoOverlay YES` | iPad | Content ends above the red crease, controls start below it |

Simulation fakes the posture and the crease. It does not exercise the real hinge, the inner camera cutout or the system's own bar placement. Before release, run once on the iPhone Duo simulator in Xcode 27.1 and fold it from Device Hub.

## What DuoKit does not do

It does not adapt UIKit views. It does not change system containers such as `NavigationStack`, `List` or `TabView`, which already adapt. It does not move content between the two displays or handle continuity when the phone is opened, because the system does that. It does not replace testing on the Duo simulator.

## Frequently asked questions

**Will this change my app on existing iPhones?** No. Without a hinge and without a simulation, `duoLayout.posture` follows the size class, and each component draws the same layout a plain SwiftUI stack or grid would.

**Do I have to convert every screen?** No. `.duoReady()` at the root is the only mandatory change. Convert the screens the linter flags and the ones that look stretched in `-duo open`. Leave the rest.

**My app targets iOS 17. Does it still build?** Yes. The deployment target is iOS 17. The Duo APIs are called behind availability checks for iOS 27.1.

**My app is UIKit, or partly UIKit.** DuoKit components are SwiftUI views. A UIKit app can host them in a `UIHostingController`. UIKit screens themselves need Apple's trait and layout guide APIs.

**My app is React Native or Flutter.** DuoKit does not apply. Those frameworks need their own support for the Duo.

**Does the test switch reach my users?** No. `DuoLaunch` returns nil outside Debug builds, and `.duoSimulate(nil)` uses the real device.

**Why is my layout not reacting to `-duo book`?** Check three things in order. `.duoReady()` is on the root view. `.duoSimulate(...)` is applied after it in the modifier chain, which places it outside. The simulator is an iPad, because book and tent need a regular-width window.

**Can I ship before the Duo is released?** Yes. Until a device reports a hinge, the components behave as ordinary layouts.

## Reference

| Symbol | Kind | Purpose |
| --- | --- | --- |
| `.duoReady(sidebar:)` | Modifier | Root switch. Required once per scene |
| `.duoSimulate(_:)` | Modifier | Fakes `.closed`, `.open`, `.book` or `.tent`. Pass nil for the real device |
| `.duoDebugOverlay(_:)` | Modifier | Draws safe area, crease, camera and posture |
| `.duo(_:overlay:)` | Preview trait | Puts a `#Preview` in a posture. iOS 18 and later |
| `DuoPreviewGallery` | View | Every posture side by side in one preview |
| `\.duoLayout` | Environment | `posture`, `hinge`, `hingeAngle`, `isFoldable` |
| `DuoGrid` | View | Card grid that reflows and keeps the crease in a gutter |
| `.duoGridSpan(_:)` | Modifier | `.full` makes a grid item take the whole row |
| `DuoTentLayout` | View | Content above the crease, controls below |
| `DuoSplit` | View | Two related views, side by side or stacked |
| `DuoPanes` | View | Two panes with an arrangement per posture |
| `DuoPaneStyle` | Value | The arrangement for each posture, the primary pane's side, and spacing |
| `\.duoPane` | Environment | A pane's role and whether it is alone |
| `DuoScreen` | View | One view on the outer display, another on the inner |
| `.duoContent(in:)` | Modifier | Replaces a view in the given postures |
| `.duoVisible(in:)` | Modifier | Keeps a view only in the given postures |
| `posture.pick(outer:inner:book:tent:)` | Method | One value per display |
| `.onDuoPostureChange(_:)` | Modifier | Runs a side effect when the posture changes |
| `DuoTabShell` | View | Custom tab bar as bottom bar, rail or sidebar |
| `DuoTabLabel` | View | Standard tab item for `DuoTabShell` |
| `\.duoTabPlacement` | Environment | Where the enclosing shell put its bar |
| `DuoBar` | View | Icon buttons as a row or a column |
| `.duoBarInset(_:)` | Modifier | Pins a bar to the bottom or to the system's bar edge |
| `.avoidsFold()` | Modifier | Moves a control clear of the crease |
| `swift package duo-lint` | Command | Static check for foldable problems |
