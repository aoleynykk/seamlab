# SeamLab experiment log

## Safe shift and usability

Run every case in Samples/Fixtures/shift-cases.json against the Swift implementation. Record the number passing and any failures. Check unsatisfiable, deliberate and already-safe splits separately.

| Scenario | Manual adjustments | Assisted adjustments | Final split or gap | Suggestion accepted? | Notes |
| --- | --- | --- | --- | --- | --- |
| One face at a seam | — | — | — | — | — |
| Multiple faces near different seams | — | — | — | — | — |
| Intentional split | — | — | — | — | — |

## Fixture expectations

| Identity check | Expected | iOS result |
| --- | --- | --- |
| Ordered tiles | 0 differing pixels | Pending |
| White column in the first tile | 1,350 pixels at x = 1079 | Pending |
| Swapped tiles | Comparison fails | Pending |
| One tile missing | Invalid input | Pending |

## Observation in an external editor

Record app version, device, iOS, source image, steps, export format, dimensions, number of attempts, result and screenshots. Record unsuccessful reproduction attempts too. Keep original output files separate from screenshots and test data.

## Device measurements

Use one physical device, the same build settings, the same inputs and the same interaction script. Warm up once, then save five measured runs per version. Record the median export time, the highest memory footprint and the observed hitches for a 15-second gesture sequence. Keep recording and profiling runs separate. Link a trace or screenshot for each claim.

| Build / commit | Device / iOS | Input and action | Export ms, median | Peak memory, MiB | Hitches over 15 s | Trace |
| --- | --- | --- | --- | --- | --- | --- |
| 89c5895 · Release | iPhone 15 · 18.7.1 | SL-04 crop, Low Power Mode off | 183.49 | 67.81 | Unmeasured | [Five runs](Docs/Measurements/SL-04-iPhone15.csv) |
| 89c5895 · Release | iPhone 15 · 18.7.1 | Same crop, Low Power Mode on | 334.72 | 67.73 | Unmeasured | [Five runs](Docs/Measurements/SL-04-iPhone15.csv) |

### SL-04 · Physical export check

The wired iPhone ran a temporary instrumented Release build with the unchanged exporter from `89c5895`. Both sessions used the bundled panorama, a pinch and a 102 px shift to the left. The final scale was 1.8299672463 with document origin (−1442.77859, −541.09824). All measured iterations finished PNG verification.

Each session used one warm-up and five timed calls to `writeVerified()`. A monotonic clock covered rendering, PNG writes, decoding and pixel comparison. Share sheet interaction and the Files copy were outside this interval. Low Power Mode was on in the first session and off in the second. These observations cover one device and crop.

The table reports the highest sampled process physical footprint across the five timed calls. Sampling targeted 1 ms. The longest gap during a timed call was 1.531 ms. The largest increase over a call's starting footprint was 22.27 MiB with Low Power Mode off and 22.28 MiB with it on. Brief spikes between samples are possible. The kernel lifetime high-water marks included warm-up and reached 67.94 and 67.89 MiB respectively.

The first wired run completed measurement but stopped before saving because the picker opened in iCloud Drive. A separate run navigated to local storage and completed **Share → Save to Files**. The diagnostic build exposed its own Documents folder for readback. Each 1080 × 1350 PNG matched the corresponding shared file byte for byte. Reassembling all three on macOS and comparing against a single reference draw found zero differences across 4,374,000 pixels, including x = 1079, 1080, 2159 and 2160.

The regular Release app then passed all five project UI tests plus a temporary test for dismissing Share and exporting again. The three saved files survived the reinstall unchanged.

### SL-04 export stages

On the same wired iPhone 15 (iOS 18.7.1), a temporary Release build based on `89c5895` repeated the exact crop above. Low Power Mode was off at the start and end of every export. Thermal state was nominal at each finish. Each destination had one warm-up and five timed exports, with 250 ms between calls. The URL series ran first. [All stage timings](Docs/Measurements/SL-04-export-stages.csv) include both warm-ups.

The URL path writes three 1080 × 1350 PNGs directly through Image I/O. Timings cover all three slides. Shares use the sum of each stage's times divided by the sum of total times across the five measured calls. Each median is independent, so medians need not add up to the total.

