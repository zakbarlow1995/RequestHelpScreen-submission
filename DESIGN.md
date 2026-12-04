# Design notes

## Architecture

```mermaid
flowchart TB
    subgraph App["SwiftUI demo app"]
        Demo[DemoView] --> Model[AppModel]
        Model --> Store[ConfigStore]
        Model --> Deps[AppDependencies]
        Demo --> Help[HelpView]
        Help --> Screen[HelpScreenModel]
        Screen --> Executor[HelpActionExecutor]
        Executor --> Launch[AppLaunching]
        Executor --> Open[URLOpening]
        Screen --> Guard[TapGuard]
        Screen --> Log[HelpEventLog]
    end

    subgraph Data["RequestHelpData"]
        Mock[MockConfigService]
        Defaults[UserDefaultsConfigPersistence]
    end

    subgraph Core["RequestHelpCore (Foundation only)"]
        Repo[ConfigRepository]
        Decoder[HelpConfigDecoder]
        Rules[HelpAction + InstallCoordinator]
    end

    Deps --> Mock
    Store --> Repo
    Repo --> Decoder
    Repo --> Defaults
    Repo --> Log
    Executor --> Rules
    Mock --> Repo
```

## Ordering and concurrency

- **One serialisation point.** `ConfigRepository` is an actor and is the only type that fetches, validates, versions, persists and swaps the config. Refresh callers can start at any time; Swift actors are reentrant, so awaiting the service does not block another refresh.
- **Fetch first, decide later.** Each `refresh()` awaits its own response, then re-enters the actor and compares the candidate's `version` against the latest committed config. Only a strictly newer version is applied. An equal or older version is ignored and logged as `ignoredAsOlder`, even if it was requested later and finishes last.
- **The commit block has no suspension point.** Version check → persist → swap → log runs without an `await`, so two refreshes cannot interleave between the check and the assignment. This is what stops a slow older response from overwriting a newer one.
- **Invalid input never becomes state.** Malformed or invalid JSON is rejected before the version check, and a failed save is rejected after it. In both cases the in-memory config and the persisted last-good config stay unchanged. The repository logs a rejection reason (`invalidConfig`, `serviceUnavailable`, `saveFailed`, `cancelled`) instead of falling back to defaults.
- **Bootstrap order.** At launch the app shows the bundled config immediately, unless a saved config exists and still validates. The saved config wins over the bundled one, but never over a newer one fetched later.
- **Launch vs demo.** A normal launch starts a background refresh and keeps the bundled/saved config. Only an explicit `-demoCase` (or a case tap) resets the baseline and delivers a scripted config through the service.
- **Overlap in the UI.** Pull to refresh, the Refresh button and foreground activation all start independent `Task`s. `ConfigStore` counts active refreshes only to drive the spinner; correctness does not depend on the UI preventing overlap.

## Preventing a live config change

- `DemoView` navigates with a typed `AppRoute.help(HelpScreenSnapshot)`. The route stores the exact config and simulation values captured when the user tapped Open Request help, so the "new config on next open" rule is visible in the navigation code.
- `HelpScreenModel` snapshots the localised `HelpScreenContent` once, in `init`. `HelpView` owns that model in `@State` and has no observation of `ConfigStore.latest`.
- A refresh that completes while the screen is open cannot re-render its title, labels, action or install state. The new config is used the next time the screen is opened.
- The install sheet reads the same captured content, so the prompt cannot change mid-flow either.

## Tap guard location

- The guard is `TapGuard`, an actor in `RequestHelpCore`, owned by `HelpScreenModel` — one instance per action entry point, per Request help presentation. It is not global, so reopening the screen starts fresh guards.
- Buttons call `primaryButtonTapped()` / `installButtonTapped()`, which start a task that must win `actionTapGuard.begin()` or `installTapGuard.begin()` before doing any work. Immediately repeated taps are rejected, and each guard keeps a short cooldown after a fast action (so a rapid double tap cannot open a sheet and then start a second action).
- The install button has its own guard because the primary action's cooldown must not swallow the tap the user makes next to install. Both guards live in the presentation model, not in the views, so the same rule applies to every action.
- The intent methods return their `Task`, so app-layer tests can await completion instead of sleeping. `TapGuard` also accepts an injectable clock, while production uses the system clock.
- A rejected tap is recorded as `tapIgnored` in the event log. The guard is released with `end()` when the action finishes, and the cooldown covers the gap where a system sheet is opening.

## Module split

