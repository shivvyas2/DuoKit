# ``DuoKit``

Make a SwiftUI app lay out correctly on iPhone Duo: folded, open, held like a book, and propped like a tent.

## Overview

Add `.duoReady()` to the root view of each scene. Every DuoKit component below it then knows the posture and where the crease is.

```swift
WindowGroup {
    ContentView()
        .duoReady()
}
```

Then replace the pieces that do not adapt on their own. Choose what each display shows with ``DuoScreen``, arrange two panes per posture with ``DuoPanes``, and reflow cards with ``DuoGrid``. On an iPhone or iPad without a hinge every component lays out like ordinary SwiftUI.

To see a posture without the hardware, use `.duoSimulate(_:)` in the app, the `.duo(_:)` preview trait, or ``DuoPreviewGallery`` to see every posture at once.

## Topics

### Starting

- ``DuoLayout``
- ``DuoPosture``

### Choosing content per display

- ``DuoScreen``

### Arranging panes

- ``DuoPanes``
- ``DuoPaneStyle``
- ``DuoPaneArrangement``
- ``DuoPanePlacement``
- ``DuoPaneContext``

### Components

- ``DuoGrid``
- ``DuoSplit``
- ``DuoTentLayout``
- ``DuoTabShell``
- ``DuoTabLabel``
- ``DuoBar``

### Previews and testing

- ``DuoSimulation``
- ``DuoPreviewPosture``
- ``DuoPreviewGallery``
- ``DuoPreviewDevice``
