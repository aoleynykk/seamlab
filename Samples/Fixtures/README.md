# SeamLab calibration set

These images are synthetic, independent test inputs. They contain no exports from a commercial editor. The colored strips encode the global column position. The circles and curves cross both slide boundaries.

## First test

Decode each PNG in the same RGB color space and byte order, with an origin at the top left. Compare pixel values row by row, accounting for any row padding. PNG file bytes and metadata can differ even when pixels match.

| File | Size | Global x range, zero-based |
| --- | --- | --- |
| panorama.png | 3240 × 1350 | [0, 3240) |
| slide-01.png | 1080 × 1350 | [0, 1080) |
| slide-02.png | 1080 × 1350 | [1080, 2160) |
| slide-03.png | 1080 × 1350 | [2160, 3240) |
| fault-01-right-1px.png | 1080 × 1350 | First slide with the last column replaced by opaque white |

1. Compare slides 01, 02, 03 in that order against the panorama. All 4,374,000 pixels should match.
2. Substitute the fault file for slide 01. Expect exactly 1,350 differing pixels at global x = 1079, for y = 0 through 1349. Count pixels once even if multiple channels differ.
3. Swap slides 02 and 03. The comparison should fail even though the widths still sum to 3240.
4. Add a test for invalid dimensions or missing slides. Reject those inputs explicitly.

The reference is valid for the identity transform. For a crop, scale or rotation, create a reference with the same intended transform. The small reference canvas is a test oracle. A production exporter can draw one tile at a time.

## Manual check

Import panorama.png as one image across three 4:5 pages. Fit the full image without rotation, borders or filters. Inspect the saved files before social network upload. Record original dimensions and codec. At 8× magnification with nearest-neighbor display, check the two ring centers, edge strips and outer edges. A scaled or JPEG export needs a separate, appropriate comparison. A pixel difference alone does not establish a broken seam.

A user can intentionally include a white stripe in an image. Treat it as valid when the reference agrees. When no reference exists, make the inspection visual or use expected coverage from an explicit layout rule.

## Safe shift cases

Use shift-cases.json with a pure Swift function. This is a separate test suite from the pixel comparison. Its manually defined regions stand in for faces or subjects. No detection is required. The PNG chart contains no faces.

- All coordinates use the document's output pixel grid. Intervals are pairs of geometric edges [minX, maxX]. Use the same positive-right horizontal translation d for the photo and every region. Keep both seams fixed.
- The current photo covers [0, canvasWidth] and may extend beyond it. Its final left edge must be at or to the left of zero and the right edge at or to the right of canvasWidth. Assume vertical coverage is already valid. The fixture contains fully visible regions only. They must remain inside the canvas.
- For each region and each seam s, require either maxX + d ≤ s − margin or minX + d ≥ s + margin. Exactly 12 px of clearance is acceptable. The margin applies at internal seams only.
- Choose the feasible integer d with the smallest absolute value. Prefer the negative shift in a tie. Return zero when already safe and nil when there is no legal shift. A null expectedDX represents nil.
- Example: a region from 1040 to 1140 overlaps x = 1080. A shift of +52 places its left edge at 1092. A shift of −72 also works. The first move is smaller. If a second region is [2050, 2120], the +52 move would put it across x = 2160. The best move is now −72.

The PNG panorama fits exactly, so it has no horizontal slack at its original size. To experiment with movement, use a wider photo or increase zoom slightly and mark a region manually. Keep document zoom separate from photo scale.
