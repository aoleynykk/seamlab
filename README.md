# SeamLab

An iOS editor for one photo across three portrait slides. Reframe the photo, protect details near a cut, compare neighboring slides and export three verified PNGs.

## Interactive demos

Open [the demo gallery](Docs/Demos/index.html) in a browser from a local checkout. On macOS, run `open Docs/Demos/index.html` from the project root. Keep the directory structure intact so the preview can load the calibration panorama. These HTML examples run offline, outside the app bundle.

- [Smart Seams](Docs/Demos/SeamLab-Discovery.html#lab) shows why shifting a photo by +52 px can break the adjacent cut. Try −72 px and compare both edges.
- [Hit testing](Docs/Demos/SeamLab-HitTesting.html) lets you tap a panorama and change zoom. Compare 138 pt and 139 pt at 1×.
- [Pinch and Fill](Docs/Demos/SeamLab-Pinch.html) simulates a moving pinch center. Compare **Move and zoom** with **Fill limit** to see when the photo stops tracking one axis.
- [PNG verification](Docs/Demos/SeamLab-Export.html) compares a synthetic one-column export fault with the same stripe deliberately included in the source.
- [Photo orientation](Docs/Demos/SeamLab-Import.html) simulates all eight EXIF orientations and shows how Fill changes the visible area of a portrait.
- [Slide preview](Docs/Demos/SeamLab-Editor.html) lets you change the spacing between two slides and inspect the same cut with a one-pixel source stripe.
- [Face protection](Docs/Demos/SeamLab-Faces.html) simulates a cached full scan and a closer check at each cut. Pan to −130 px and toggle **Check cuts**.

## Run the calibration app

Use a Mac with Xcode 15 or newer and an iPhone simulator running iOS 16 or newer. Keep the project inside this directory. Its local Swift package reference resolves to the parent of Demo.

```sh
swift test
open Demo/SeamLabDemo.xcodeproj
```

Select the SeamLabDemo scheme and an iPhone simulator. Press Command-R to run. If Xcode asks for signing when a physical device is selected, select your development team and your own bundle ID.

### Choose a photo

Tap **Choose photo** and select one still image. The system picker provides access to the selected representation. SeamLab keeps a temporary copy for export. Cancelling the picker or a pending transfer preserves the current crop and marks. A successful selection starts a new centered Fill crop with no previous marks or undo history. Tap **Sample** to return to the calibration panorama and its synthetic stripe tool.

Image I/O applies EXIF orientation to a preview of at most 2048 px on its longer side. Crop geometry and protection marks use the full upright source dimensions. Export reopens the selected file and applies orientation when drawing into the output bitmap. The magnifier samples the preview, so inspect the verified PNGs for fine detail. See the [iPhone measurements](EVIDENCE.md#sl-05-photo-import).

### Reframe the photo

1. Pinch outward on the panorama. In Simulator, hold Option and drag outward. The fixture starts at exactly 1× Fill, so zoom in to make room to pan.
2. Drag the photo with one finger. The triangular markers stay on the document cuts. The two slides below follow the same crop, including a pending shift.
3. Pinch inward or drag toward a corner. Fill stops each edge at the canvas boundary. **Undo crop** restores the previous framing in one step, including a continuous drag and pinch. **Reset** returns to the original framing and removes the test stripe.

### Protect faces in an imported photo

Vision scans the full upright preview once per imported photo. A second pass checks three overlapping areas along each cut. Drag or pinch to reframe. The blue outlines follow the photo while you move. When both gestures finish, the editor checks the new cut positions and merges the results with the cached full scan. You can continue editing or export while it checks.

Tap the face count to turn automatic protection off. **Faces off** restores it and checks the current crop if it changed. The calibration sample bypasses detection.

The editor checks all enabled face rectangles and yellow manual marks together. **Preview** shows the suggested shift. **Apply** changes the crop, **Ignore** keeps the split and **Undo** restores the last crop. **Clear** removes only manual marks. A late detection cancels a pending preview if it would put a protected region at risk.

If a protected region extends outside the crop, reframe first or turn off face protection and mark only the details you want to keep. A face rectangle can miss hair, a small face or a profile. Check both slide pairs before sharing. Detection is optional and never blocks export. The outlines are editor guides and stay out of the PNGs.

### Protect a detail across both cuts

1. Touch and hold the panorama under a triangle. At 1× the photo has no spare width. The editor reports **No safe shift** and leaves the image in place.
2. Tap **Clear**, pinch outward, then hold under the triangle again. Each press marks a 180 × 180 document-pixel square at the current scale. The mark stays attached to the source as you reframe. Hold inside a mark to remove it.
3. Tap **Preview** to compare the suggested placement at either cut. **Ignore** keeps the original split until you change the framing or marks. **Apply** commits the shift and **Undo** restores the previous crop. **Clear** removes all marks.

The editor checks every mark against both cuts, with 12 px of clearance. It offers only whole-pixel horizontal moves that preserve Fill and keep each marked region fully visible. If a manual crop hides a mark, reframe or clear the marks first. Try the [two-region example](Docs/Demos/SeamLab-Discovery.html#lab) offline.

### Compare neighboring slides

Tap a dashed guide or choose **Seam 1** or **Seam 2** in the bottom strip. The preview shows slides 1 and 2 or slides 2 and 3 in export order. The space between them is part of the editor. Both slides keep their full 1080 columns.

Tap **Inspect** to magnify the cut, then **Slides** to check the composition again. Switching views preserves the crop, marks, pending shift and undo history. The magnifier samples a 96 × 48 document-pixel window at the selected cut. On an imported photo it uses the reduced preview. The export check uses the original.

### Check the synthetic stripe

1. Tap **Reset** to start at 1×. Tap below the second triangle on the panorama to inspect **Seam 2**. Tap between the triangles and check that the selection stays on Seam 2. Return to **Seam 1**, scroll the bottom action strip to the end and tap **Add 1 px stripe**.
2. The editor opens the magnifier. The last column of slide 1 turns white. Close the tools with **×** and reopen them. The chosen tiles must remain in place.
3. Return the action strip to the beginning. Tap **Seam 2**. The stripe is still in slide 1, outside this view. Tap **Reset** and return to **Seam 1**.

The stripe tool is available only for the bundled sample. At 1× the magnifier covers 96 × 48 source pixels. The stripe belongs to source column 1079 and moves with the photo.

### Export the current crop

1. Finish the gesture. If a suggested shift is in preview, choose **Apply** or **Ignore**.
2. Tap **Export** at the top of the editor. The app writes `slide-01.png`, `slide-02.png` and `slide-03.png` in left-to-right order. Each image is 1080 × 1350 px. The source stripe, if enabled, is part of the image. Guides, marks and the magnifier stay in the editor.
3. After verification, choose **Share** and **Save to Files** to keep the PNGs. **Discard** releases the temporary files. **Cancel** or a change to the crop stops an export in progress.

`CarouselPNGExport` draws the original upright source once into a 3240 × 1350 sRGB canvas, preserving fractional placement. It crops the raster at columns 1080 and 2160 and encodes each slice as a separate PNG. The export canvas goes out of scope before verification draws an independent reference from the source.

Verification decodes the saved files into RGBA8 and checks all 4,374,000 pixels, including columns 1079, 1080, 2159 and 2160. A mismatch blocks sharing and reports the pixel count and affected global columns. Each full-canvas RGBA8 buffer takes about 16.7 MiB.

## Test paths

| Where | Scope |
| --- | --- |
| Terminal, swift test | Pure Swift tests. On macOS this also runs the Core Graphics PNG checks. UIKit code is conditional. |
| Package.swift opened in Xcode, SeamLab-Package scheme on iPhone Simulator | Core tests, aspect-fit hit testing, gesture transitions and cancellation, preview geometry and toolbar layout at three widths in both layout directions. |
| Demo/SeamLabDemo.xcodeproj, SeamLabDemo scheme, Command-U | XCUITests cover pinch, drag, manual marks, preview, ignore, apply, undo, reset, seam selection, closing the panel after scrolling and verifying a reframed PNG export. |

A successful geometry test does not prove that a touch will survive gesture arbitration. Keep the UI test and also exercise the controls while the strip is decelerating on hardware. Record results in EVIDENCE.md.

## Code map

- `Sources/SeamCore/PhotoTransform.swift` maps oriented source pixels to document pixels and enforces Fill. `PhotoFraming` in SeamUI treats overlapping gestures as a single edit. The pinch center controls translation while both recognizers are active. Cancellation restores the framing from before the first gesture.
- `PhotoPreview` uses Core Animation to sample the same image and transform for the panorama, neighboring slides and magnifier. `SlidePairView` uses the exporter's `Carousel.columns` ranges. Gesture updates change the sampled rectangles without cropping a new bitmap.
- `SeamProtection` projects source marks into the document and calls `SeamScene` in `Sources/SeamCore/Carousel.swift`. The solver checks the ends of each allowed interval against every protected box. This is quadratic in the number of box/seam pairs, appropriate for a small set of manual marks. The editor requests suggestions after a gesture ends.
- Samples/Calibration.swift assembles ordered, upright, opaque PNG fixtures into an sRGB bitmap for calibration.
- `PhotoPickerButton` bridges PhotosPicker into the UIKit editor. `EditorSource` separates the calibration inputs from an `ImportedPhoto`. The latter owns the selected file and its preview.
- `FaceScan` caches the full request for the current source and cancels obsolete cut checks. `FaceDetection` runs [Vision face detection](https://developer.apple.com/documentation/vision/vndetectfacerectanglesrequest) off the main actor. `SeamFaceTile` maps each document window into the upright preview and converts [normalized lower-left boxes](https://developer.apple.com/documentation/vision/vndetectedobjectobservation/boundingbox) back to source pixels using the rounded crop. Full-preview boxes take priority when detections overlap. `PhotoFraming` projects the merged boxes through the current edit. The simulator uses CPU inference.
- Sources/SeamUI/EditorToolbar.swift keeps the scrolling strip and close button in separate layout regions. InspectorDemoViewController.swift manages image replacement, framing and export.
- Samples/Fixtures/README.md describes the reference data and their limits. The synthetic fault is a test condition.

## Selecting a seam

`OverviewLayout` fits the panorama into the image view and ignores taps in the padding. Coordinates start at the top left, with x increasing to the right and y down. `ViewportTransform` scales document x from pixels to local points, then adds the fitted image's left offset. A 3240 px panorama displayed at 324 pt starting at x = 18 pt places the cuts at 126 and 234 pt.

`nearestSeam` returns the closest cut in document pixels within 12 pt of the tap. The left cut wins a tie. The overview markers and hit testing share this transform. Use the **Seam 1** and **Seam 2** buttons or the adjustable panorama in VoiceOver to select a seam without aiming at a marker.
