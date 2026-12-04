# Request help

A white-label "Request help" screen driven entirely by a tenant JSON config, built for the Senior iOS Engineer take-home exercise. The domain logic lives in a standalone Swift package; the SwiftUI app is a demo harness that lets you select each scripted config, refresh it through a mock service, and open the screen.

## Requirements

- Xcode 27.2 (the project was built and tested with the iOS 27.2 simulator)
- iOS 17+ for the `RequestHelpKit` package; the demo app targets iOS 27.2

## Structure

```
RequestHelpScreen/                  SwiftUI demo app
  App/                              launch, dependencies, lifecycle, config store
  Demo/                             demo cases, settings, form sections
  Help/                             screen, model, executor, install sheet
  Platform/                         UIKit, StoreKit and SafariServices adapters
  Resources/                        assets and BundledConfig.json
  Startup/                          non-fatal startup failure screen
Packages/RequestHelpKit/
  Sources/RequestHelpCore/
    Config/                         model, decoder, repository, localisation
    Actions/                        action choice, install rules, tap guard
    Logging/                        privacy-safe event log
    Protocols.swift                 service, persistence and URL-opening seams
  Sources/RequestHelpData/          mock config service, UserDefaults persistence
  Tests/RequestHelpCoreTests/       unit tests
  Tests/RequestHelpDataTests/       integration tests
RequestHelpScreenTests/             app-layer tests split by suite
RequestHelpScreenUITests/           end-to-end UI tests
RequestHelpScreen.xctestplan        shared unit + UI test plan
Scripts/verify.sh                   package tests, app tests and clean build
Makefile                            convenient verification targets
Docs/Screenshots/                   screenshots of the screen states and install sheet
README.md
DESIGN.md
```

`RequestHelpCore` imports only Foundation. `RequestHelpData` imports Foundation and `RequestHelpCore`. Neither imports UIKit, SwiftUI, StoreKit or SafariServices; those adapters exist only in the app target.

## Build and run

```sh
open RequestHelpScreen.xcodeproj
```

Select the **RequestHelpScreen** scheme and an iPhone simulator, then Run. No network access is required.

From the command line:

```sh
xcodebuild -project RequestHelpScreen.xcodeproj \
  -scheme RequestHelpScreen \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  build
```

## Tests

Domain package unit and integration tests:

```sh
cd Packages/RequestHelpKit
swift test
```

App tests and UI tests:

```sh
xcodebuild -project RequestHelpScreen.xcodeproj \
  -scheme RequestHelpScreen \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  test
```

The package tests cover action selection for every branch, config validation and rejection, overlapping refreshes finishing out of order, corrupt refreshes keeping the last good config, language fallback (missing language and missing key), the double-tap guard and the App Store fallback. The integration target exercises bundled load → mock refresh → save → localisation → install fallback together. The UI tests drive the demo screen for the installed, not-installed, feature-off, Spanish and large-text accessibility scenarios.

`RequestHelpScreen.xctestplan` is shared with the scheme, so Xcode and CI run the same unit and UI tests. The pieces are also available individually:

```sh
xcodebuild ... test -only-testing:RequestHelpScreenTests
xcodebuild ... test -only-testing:RequestHelpScreenUITests
```

## Verification

`Scripts/verify.sh` runs the package tests, the Xcode tests and a clean simulator build. It auto-selects a booted iPhone simulator, or the first available one, and accepts an explicit destination:

```sh
Scripts/verify.sh
SIMULATOR_DESTINATION='platform=iOS Simulator,name=iPhone 17' Scripts/verify.sh app-test
```

The `Makefile` exposes the same tasks:

```sh
make verify        # everything
make package-test
make app-test
make build
```

## The demo screen

The demo screen is the harness for the exercise. A normal launch keeps the bundled or last saved config and refreshes in the background; only selecting a case (or passing `-demoCase`) delivers a scripted config.

