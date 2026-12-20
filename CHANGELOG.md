# Changelog

All notable changes to DuoKit are recorded here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- **Demo posture log.** Launching the demo with `-duoLog YES` writes every posture, hinge and size change to `Documents/duo-log.txt`, so a fold on the iPhone Duo simulator can be checked from outside it.

### Fixed

- **duo-lint reads whole files.** A block comment or a multi-line string that mentions `UIScreen.main` is no longer reported as an error. A `.frame(width:)` whose arguments are split across lines is now caught, and code inside a string interpolation is checked.
- **duo-lint is fast on large projects.** Each rule's pattern is now built once per file and not once per line. A 2,900 line `project.pbxproj` went from about 5 seconds to under a tenth of one, and a tree that did not finish in ten minutes now takes about half a minute.

## [0.2.0] - 2026-12-03

You now decide what each display shows and how panes are arranged in every posture, and you can see all of it in Xcode's preview canvas.

### Added

- **`DuoPanes`.** Two panes with an arrangement for every posture: `.primaryOnly`, `.secondaryOnly`, `.stacked`, `.sideBySide` or `.aroundFold`, which gives each pane a side of the crease whichever way it runs. `primaryPlacement` chooses the leading or trailing page. Presets `.automatic`, `.sidebar` and `.contentAndControls`. Each pane reads `duoPane` to learn its role and whether it is alone.
- **`DuoScreen`, `.duoContent(in:)` and `.duoVisible(in:)`.** A different view on the outer and inner displays, with overrides for any set of postures.
- **`posture.pick(outer:inner:book:tent:)`.** One value per display, for spacing, column counts and the like.
- **`.onDuoPostureChange`.** A hook for side effects when the Duo is opened, closed or folded.
- **Posture sets.** `.outer`, `.inner` and `.partiallyFolded`.
- **Xcode previews.** The `.duo(_:overlay:)` preview trait (iOS 18 and later) puts a `#Preview` in any posture. `DuoPreviewGallery` shows closed, open, book and tent side by side at the iPhone Duo's sizes, on any deployment target.
- **`swift package duo-lint`.** A command plugin runs the linter from any package or Xcode project that depends on DuoKit, with nothing to clone.
- **Documentation catalog.** `DuoKit` builds its documentation in Xcode with Product, Build Documentation.
- **Implementation guide.** `docs/implementation-guide.md` walks an existing SwiftUI app through adopting DuoKit in six steps, with a recipe for each component, a launch-argument switch for every posture, and a verification checklist.
- **Prompt for AI coding agents.** `docs/ai-prompt.md` is a self-contained prompt that has an agent add DuoKit to an existing app, convert the screens that need it, and report what it verified.

### Fixed

- The simulated crease is now placed in the `.duoReady()` view's own coordinates, so it is correct inside a scaled or offset container.

## [0.1.0] - 2026-10-26

The first release: the components an app needs to feel native on iPhone Duo, and a linter for what keeps it from feeling that way.

### Added

- **`.duoReady()`.** One modifier at the root publishes the posture (compact, expanded, book, tent), the hinge, and the bar edge to every component, and opts system tab views into a sidebar on the inner display. On iOS before 27.1 and on phones without a hinge it reports size classes only.
- **`DuoTabShell`.** A custom tab bar that keeps its look and moves: along the bottom folded, a rail on the system's bar edge, and a sidebar when open. Held like a book, the sidebar fills the left page so navigation and content each get a page. Tabs are created on first view and kept, so state survives tab switches and folding. `bottomBar: .overlaysContent` and `duoTabPlacement` support apps whose pages pad themselves.
- **`DuoGrid`.** A card grid that reflows between displays, rounds to an even column count when open, and lays out each side of the crease separately so the fold never cuts a card. `.duoGridSpan(.full)` for hero rows.
- **`DuoSplit`.** A primary and secondary pair on Apple's `ArrangementView` split style, with a side-by-side or stacked fallback before iOS 27.1.
- **`DuoBar` and `.duoBarInset`.** Icon bars that turn into a column on the system's vertical bar edge.
- **`.avoidsFold()` and `DuoTentLayout`.** Displacement away from the crease, and the tent posture's content-up, controls-down layout.
- **`.duoDebugOverlay()` and `.duoSimulate(_:)`.** Draw the crease, camera, and safe area; fake any posture on any simulator or preview.
- **`duo-lint`.** Six rules for Swift sources and app configuration, in Xcode's warning format, exiting 1 on errors.
- **Demo app.** A health dashboard, a mail split view, a tent-mode player, and a posture lab.

[Unreleased]: https://github.com/shivvyas2/DuoKit/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/shivvyas2/DuoKit/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/shivvyas2/DuoKit/releases/tag/v0.1.0