| Direct file export | Median (ms) | Share |
| --- | ---: | ---: |
| Allocate, draw and snapshot the three tiles | 69.42 | 37.77% |
| Encode PNGs and write via Image I/O | 52.98 | 29.14% |
| Verify all pixels | 58.93 | 32.35% |
| Other work outside these stages | 1.36 | 0.74% |
| **Total** | **183.24** | **100%** |

The total ranged from 178.90 to 184.46 ms. Inside verification, the independent full-canvas draw took 30.23 ms, reading and decoding the PNGs into RGBA took 26.27 ms, and comparing rows took 2.00 ms. The comparison loop accounted for 1.1% of total time on matching images. Faults that require scanning individual columns may cost more.

The second series encoded to mutable data to isolate PNG encoding from the file write. Median encoding was 47.17 ms and the subsequent buffered write was 6.42 ms, without a forced disk flush. Total time was 182.39 ms (171.37–188.23 ms). These measurements describe a different destination. The ranges overlap and give no clear reason to switch to an intermediate buffer.

Monotonic timers excluded gestures, sharing, diagnostic copies and the pauses between runs. Memory sampling was disabled for this experiment. In the CSV, `image_io_finalize_ms` is part of `image_io_ms`, and `verify_*` components are part of `verify_ms`. For URL destinations, Image I/O handles the write internally and `separate_write_ms` is zero.

All 12 exports passed full verification. Both final sets matched the earlier Save to Files output byte for byte. A separate macOS draw found zero differences across 4,374,000 pixels in each set, including both sides of both cuts. After reinstalling the regular Release build, the export-after-pinch UI test passed on the phone.

### SL-04 single canvas comparison

One temporary Release build (Xcode 16.2, iPhone 15, iOS 18.7.1) included the three separate tile draws from `89c5895` and the new single draw with `CGImage.cropping(to:)`. Both used the same independent verifier. The four fresh app launches ran in order **separate, sliced, sliced, separate**. Each repeated the pinch and 102 px shift above with identical scale and origin, then ran one warm-up and five timed exports with 250 ms pauses. Low Power Mode was off and thermal state was nominal at the start and end of each export.

| Three PNGs including verification | Separate draws | Single canvas |
| --- | ---: | ---: |
| Median over 10 timed exports | 180.65 ms | 176.75 ms |
| Range | 171.00–187.76 ms | 170.48–181.38 ms |
| Highest sampled process footprint | 68.23 MiB | 68.17 MiB |
| Largest increase from a call's starting footprint | 22.31 MiB | 22.28 MiB |
| Kernel lifetime peak including warm-up | 68.23 MiB | 68.28 MiB |

The [individual runs](Docs/Measurements/SL-04-render-comparison.csv) exclude gestures, sharing and diagnostic copies from the timer. Physical footprint sampling targeted 1 ms. The longest gap in a timed call was 1.75 ms, so shorter spikes could be missed. The median fell by 3.89 ms (2.16%, calculated before rounding). The ranges overlap and peak memory was similar. This is one synthetic image and crop.

A [separate timing pass](Docs/Measurements/SL-04-render-stages.csv) disabled footprint sampling and ran one warm-up and five measured exports per variant, separate draws first. Median rendering including bitmap creation and snapshotting took 70.35 ms for separate tiles and 71.31 ms for the canvas. Creating the three crops took 0.003 ms combined. Image I/O encoding and writing took 54.10 and 46.29 ms respectively. Verification took 58.84 and 59.14 ms. These intervals describe API calls, including any work deferred until encoding. This pass showed no reduction in render time.

All 24 comparison exports and 12 stage exports passed the independent pixel check. The final PNGs from each launch matched the earlier Save to Files set byte for byte. A separate macOS check of each of the four comparison sets found zero different pixels out of 4,374,000, including both sides of both cuts.

### SL-05 photo import

