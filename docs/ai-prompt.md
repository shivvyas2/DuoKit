# Prompt for an AI coding agent

Paste everything in the block below into Claude Code, Cursor, Copilot, or any coding agent that is open on your app's repository. It carries all the context the agent needs, so it works without web access. The agent adds DuoKit, converts the screens that need it, and reports what it changed.

Review the diff before you merge it. The agent can compile and lint, but only you can judge how each posture looks.

````text
Add DuoKit to this app so that it lays out correctly on iPhone Duo, Apple's foldable iPhone. The app must look exactly as it does today on every other iPhone and iPad.

## Background

iPhone Duo has an outer display that behaves like an ordinary iPhone and a tablet-sized inner display. The inner display can be flat (open), half folded with a vertical crease (book), or half folded with a horizontal crease (tent). Apple's standard SwiftUI containers adapt on their own. Custom interface does not: hand-built tab bars stay at the bottom, card lists stay one column wide, and controls can land on the crease.

DuoKit is a Swift package of SwiftUI components that fix those specific cases. It is at https://github.com/shivvyas2/DuoKit (MIT, iOS 17 or later, Swift 6, no dependencies). Its full guide is at https://github.com/shivvyas2/DuoKit/blob/main/docs/implementation-guide.md. Read it if you can reach it. Everything you need is also below.

DuoKit only works with SwiftUI. If this app is UIKit only, React Native or Flutter, stop and say so without changing anything.

## What to do

Work in this order, on a new branch.

1. Look before you change anything. Find how the project declares dependencies (Xcode project, Package.swift, XcodeGen project.yml or Tuist), where the root scene is, and which screens use a custom tab bar, a column of cards, a media view with controls, a list with a detail, or a custom row of icon buttons. Read these screens fully.

2. Add the package, version 0.2.0 or later, product `DuoKit`, to the app target only, in whichever way the project already uses. If the project file is generated, edit the source of truth and regenerate. Do not hand-edit a generated .xcodeproj.

3. Switch it on. Add `.duoReady()` to the root view of every scene. If the app uses the system `TabView` and the tabs should stay a bar on the inner display, use `.duoReady(sidebar: false)`.

4. Add the test switch, so each posture can be seen without the hardware. Add this type and apply the three modifiers at the root in exactly this order:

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

```swift
RootView()
    .duoDebugOverlay(DuoLaunch.showsOverlay)   // inside duoReady
    .duoReady()
    .duoSimulate(DuoLaunch.simulation)         // outside duoReady
```

5. Convert the screens that need it, using the table in the next section. Convert a screen only when it matches a row. Leave system containers (`NavigationStack`, `List`, `Form`, `TabView`) alone, because they already adapt.

6. Fix what the linter reports. If the project is a Swift package, run `swift package duo-lint` after adding DuoKit. Otherwise, if you can run shell commands, clone DuoKit to a temporary folder and run `swift run duo-lint /path/to/this/app` from inside the clone. If you cannot run commands, search the app's source for the patterns in the linter table below.

7. Add a preview to each screen you converted, so the developer can see every posture in Xcode: `#Preview("Every posture") { DuoPreviewGallery { TheScreen() } }`. The gallery needs no `.duoReady()` in the preview. Give the screen whatever sample data its existing previews use.

8. Build the app for an iOS simulator and fix every error you introduced.

## Which component to use

| The screen has | Use | Behaviour |
| --- | --- | --- |
| Cards or tiles in a `VStack` or `LazyVGrid` | `DuoGrid(minColumnWidth:spacing:maxColumns:) { ... }` | One or two columns folded, an even count open, the crease in a gutter. `.duoGridSpan(.full)` keeps an item full width |
| A picture, video or artwork with controls | `DuoTentLayout { content } bottom: { controls }` | In tent, content ends at the crease and controls start below it. Otherwise the two stack |
| A list with a detail, or two views that belong together | `DuoSplit { primary } secondary: { secondary }` | Side by side when open, stacked when folded |
| A hand-built tab bar | `DuoTabShell(selection:tabs:content:item:)` | Bottom bar on a phone, rail when bars stand vertically, sidebar when open |
| A hand-built row of icon buttons | `DuoBar(spacing:) { ... }` placed with `.duoBarInset { ... }` | A row normally, a column on the system's bar edge |
| A button, card or alert that can sit mid-screen | `.avoidsFold()` | Moves just clear of the crease when half folded. Never use on scrolling content |
| Two areas that should be arranged differently per posture | `DuoPanes(style) { primary } secondary: { secondary }` | `DuoPaneStyle` has one arrangement per posture (`compact`, `expanded`, `book`, `tent`): `.primaryOnly`, `.secondaryOnly`, `.stacked(primaryFraction:)`, `.sideBySide(primaryFraction:)`, `.aroundFold`. `primaryPlacement` is `.first` (left page or top) or `.last`. Presets: `.automatic`, `.sidebar`, `.contentAndControls`. Panes read `@Environment(\.duoPane)` for `role` and `isAlone` |
| A screen that should be a different view on each display | `DuoScreen { outer } inner: { inner }`, then `.duoContent(in: [.tent]) { ... }` for one posture | State inside each view is lost when the display changes, so keep it in a model above. `.duoVisible(in: .inner)` keeps one view, `duo.posture.pick(outer:inner:book:tent:)` picks one value |
| A custom layout none of these fit | `@Environment(\.duoLayout) private var duo` | Branch on `duo.posture.isOpen`. `duo.posture` is `.compact`, `.expanded`, `.book` or `.tent` |

