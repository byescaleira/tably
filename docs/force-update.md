# Required and recommended update

Tably reads a per-platform version policy from public CloudKit and decides on its own whether it is up to date, whether to recommend updating or whether to block. The admin (`admin/`) edits the policy; the app only reads it. The decisions are in [decisions.md](decisions.md); the manual script is in [validation.md](validation.md#forced-update).

## Rule

An `AppRelease` record per platform (`ios` covers iPhone and iPad, `macos`, `tvos`, `visionos`) with minimum version, minimum build, recommended version and recommended build. The app compares it with its own `CFBundleShortVersionString` and `CFBundleVersion` (`InstalledApp`):

| `UpdateState` | When | What happens |
| --- | --- | --- |
| `required` | installed version < minimum version **or** installed build < minimum build | block screen in place of the whole app |
| `recommended` | not blocked, but version < recommended **or** build < recommended | dismissible notice, once per recommended version (`1.2.0 (80)`) |
| `current` | everything else, including no record for the platform | nothing |

- Versions are compared by number, part by part (`AppVersion`: `1.10.0` > `1.9.2`, `1.0` = `1.0.0`). The app accepts 1 to 3 parts; the admin requires `x.y.z`.
- No free text: title and message are fixed and translated in the catalog, in the 10 languages.
- The app never blocks if it cannot read its own version and build, and treats a recommended below the minimum as equal to the minimum.

## Where it lives

| Target | File | What it does |
| --- | --- | --- |
| `TablyDomain` | `Update/` | `AppVersion` (comparison), `AppRelease` (policy and `state(for:)`), `UpdateState`, `AppPlatform` (`ios`, `macos`, `tvos`, `visionos`, `current`), `InstalledApp` (bundle version and build), `AppReleaseSource` protocol, `AppReleaseStore` and `AppReleaseCache` (cache file) |
| `TablyData` | `Services/CloudKitAppReleaseSource.swift` | reads the record from the public database of the `iCloud.tably` container |
| `FeatureCore` | `Update/AppUpdateModel.swift` | effective state, reads, interval, recommended notice and simulation |
| `FeatureCore` | `Update/UpdateHoldModel.swift` | turns the connections on and off when the block arrives or leaves with the app open |
| `AppShell` | `Update/UpdateRequiredScreen.swift` | block screen with only **Update** until there is user data on the device (user decision on 2026-10-21; **Export Data** comes back in phase 11, with Pro's saved items; see `decisions.md`) |

## Schema in CloudKit

`AppRelease` type in the **public database** of the `iCloud.tably` container, one record per platform, with `recordName` equal to the platform (`ios`, `macos`, `tvos`, `visionos`):

| Field | Type | Example |
| --- | --- | --- |
| `minimumVersion` | String | `1.0.0` |
| `minimumBuild` | Int(64) | `1` |
| `recommendedVersion` | String | `1.1.0` |
| `recommendedBuild` | Int(64) | `12` |

- The type is created in the **CloudKit Console** (public database, Development environment), with `recordName` queryable and read permission for everyone; the app does not create the type.
- **Deploy Schema Changes to Production is the user's.** It is irreversible; without it, TestFlight and the App Store do not see the type and stay at `current`.
- The records are written by the admin (`admin/`), in the right environment: Development for builds installed by Xcode, Production for TestFlight and the App Store.

## Reading and cache

- The app fetches the record by the platform's `recordName` (`CKDatabase.record(for:)`), without a query. A nonexistent record (`unknownItem`) means "no policy". A record with invalid fields counts as a read failure.
- The last policy read is kept in `app-release.json` in the `group.com.byescaleira` App Group (`tably` folder), so widgets and intents can see it. Without an App Group, it falls back to Application Support.
- **Without a network, the cache holds.** A read failure never erases the stored policy, so airplane mode does not escape the block.
- It reads on launch and when returning to the foreground, with a minimum interval of **15 minutes** between reads (**1 minute** while blocked, to release soon after the admin lowers the minimum). If the stored policy already blocks, launch waits for the read before deciding.
- In the simulator there is no CloudKit read (same as the flags); only the simulation applies.

## What stops at the block

- **The interface:** `UpdateRequiredScreen` replaces the whole app (and the Settings window on the Mac), fades in and out (`.opacity`) and uses the launch animation in a loop. The text cites the versions ("Version 1.0 is no longer supported. Update to 1.1.0 or later."); with no policy in the cache, the generic text stays.
- **Buttons:** **Update** opens `https://apps.apple.com/app/id<TablyAppStoreID>`, with the id read from `Info.plist`. There is no **Export Data** for now: posts, comments and the profile stay in the TabNews account, and nothing of the person's is stuck on the device. In the simulation, **Stop Simulating** also appears.
- **Siri, Shortcuts and App Intents:** the app does not have intents yet (they come back in phase 12). A write intent, when one exists, reads `AppReleaseStore.shared.blocks` and answers with an error asking to update, without writing anything.
- **Widgets:** they only read the last stored data; tapping opens the app, which shows the block.

## Block with the app open

`UpdateHoldModel` turns the connections on and off according to `isRequired`. The composition hands over the list when opening the database (`attach`) and calls `apply()` on every state change; the transitions run in a queue and, if the state flips again in the middle, the model ends in the current state.

| Connection (examples) | Block arrives | Block leaves |
| --- | --- | --- |
| Local server (e.g. MCP on the Mac) | stops and discards the model | recreates it if the flag and the setting are on |
| Bridge to the web | turns the sessions off | turns them back on with the stored sessions |
| Own sync (e.g. `CKSyncEngine` for shared data) | stops the engines, keeping the state | recreates them from the stored state |
| SwiftData sync | continues | continues as it opened |

- The template starts with no connections: the list starts empty and each new integration goes into it.
- A blocked launch turns nothing on; if the block leaves later, everything turns on as in a normal launch.
- SwiftData does not turn off CloudKit on an open `ModelContainer`, and swapping the container with the app open risks the history. Since nothing writes to the store during the block, sync continues until the app closes.

## Development

- A Debug build never blocks: it reads and shows the real policy, but the effective state is the simulated one.
- Simulation through the launch argument `-tably.developer.update required` (or `recommended`), read by `AppUpdateModel` only when it does not enforce the policy (Debug). **Stop Simulating** writes the end of the simulation to the cache; the argument simulates again on the next launch.
- To see the text with versions, write a policy to the cache together with the simulation, for example `{"release":{"minimumVersion":"1.1.0","minimumBuild":1,"recommendedVersion":"1.2.0","recommendedBuild":1},"simulated":"required"}`.

## How to test

1. **Tests:** `AppReleaseTests` (`TablyDomainTests`: version comparison, the three-state rule, cache), `AppReleaseRecordTests` (`TablyDataTests`: record reading) and, in `FeatureCoreTests`, `AppUpdateModelTests` (fake sources: block, offline cache, 15- and 1-minute interval, notice once per version, simulation) and `UpdateHoldModelTests` (free and blocked launch, block and release with the app open, airplane mode, a state that flips in the middle of the transition).
2. **Debug:** launch with `-tably.developer.update required` and then `recommended`; check the screen and **Update**.
3. **Real block:** needs the Release configuration. Installed by Xcode (development signing) it reads the Development environment; TestFlight and the App Store read Production. In the admin, in the right environment, write the minimum above the installed build; open the app and see the block; turn on airplane mode and reopen (it stays blocked); remove the policy and return to the foreground after 1 minute (it releases). Repeat with only the recommended above to see the notice a single time.

Capability canvas: [`spdd/prompt/TBL-015-202610291901-[Codify]-force-update-and-feature-flags.md`](../spdd/prompt/TBL-015-202610291901-[Codify]-force-update-and-feature-flags.md).
