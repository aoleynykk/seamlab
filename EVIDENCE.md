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
| Baseline | Pending | Pending | — | — | — | — |
| After one change | Pending | Same as baseline | — | — | — | — |

## Decision log

For each change, record the hypothesis, evidence, trade-off, decision and next test. Mention any remaining limits, including color handling, rotations, input size and device coverage.

## Starter verification record

An independent script checked the calibration files before packaging. Reassembled pixels matched the original. Replacing slide 1 changed 1,350 pixels at column 1079. Swapping slides 2 and 3 changed 224,326 pixels. The script rejected a missing slide. A separate exhaustive integer search confirmed 12 expected JSON shifts.

The authoring environment had neither Swift nor Xcode. These are fixture checks only. Keep all Swift, simulator, device and performance results pending until measured.

| Device / OS / build | Layout direction and text size | Close after scrolling | Last action | VoiceOver | Notes |
| --- | --- | --- | --- | --- | --- |
| Pending | Default | — | — | — | — |
| Pending | RTL, accessibility text size | — | — | — | — |