- **`RequestHelpCore`** (Foundation only): config model, lenient validated decoder, language resolution and fallback, action/screen-state selection, `ConfigRepository` ordering, `TapGuard`, install URL rules and the event log. Everything here is unit-testable without a UI.
- **`RequestHelpData`**: `MockConfigService`, `UserDefaultsConfigPersistence`, in-memory persistence and the bootstrap helper. It depends on Core, never the reverse. `MockConfigService` accepts an `AsyncSleeper`, so scripted delays can be made immediate in tests.
- **App target**: SwiftUI views plus small app-layer components. `AppDependencies` assembles the service, persistence, log and platform adapters; `AppBootstrap` loads the bundled config and returns a startup-failure state instead of crashing; `AppLifecycle` owns launch/scene transitions; `ConfigStore` owns the last-good config; `DemoSettings` and `DemoCatalog` own demo-only state. `HelpScreenModel` owns presentation state and tap guards, while `HelpActionExecutor` owns URL/app/store side effects.
- **Platform adapters**: `URLOpening`, `AppLaunching`, `ConfigService` and `ConfigPersistence` keep UIKit/StoreKit/SafariServices out of the domain. The domain does not know the screen exists.
- **Future changes.** A real backend is a new `ConfigService` implementation. A different storage system is a new `ConfigPersistence`. New localisable labels belong in `HelpConfig.requiredStringKeys` plus `HelpStrings`; new actions belong in `HelpAction`, the executor switch and the outcome mapping in `HelpScreenModel`. Moving the tap guard or event log to another scope is a constructor change, not a view rewrite. Keeping the package UI-free also means the same rules can back a UIKit, AppKit or server-side screen.

## Config validation and defaults

- `HelpConfigDecoder.decode(_:)` is the only public way to create a `HelpConfig`. The memberwise initialiser is internal, so callers cannot bypass validation and hand the UI a config with a missing label.
- Decoding uses `JSONSerialization` so unknown fields are ignored and type mismatches on optional fields degrade to "missing" rather than failing the whole document.
- Blank strings and the literal `"null"` are missing. Required labels are the ten keys the UI can display; they must all exist in `defaultLanguage`, and the default language must itself exist in `strings`.
- `appStoreId` accepts digits with an optional `id` prefix; anything else is treated as absent. `helpUrl` must be HTTPS with a host; non-HTTPS values are treated as absent so the action order can fall through to the phone.
- `features.requestHelp` defaults to `true` when absent or invalid. `version` defaults to 0. Missing optional values produce a stable, sensible screen rather than a crash.

## Localisation

- Language tags are canonicalised to lowercase. Resolution tries the device's preferred languages in order: exact tag, then base language (`es-MX` → `es`). If nothing matches, it uses `defaultLanguage`.
- Fallback is per key, not per language: Spanish may omit `installButton`, and only that label comes from English. The UI never renders a raw key or an empty label because the decoder rejects configs where the default language lacks a required key.

## Actions and install flow

- The action order is fixed: first `apps` entry with `isHelpApp == true` and a non-blank bundle ID → HTTPS `helpUrl` → `supportPhone` → none. Once chosen there is no fallback to a later action; if opening the app fails, the install sheet is the only continuation.
- `features.requestHelp == false` short-circuits to the unavailable state with title, message and no button.
- `HelpActionExecutor` performs the side effect and returns an outcome. `HelpScreenModel` is responsible only for mapping that outcome to `presentation` / `installPhase`; it never opens URLs or talks to StoreKit directly.
- Installed-app detection uses a failed `AppLaunching` attempt rather than `canOpenURL`, which is the iOS 27-friendly choice. A failed launch can be transient, so the policy is isolated behind the protocol; the demo's "Partner app installed" toggle supplies the simulator answer.
- Install uses `SKStoreProductViewController` in a sheet when there is a valid `appStoreId`. If the product page fails to load, the coordinator opens the product page externally; without a valid ID it opens the App Store home. The install sheet owns its own dismissal via `@Environment(\.dismiss)`, so the screen model does not duplicate that presentation logic.
- The help page is presented in `SFSafariViewController` inside a sheet, keeping the screen's navigation state intact while the page is open.
- Bundled-config loading is non-fatal: a missing or invalid `BundledConfig.json` shows `StartupErrorView` instead of calling `fatalError`.

## Logging and privacy

- `HelpEventLog` records applied versions, ignored-older versions, rejection reasons and ignored taps. It deliberately stores no URL, phone number, bundle ID or config payload, so the log is safe to surface in diagnostics.
- Refresh outcomes are returned to callers as well as logged, which lets the demo show the latest outcome without parsing logs.
