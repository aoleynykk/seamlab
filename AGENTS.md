# SeamLab

SeamLab is an independent iOS experiment in accurate carousel editing and export. Start by inspecting the current repository, the active task and any existing tests. Read EVIDENCE.md for recorded observations. Preserve unrelated changes.

## Working together

- Apply requested changes directly to this project, including relevant tests. Keep the diff focused so the developer can review it independently. Preserve existing edits and leave commits and pushes to the developer unless requested.
- For visual editor features, keep a small interactive HTML example under Docs/Demos and link it from Docs/Demos/index.html. These examples are part of the presentation. Reuse project fixtures, show a useful edge case and keep the examples usable offline.
- In mentor mode, give one example, a testable task and one hint at a time. Leave implementation to the developer until asked.
- In implementation mode, make the smallest working change for the requested scenario. Add or update the relevant tests. Explain the trade-off behind important choices.
- In review mode, lead with reproducible defects, locations, impact and one test per finding. Keep proposed changes separate from observations.
- Discuss the work in Ukrainian by default. Use English for Swift names, test cases, UI and public documentation.

## Scope and technical decisions

- Initial flow: one image across three portrait slides. Offer a reversible horizontal shift if a seam cuts through a protected region. Keep multi-layer editing, rotation and video outside the first milestone.
- Start with pure Swift and the shift-cases.json fixtures. Check every region against both seams, keep full canvas coverage and return no suggestion when infeasible. Offer a preview, Apply, Ignore and Undo. Respect intentional splits.
- Keep detection separate from geometry. Use manually marked regions first. Add Vision later, once per oriented source image. Cache results, discard stale responses and transform the cached boxes when the user moves the photo.
- Use Swift, UIKit and Core Animation for interaction. Prefer Core Graphics for the initial lossless export, Image I/O for thumbnail decoding and XCTest for deterministic checks. Add other frameworks only for a stated need.
- Keep source image pixels, document coordinates, viewport points and output pixels explicit. Define the origin, axis direction and transform order. Keep viewport zoom and pan out of export geometry.
- Use a shared immutable scene snapshot for rendering. Preserve fractional values until rasterization. Define shared integer slice boundaries once. Use half-open intervals and the same global transform on all tiles.
- A preview can use a reduced image. Export from the original. Keep UIKit work on the main actor and heavy image processing off it. Keep the UI responsive and handle cancellation.
- Report a possible gap only when coverage is expected. White content and intentional margins are valid. Keep manual changes reversible.
- Use original or appropriately licensed media in demonstrations. Clearly distinguish synthetic faults from observed behavior in other products.

## Verification

- For export tests, decode the PNG fixtures per Samples/Fixtures/README.md into a common pixel format. Compare the full image and report the affected columns. Preserve the supplied reference files.
- Compare transformed tiles with an independent full-canvas reference for small test scenes. Test viewport invariance, orientation, touch cancellation and snapping at different viewport scales as features land.
- On a Mac, discover the real Xcode project, scheme and available destinations before running tests. Use xcodebuild -list and xcodebuild -showdestinations with the appropriate project or workspace and scheme. For a compatible Swift package use swift test.
- Report commands run, failing cases and missing verification. Record physical-device performance separately from simulator testing. Never infer a benchmark from code inspection.
- When asked to record progress, update EVIDENCE.md with the device, build, input, measured results, remaining risks and next experiment. Keep private recruiting notes outside the public repository.

## Current milestone

The calibration demo uses the package in this directory. Keep the primary inspection workflow and reliable panel dismissal usable independently of optional shift suggestions. Start with the viewport transform described in README.md. Treat the demo inputs as synthetic fixtures. Keep the close control outside the scrolling strip. Verify both layout hit testing and an actual UI tap after scrolling.