Custom tab bar, in full:

```swift
DuoTabShell(selection: $tab, tabs: AppTab.allCases) { tab in
    page(for: tab)
} item: { tab, context in
    DuoTabLabel(tab.title, systemImage: tab.symbol, context: context)
} chrome: { placement, items in
    items.padding(6).background(.thinMaterial, in: Capsule()).padding(8)
}
```

`tabs` is an array of a `Hashable` type. `context.isSelected` and `context.placement` (`.bottomBar`, `.rail`, `.sidebar`) let a custom item draw itself. The `chrome` closure is optional and is where the app's existing bar styling goes, so the bar keeps its look. If pages already pad themselves for the bar, pass `bottomBar: .overlaysContent` and read `@Environment(\.duoTabPlacement)` to pad only when the placement is `.bottomBar`.

## What the linter flags

| Pattern | Fix |
| --- | --- |
| `UIScreen.main` | Read size from the view's geometry. The device has two screens |
| Layout chosen by `userInterfaceIdiom` | An open Duo reports `.phone`. Use size classes or `duo.posture.isOpen` |
| Layout chosen by device or interface orientation | Use size classes |
| `.frame(width:)` of 300 points or more | Use `maxWidth`, a flexible layout or `DuoGrid` |
| Portrait-only orientations for iPhone | Report it. Do not change it. See the rules below |
| `UIRequiresFullScreen` | Report it. Do not change it |

Only change an idiom check when it decides layout. Leave checks that decide something else, such as which asset to download or which haptic to play, and list them in your report.

## Rules

Keep the app identical on ordinary iPhones. With no `-duo` argument the app must build to the same interface it has today. This is the most important constraint, because the app ships to people who do not own a Duo.

Keep each screen's own styling. DuoKit decides where things go, not how they look. Move the existing colours, materials, fonts and spacing into the DuoKit component rather than adopting its defaults.

Change as little as possible. Convert only the screens that match the table. Do not refactor, rename or reformat code you are not converting.

Do not change supported orientations, `UIRequiresFullScreen`, the deployment target or signing. Those are product decisions. Report them and let the developer decide.

Do not add other dependencies, and do not copy DuoKit's source into the app.

If a screen is ambiguous, for example a custom tab bar with behaviour `DuoTabShell` may not reproduce, leave it unconverted and explain why in the report.

## Verify

Build the app for an iOS simulator and confirm it compiles with no new warnings from your changes. If you can launch simulators, run with each of these launch arguments and check the screens you converted:

| Launch arguments | Simulator | Expect |
| --- | --- | --- |
| none | iPhone | Identical to before |
| `-duo closed` | iPhone | A custom tab bar is a rail on the right edge. Nothing else changes |
| `-duo open` | iPad | Sidebar, more grid columns, split views side by side |
| `-duo book -duoOverlay YES` | iPad | No card or control under the red crease |
| `-duo tent -duoOverlay YES` | iPad | Content ends above the red crease, controls start below it |

If you cannot launch a simulator, say so. Do not claim a posture was checked when it was only compiled.

## Report

When you finish, write a short report with these parts: the files you changed and which component each screen now uses, the screens you left alone and why, every linter finding you did not fix, exactly what you verified (compiled only, or run, and in which postures), and the launch arguments the developer should use to look at each posture.
````

## After the agent finishes

Run the app yourself with each launch argument in the Verify table. The agent's work is done when all five rows hold on the screens it converted. The [implementation guide](implementation-guide.md) explains each component in more detail if you want to adjust what it wrote.