- **Cases** select a scripted config. Selecting one resets the last-good baseline to the bundled config and delivers the case through the mock service, so every case follows the same refresh rules as a production update.
- **Simulation** controls whether the partner app is considered installed, whether the in-app App Store page fails, and the preferred language (device, English, Spanish or French — French is intentionally absent from the config). The Spanish and French cases select their language automatically; the picker can override it.
- **Open Request help** pushes the real screen through a typed route carrying a config snapshot. A refresh that completes while it is on screen is applied the next time the screen opens.
- **Pull to refresh** and **Refresh now** overlap freely. The status row shows the last refresh outcome and the last good version, and the event log shows applied, ignored-older and rejected refreshes. Log messages never contain a URL, phone number or bundle ID.

Available cases: app installed, app not installed, App Store page fails, install without App Store ID, help page, call support, no action, feature off, Spanish device (install sheet shows Spanish with an English `Install app`), French device, long translations, invalid config, older refresh finishing last, and service error.

Launch arguments make the cases scriptable for tests and demos:

```sh
xcrun simctl launch <device> com.example.requesthelp \
  -demoCase app-installed -language es
```

`-demoCase <id>` selects a case at launch, `-language <tag>` overrides the device language, and `-appStoreFails` forces the store fallback.

## Screenshots

| State | Screenshot |
| --- | --- |
| Partner app available | ![Request help with a partner app](Docs/Screenshots/01-app-installed.png) |
| Help page | ![Request help with a help page](Docs/Screenshots/02-help-page.png) |
| Call support | ![Request help with a phone action](Docs/Screenshots/03-call-support.png) |
| Feature off | ![Help unavailable](Docs/Screenshots/04-unavailable.png) |
| Install sheet | ![Install partner app](Docs/Screenshots/05-install-sheet.png) |

## Mock config service

`MockConfigService` is an actor with a scripted queue of responses. Each response carries raw JSON plus a delay, so overlapping refreshes and out-of-order completions can be reproduced:

```swift
let service = MockConfigService(responses: [
    .data(v8JSON, delay: .seconds(1)),
    .data(v6JSON, delay: .seconds(3)),
])
```

It also supports `.failure(delay:)`, `enqueue(_:)` and `replaceQueue(with:)`. When the queue is empty the last response is served again, which makes pull to refresh behave like a real service returning the current version. Version, delay and failure mode are therefore all settable without touching the screen.

`ConfigRepository` is the only component that talks to a `ConfigService`. To use a real backend, implement `ConfigService.fetchConfigData()` and inject it where the demo currently injects `MockConfigService`.

## URL and app opening

- `URLOpening` opens general URLs. The app uses `SystemURLOpener` (a thin wrapper over `UIApplication.open`); tests and previews use recording fakes, so no external app or network is required.
- `AppLaunching` is a separate protocol for launching the partner app through its `urlScheme`. Keeping it separate makes the "is the app installed?" policy explicit and replaceable. A failed launch on a real device means the app is not installed, which is when the install sheet appears. On the simulator a custom scheme always fails, so the demo's "Partner app installed" toggle supplies the answer instead.
- `HelpActionExecutor` owns those side effects and returns an outcome; `HelpScreenModel` maps the outcome to presentation state. `InstallCoordinator` owns the App Store rules: product page for a valid `appStoreId`, otherwise the store home, and an external product-page/home URL if the in-app `SKStoreProductViewController` fails to load. The demo can force the failure path with the "App Store page fails" toggle or `-appStoreFails`.

## AI tools used

- **OpenCode** (agent/model **Big Pickle**) was used as a pairing tool: exploring the brief, scaffolding the package and app, writing tests, and running builds/tests.
- The **swiftui-expert-skill** installed via `npx skills` was loaded for SwiftUI state, localisation and accessibility guidance.

All code was reviewed and adjusted by hand for the take-home requirements. The PDF brief itself was read by extracting its text with PDFKit, because the agent cannot read PDFs directly.