On a physical iPhone 15 (iOS 18.7.1), a temporary Xcode 16.2 Release build ran the import and verified export code from the working tree based on `89c5895`. Both JPEGs came from Wikimedia Commons, unchanged and licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). The 12 MP input was [IPhone 13 iPhone 4s frontside by CGBR](https://commons.wikimedia.org/wiki/File:IPhone_13_iPhone_4s_frontside.jpg). The 48 MP input was [Dolomiti landscape by Turcito11](https://commons.wikimedia.org/wiki/File:Dolomiti_landscape.jpg). No personal photos are included in the measurements or repository.

| Input | Import peak | Largest import increase | After import, median | Verified export peak | Largest export increase |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4032 × 3024 | 182.06 MiB | 104.77 MiB | 60.72 MiB | 153.86 MiB | 93.09 MiB |
| 8064 × 6048 | 198.31 MiB | 120.45 MiB | 61.11 MiB | 169.49 MiB | 108.52 MiB |

Each image started in a fresh process. One warm-up preceded five timed import/export cycles. Each cycle replaced the sample, displayed a 2048 × 1536 preview, exported the centered Fill crop with origin (0, −540) and returned to the sample. The device reported nominal thermal state and Low Power Mode off throughout the sampled boundaries. All three PNGs passed the independent full-canvas check on each run.

The [measurement CSV](Docs/Measurements/SL-05-iPhone15.csv) includes warm-ups. Peaks are the highest sampled process physical footprint in the five measured calls. Increases use each call's own starting footprint. The sampler targeted 1 ms intervals. The largest gap on the final path was 1.48 ms. Kernel lifetime peaks including warm-up were 182.59 MiB and 198.38 MiB. Import sampling began at the local file copy and continued for 300 ms after the editor installed the preview. The import timer excludes this settling period. System picker presentation, iCloud transfer and sharing are outside the measurement. Median local import times were 127.75 and 243.24 ms, with verified export times of 383.94 and 541.88 ms.

An initial experiment requested a full-size transformed thumbnail for export. With the 48 MP input the export peak reached 805.42 MiB. The final path opens the original with Image I/O caching disabled and applies orientation in the bitmap context. The median footprint after export fell from 246.89 to 61.03 MiB. The two versions use identical preview decoding. Their repeated import peaks also reflect what remained allocated after the previous export.

The regular build passed 36 macOS tests, 50 package tests and 6 UI tests on iPhone 16 Simulator (iOS 18.2), and 5 UI tests on iPhone 15. A separate temporary simulator test selected both JPEGs and the calibration PNG through PhotosPicker, checked their upright dimensions, zoomed, exported, discarded the verified files and restored the sample. The hardware benchmark fed the same two local JPEGs directly to the importer.

On macOS and iOS Simulator, the eight EXIF transforms matched Image I/O pixel for pixel at native size. For EXIF 5 and 8, scaling a 96 × 64 JPEG by 50.625× before or after orientation produced 1,452 different pixels with high-quality interpolation on macOS. The largest channel difference was 1/255 and nearest-neighbor sampling produced zero differences. The PNG verifier still requires exact equality between the saved pixels and the separate reference draw. Portrait HEIC is covered by a generated test fixture. Hardware measurements cover two landscape JPEGs only. Next, profile a portrait HEIC capture and an iCloud transfer separately.

### SL-05 portrait HEIC and JPEG

A physical iPhone 15 (iOS 18.7.1, Xcode 16.2, Release) ran two pairs of 48 MP controls. The source was [Kent Wang's Gothic gallery and inner courtyard of Palau de la Generalitat 04](https://commons.wikimedia.org/wiki/File:Gothic_gallery_and_inner_courtyard_of_Palau_de_la_Generalitat_04.jpg), licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Image I/O encoded the same decoded 6048 × 8064 sRGB photograph as JPEG and HEIC at quality 0.90. The first pair stores an unscaled sideways raster with orientation 6. The second stores the portrait upright with orientation 1. These are controlled re-encodes of a JPEG. The quality setting does not guarantee equal visual quality across codecs.

| Orientation | Input | Import median | Import peak | Export median | Export peak | Largest export increase |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 6 · clockwise | HEIC | 115.29 ms | 134.64 MiB | 894.40 ms | 472.14 MiB | 366.30 MiB |
| 6 · clockwise | JPEG | 175.83 ms | 218.80 MiB | 840.66 ms | 469.34 MiB | 372.41 MiB |
| 1 · upright | HEIC | 120.02 ms | 99.11 MiB | 698.25 ms | 439.95 MiB | 369.53 MiB |
| 1 · upright | JPEG | 169.91 ms | 182.13 MiB | 608.50 ms | 432.66 MiB | 372.45 MiB |

[Per-run measurements](Docs/Measurements/SL-05-portrait-48MP.csv) include one warm-up and five measured cycles per fresh launch. Each pair ran JPEG, HEIC, HEIC, JPEG, giving ten timed cycles per row. The first pair ran before the upright pair. Each cycle started from the sample, imported the local file at centered Fill, then exported three 1080 × 1350 PNGs with full verification. The import timer stops after installing the preview. Sampling continues another 300 ms for display. The system picker, iCloud transfer, diagnostic copies and sharing are outside these timings. Low Power Mode was off and the reported thermal state was nominal at the start and end of every cycle.

Peaks are the highest sampled process physical footprint during each phase. Increases use the starting footprint of that specific call. Sampling targeted 1 ms. The longest gaps were 2.21 ms for orientation 6 and 9.02 ms for orientation 1. Brief spikes can be missed. One orientation 6 HEIC import took 357.62 ms, so the lower median did not hold for every import.

All 48 exports passed the exact comparison against a separate draw of their own source. All runs produced a 6048 × 8064 upright source, a 1536 × 2048 preview and a centered crop at scale 3240/6048, origin (0, −1485). An independent macOS check compared the last preview, assembled slides and each slide position for each format and orientation with the original upright photo. On reduced RGB grids the upright placement had the lowest mean absolute error among all eight rotations and reflections in all 20 checks. This checks content orientation separately from PNG fidelity.

For orientation 6, HEIC imported 34.4% faster by median and took 6.4% longer to export than JPEG. The two export peaks differed by 2.80 MiB. With upright storage, both formats exported faster but the largest increases remained near 370 MiB. The next experiment should measure source decoding, the export draw and the independent reference draw separately before changing verification. Native camera HEIC, HDR and other subjects remain unmeasured.

## SL-07 · Simulator face protection

On iPhone 16 Simulator (iOS 18.2, Debug), a temporary XCUITest imported the 512 × 512 [NASA astronaut portrait from scikit-image](https://scikit-image.org/docs/stable/api/skimage.data.html#skimage.data.astronaut) through PhotosPicker. The simulator initially failed to create a Vision inference context. Explicit CPU selection on Simulator enabled the real face request. Physical hardware keeps automatic device selection.

Vision returned one face. Centered Fill cropped its upper edge. Dragging down to the top of the source brought the box into view but left no horizontal room. A centered outward pinch produced a 168 px rightward suggestion in this run. Preview moved the document origin from approximately (−456, −190) to (−288, −190). Apply cleared both cuts, the three PNGs passed verification, and Undo restored the previous crop. The face box cleared the cut while some hair remained on the adjacent slide.

Turning face protection off preserved a manual mark. Returning to the sample and then importing the 8064 × 6048 landscape from SL-05 showed no old boxes and no detected faces. The temporary test requires a seeded photo library. Permanent tests use controlled rectangles, delayed results and a blank image. The hardware checks below use local files.

## SL-07 · Face protection on iPhone 15

On 23 December 2026, an iPhone 15 running iOS 18.7.1 passed all 6 applicable Release UI tests and 60 Debug unit tests. The unit tests used an app-hosted copy of the package tests. The picker cancellation UI test runs only on Simulator. Separately, 40 Release package tests passed on macOS.

Temporary Release builds made with Xcode 16.2 ran the editor with three public photos. Vision used automatic compute device selection and `VNDetectFaceRectanglesRequest` revision 3 on the upright preview. Each series launched the app in the order solo, portrait, crew, crew, portrait, solo. Each launch imported its photo six times, returning to the sample between imports. The first call is the first request in that process. System caches may persist across launches.

### Isolated Vision requests

The [36 detector samples](Docs/Measurements/SL-07-Vision-iPhone15.csv) from 23 December exclude a 400 ms pause to let the preview settle. The timer covers request setup through extraction of normalized boxes. The CSV also records `VNImageRequestHandler.perform` separately. Each row below gives both first calls in launch order, the median of ten repeats and the largest sampled app footprint over all twelve requests. Increases are the largest differences from each request's own starting footprint.

| Input and original size | Preview | Faces | First calls (ms) | Repeat median (ms) | Peak (MiB) | Max increase, first / repeat (MiB) |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| [Solo, NASA via scikit-image](https://scikit-image.org/docs/stable/api/skimage.data.html#skimage.data.astronaut) · 512 × 512 PNG | 512 × 512 | 1 | 179.81 / 95.34 | 18.01 | 36.86 | 12.81 / 2.86 |
| [Portrait, NASA / Josh Valcarcel](https://commons.wikimedia.org/wiki/File:Jessica_Meir_official_portrait_in_an_EMU.jpg) · 6876 × 8595 JPEG | 1639 × 2048 | 1 | 112.67 / 111.77 | 32.13 | 92.70 | 43.30 / 33.48 |
| [NASA Crew-4](https://commons.wikimedia.org/wiki/File:SpaceX_Crew-4_Official_Portrait.jpg) · 6000 × 4800 JPEG | 2048 × 1638 | 4 | 112.85 / 114.26 | 41.92 | 91.41 | 43.44 / 33.45 |

The sampler read app process `phys_footprint` about every millisecond. The longest gap was 2.68 ms. A short spike can fall between samples. The footprint includes the editor and the preview. The process lifetime peak in the CSV can also include earlier work. Low Power Mode was off and thermal state was nominal at both ends of every request. Other system activity was present.

These measurements exclude local file import, preview decoding, applying the boxes to editor state and displaying the next frame. A separate import-to-editor test passed on 23 December, but its timing reports were unavailable when the device reconnected. The 25 December retry stopped before the first import when iOS cancelled UI test authentication and the phone locked.

### Editing checks

All 36 isolated requests returned the expected face count. The group photo showed four boxes. Centered Fill cropped the face in the large portrait and the editor requested reframing. On the small portrait, dragging to the top revealed the face but left no room for a horizontal shift. After a pinch the editor suggested moving 164 px right. Preview disabled export. Apply moved the origin from (−456, −190) to (−292, −190) and cleared both seams. All three PNGs passed verification and Undo restored the prior crop.

Keep detection off the gesture path and reuse the boxes while reframing. These three photos cannot establish recall or isolate the cost per additional face.

## SL-07 · Group photo preview comparison

On 25 December 2026, a temporary Release build decoded the same four JPEGs with long-edge limits of 1024 and 2048 px. The working app retains its 2048 px limit. The [reference points](Docs/Measurements/SL-07-Preview-References.csv) mark 205 visible face centers by hand before the first scan. Coordinates use an upright image scaled to 1024 px wide with a top-left origin. A hit requires a detected box to contain a reference center. One-to-one matching limits each box and each point to one hit.

### Simulator control

On iPhone 16 Simulator running iOS 18.2, Vision revision 3 used CPU inference. All [48 control scans](Docs/Measurements/SL-07-Preview-Simulator.csv) completed. Six imports per photo and size returned the same matched IDs each time. Counts below are per photo. Repeating an input does not add new faces to the sample.

| Original JPEG | Marked centers | Matched at 1024 | Matched at 2048 | Centered Fill at both sizes |
| --- | ---: | ---: | ---: | --- |
| [NASA Crew-4](https://commons.wikimedia.org/wiki/File:SpaceX_Crew-4_Official_Portrait.jpg) · 6000 × 4800 | 4 | 4 | 4 | Both cuts clear |
| [NASA astronaut class of 1996](https://commons.wikimedia.org/wiki/File:Nasa_astronaut_class_of_1996.jpg) · 7918 × 5376 | 44 | 6 | 6 | Both cuts clear |
| [Rome summit, US Executive Office of the President](https://commons.wikimedia.org/wiki/File:Family_photo_of_the_2021_G-20_Rome_Summit.jpg) · 3000 × 2000 | 36 | 0 | 0 | No automatic protection |
| [Mars Helicopter Team, NASA/JPL-Caltech](https://commons.wikimedia.org/wiki/File:Mars_Helicopter_Team_%282018%29.jpg) · 7164 × 4745 | 121 | 0 | 0 | No automatic protection |

At centered Fill, two Rome centers and five Mars centers fell within 12 document pixels of a seam. For example, Rome point 23 projected to x = 2162.6, just 2.6 px from the second cut. Both sizes missed all seven on Simulator. Manual protection remains useful for group photos. These controls include differences in pose and occlusion, so size alone cannot explain a miss.

### Physical comparison on iPhone 15

On 25 December 2026, the iPhone 15 running iOS 18.7.1 completed [96 scans](Docs/Measurements/SL-07-Preview-iPhone15.csv) in a temporary Release build from Xcode 16.2. Vision revision 3 selected the compute device. Each launch imported one photo six times at one size, returning to the calibration sample between imports. Reversing the first eight launches gave two first calls and ten repeats per photo and size. The earlier interrupted probe launch produced no complete report and is excluded.

| Photo | Matched at 1024 / 2048 | Repeat median, ms at 1024 / 2048 | Peak during Vision, MiB at 1024 / 2048 |
| --- | ---: | ---: | ---: |
| Crew-4 | 4 / 4 of 4 | 36.41 / 44.06 | 38.70 / 85.13 |
| Astronaut class | 7 / 6 of 44 | 45.31 / 47.63 | 40.28 / 76.86 |
| Rome summit | 0 / 0 of 36 | 21.60 / 29.00 | 39.72 / 75.97 |
| Mars team | 0 / 0 of 121 | 21.66 / 29.02 | 50.47 / 88.66 |

| Across all four photos | 1024 px | 2048 px |
| --- | ---: | ---: |
| First request per process, median of 8 | 107.88 ms | 110.00 ms |
| Repeat requests, median of 40 | 25.75 ms | 33.96 ms |
| Largest app footprint during Vision | 50.47 MiB | 88.66 MiB |
| Largest increase from the start of a request | 17.67 MiB | 44.09 MiB |
| Largest app footprint from import through detection | 80.41 MiB | 160.55 MiB |

The detector timer covers request setup through extraction of normalized boxes. A 400 ms settling interval precedes the request. The wider memory window starts with a local file import and includes the pause and 300 ms after the editor receives the results. The picker, cloud transfer and export are outside this window. The app sampled its own physical footprint every millisecond. The longest gaps were 3.17 ms during Vision and 6.88 ms overall. Short spikes can be missed. Low Power Mode was off and thermal state was nominal at both ends of every run. The slowest first call took 284.84 ms on Crew-4 at 2048 px.

Each photo and size produced the same matched IDs on all twelve imports. The only difference was point 10 in the astronaut class, detected at 1024 px alone. Both sizes missed all seven centers inside the seam margins on the two densest photos. On the class photo, centered Fill placed the second cut through the face at point 30. Its center projected to x = 2142.1, outside the 12 px margin, but the face extended across x = 2160. The editor reported “Both cuts clear” for the detected boxes at both sizes. A center count alone understates this risk.

The smaller preview reduced the pooled repeat median by 24.2% in this sample. The first request after launch improved by only 2.12 ms by median. These runs changed the shared preview used by the editor and Vision together. They do not measure the cost of retaining a 2048 px editing image alongside a second 1024 px detector input. Keep the editing preview unchanged for now. For automatic protection, the next useful check is whether overlapping crops around each cut recover the missed faces without duplicating boxes or changing intentional splits.

## SL-07 · Detection around the cuts on iPhone 15

On 25 December 2026, a temporary Release build ran [144 scans](Docs/Measurements/SL-07-Seam-Scan-iPhone15.csv) on the same iPhone 15 with iOS 18.7.1 and Xcode 16.2. All modes used the same four JPEGs, a 2048 px oriented preview, centered Fill and Vision revision 3 with automatic compute device selection. This run measured the existing full-preview path again. Its matched IDs agreed with the previous 2048 px series.

The local pass crops three overlapping squares from the preview for each cut. Each square spans 576 × 576 document pixels. Their centers are at document y = 225, 675 and 1125. The six requests run sequentially. Local boxes must have centers within 180 document pixels of the cut and inside the canvas vertically. Boxes with intersection over union of at least 0.35 against a retained box are discarded. The combined pass retains full-preview boxes first.

| Mode | Matched centers out of 205 | Flagged near a cut out of 7 | First median (ms) | Repeat median (ms) | App peak during detection (MiB) | Max increase (MiB) | Import through detection peak (MiB) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Full preview | 10 | 0 | 109.79 | 37.94 | 88.56 | 44.08 | 160.64 |
| Cuts only | 50 | 7 | 144.81 | 115.09 | 69.31 | 19.55 | 160.59 |
| Full + cuts | 60 | 7 | 150.30 | 126.89 | 88.91 | 44.11 | 160.77 |

The order rotated by photo and reversed in the second half. Each mode had eight fresh launches with six imports each. The first median uses the first scan in each process (8 samples). The repeat median uses the remaining 40 scans. The detector timer includes all requests, crop creation, coordinate conversion for local boxes and merging. Memory is the app's sampled physical footprint. The longer window includes local file import, a 400 ms pause before scanning and 300 ms after the editor callback. The longest sample gaps were 2.67 ms during detection and 6.78 ms overall. Short spikes can be missed. Low Power Mode was off and thermal state was nominal at both ends of each run.

| Photo | Matched centers, full / cuts / combined | Repeat medians in ms, full / cuts / combined | Centered Fill, full → combined |
| --- | --- | --- | --- |
| Crew-4 | 4 / 0 / 4 of 4 | 45.16 / 88.12 / 103.58 | Both cuts clear → Both cuts clear |
| Astronaut class | 6 / 11 / 17 of 44 | 48.16 / 113.92 / 128.80 | Both cuts clear → No safe shift |
| Rome summit | 0 / 9 / 9 of 36 | 28.94 / 117.18 / 125.43 | No face boxes → No safe shift |
| Mars team | 0 / 30 / 30 of 121 | 29.63 / 179.80 / 188.90 | No face boxes → No safe shift |

The [per-face results](Docs/Measurements/SL-07-Seam-Scan-faces.csv) use the original 205 marked centers. The same IDs matched on all twelve imports per photo and mode. Every retained box matched one distinct center. The combined detector kept all ten global matches and added fifty. The cuts-only mode left all four Crew-4 faces outside its accepted bands. The seven near-cut centers are those within 12 document pixels of a cut at centered Fill. Both local modes flagged all seven. The editor evaluates whole boxes, so it also flagged eight additional faces, including point 30 in the astronaut class. The full scan missed this split on every run.

The combined approach corrected the false clear state on the astronaut class. At centered Fill the photo has no horizontal slack, so the editor correctly reports no safe shift. The results cover four photos and a single framing. Repeated imports test consistency. They cannot establish general recall, especially for profiles, occlusions and smaller faces. The combined detector still missed 145 of the 205 marked centers across the full images.

Keep the full-preview pass for coverage away from the current cuts. Prototype the local pass after framing settles, off the gesture path. When a new framing supersedes a scan, discard stale boxes and preserve manual marks and intentional splits. The next check should measure time to a correct warning after pan and pinch, including a rapid second edit. The experiment left the regular app detector unchanged.

## SL-07 · Combined detection in the editor

The editor now reuses one full-preview request per import, including when the first gesture starts before that request finishes. The six cut windows follow the accepted crop. While a pan or pinch is active, the existing outlines follow the photo. The editor waits for both recognizers to finish before checking a changed crop. Superseded results cannot replace a newer set of boxes. An incomplete check keeps the available full-preview boxes and avoids reporting a clear result.

On 26 December 2026, Xcode 16.2 ran the package tests on an iPhone 16 simulator with iOS 18.2 (66 passed). The macOS Release run passed 46 tests. A temporary Release build on the simulator passed the seven existing UI tests and one additional XCUITest with the astronaut class photo. A native pinch and drag changed the framing. Undo restored the zoomed crop. Reset restored the initial 17 face boxes and the warning “No safe shift. Try zooming in.” The test also toggled face protection, verified three exported PNGs and returned to the calibration sample.

On the regular Release build, `testClosingPhotoPickerPreservesCurrentCrop` failed once before opening the picker. Its initial pinch left the scale at 1.00×. A full rerun without changes passed all seven UI tests, including closing the panel after scrolling. The cause of the missed pinch remains unconfirmed.

A separate instrumented run drove the editor's gesture callbacks on the same simulator. Across four local JPEGs the editor started four full scans and 28 cut passes, including superseded passes. No new pass started when pinch ended with pan still active. On each photo the test waited 20 ms before a second edit. The boxes and advice for the final edit were unchanged 170 ms after completion. Manual marks survived the edits, the protection toggle, Undo and Reset. Export remained enabled on each settled crop.

At centered Fill the simulator matched 17 marked centers on the astronaut class, 9 on Rome, 31 on Mars and 4 on Crew-4. The box containing point 30 on the class photo spans x ≈ 2084–2186 px, crossing the second cut at 2160 px. The simulator uses CPU inference. Its Mars count differs by one from the earlier iPhone experiment. The previous device timing and memory figures describe the fixed-crop experiment only.

### Integrated editor on iPhone 15

On 27 December 2026, a wired iPhone 15 running iOS 18.7.1 completed [28 editor states](Docs/Measurements/SL-07-Integrated-iPhone15.csv) in an instrumented Release build from Xcode 16.2. Four local JPEGs produced four full-preview scans. The editor started 28 cut passes including superseded work. No cut pass began while pan was still active after pinch ended. After two edits 20 ms apart, the last crop, boxes and advice were unchanged at a second check 170 ms after completion. Each manual mark survived the protection toggle, Undo and Reset.

At centered Fill, the matched IDs agreed with all twelve earlier combined scans per photo. The editor matched 17 centers in the astronaut class, 9 in Rome, 30 in Mars and 4 in Crew-4. It flagged all seven marked centers within 12 px of a cut. In the class photo, the box at point 30 also crossed the second cut (x ≈ 2083–2186 px). Fill left no horizontal room, so the editor warned that no safe shift was available.

| Last input | Median time to updated advice (ms) | Range (ms) |
| --- | ---: | ---: |
| Pinch with overlapping pan | 35.79 | 24.91–58.32 |
| Pan | 31.88 | 23.55–59.80 |
| Second rapid edit | 38.64 | 22.77–70.74 |

The timer ran from the final gesture callback through the editor's update of the advice label. Each row covers one observation per photo. The measurement excludes touch recognition and display presentation. The CSV counts starts cumulatively. Fill includes local import, and the settled check starts no new work. Undo and Reset measure from the render request. This run did not measure memory.

A separate XCUITest on the same iPhone passed with the astronaut class photo. Native pinch and drag changed the face count from 17 to 14 to 16. Undo restored the zoomed crop and 14 boxes. Reset brought back 17 and the original warning. The test toggled face protection, waited for “3 PNGs verified”, discarded the files and returned to the sample. This run used a temporary build with a bundled photo. It excluded PhotosPicker and sharing. The regular signed Release build was reinstalled and launched afterward.

## Decision log

For each change, record the hypothesis, evidence, trade-off, decision and next test. Mention any remaining limits, including color handling, rotations, input size and device coverage.

## Starter verification record

An independent script checked the calibration files before packaging. Reassembled pixels matched the original. Replacing slide 1 changed 1,350 pixels at column 1079. Swapping slides 2 and 3 changed 224,326 pixels. The script rejected a missing slide. A separate exhaustive integer search confirmed 12 expected JSON shifts.

The authoring environment had neither Swift nor Xcode. These are fixture checks only. Keep all Swift, simulator, device and performance results pending until measured.

| Device / OS / build | Layout direction and text size | Close after scrolling | Last action | VoiceOver | Notes |
| --- | --- | --- | --- | --- | --- |
| Pending | Default | — | — | — | — |
| Pending | RTL, accessibility text size | — | — | — | — |
