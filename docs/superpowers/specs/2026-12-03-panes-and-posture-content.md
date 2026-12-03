# Panes and per-posture content

## Problem

DuoKit 0.1.0 adapts specific pieces (tab bars, grids, bars) and decides the result itself. A developer cannot say "this screen on the outer display, that one on the inner display", or "the list on the left page and the reader on the right, but the reader alone when folded". `DuoSplit` and `DuoTentLayout` each cover one fixed arrangement.

## Goals

- Let a developer choose content per display and per posture.
- Let a developer choose how two panes are arranged in every posture, and which pane takes which side.
- Keep the defaults good enough that the one-line form is still correct.
- Stay inside Apple's guidance: lay out by size class, react to the crease only when partially folded, never put a control in the fold.

## Design

Decisions are pure functions in `DuoKitCore`.

| Piece | What it decides |
| --- | --- |
| `DuoPaneArrangement` | `.primaryOnly`, `.secondaryOnly`, `.stacked(primaryFraction:)`, `.sideBySide(primaryFraction:)`, `.aroundFold` |
| `DuoPaneStyle` | One arrangement per posture, where the primary pane goes, and the spacing. Presets: `.automatic`, `.sidebar`, `.contentAndControls` |
| `DuoPaneMetrics.split` | The axis and the two lengths for a container size, arrangement and crease. Fractions are clamped so neither pane vanishes. `.aroundFold` uses the crease when it crosses the container with room on both sides, and otherwise splits the longer side evenly |
| `DuoPosture.pick(outer:inner:book:tent:)` | One value per display, with book and tent falling back to inner |
| `Set<DuoPosture>.outer`, `.inner`, `.partiallyFolded` | Names for the common groups |

`DuoKit` applies them.

| Piece | What it does |
| --- | --- |
| `DuoPanes(style) { primary } secondary: { secondary }` | Lays the panes out with a stack, so right-to-left layouts mirror. Publishes `duoPane` (role, whether the pane is alone, the arrangement) to each pane |
| `DuoScreen { outer } inner: { inner }` | A different view on each display |
| `.duoContent(in:)` | Replaces a view in the given postures |
| `.duoVisible(in:)` | Keeps a view only in the given postures |
| `.onDuoPostureChange` | A side-effect hook |

## Simulated crease

The simulated crease was stored in global coordinates. Inside a scaled container the global frame is scaled and a view's own coordinates are not, so the crease was drawn in the wrong place. It is now stored in the coordinates of the `.duoReady()` view, which publishes a named coordinate space. This is what makes a scaled preview gallery possible.

## Not in scope

More than two panes. Animated transitions between arrangements beyond what SwiftUI gives a stack. Moving content between the two displays, which the system owns.
