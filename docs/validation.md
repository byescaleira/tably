# Validation

How to verify Tably before a release, from the automatic to what depends on real devices and data. The path to the store is in [app-store/README.md](app-store/README.md); purchases in the sandbox, in [subscription-sandbox.md](subscription-sandbox.md); the forced update, in [force-update.md](force-update.md).

## Automatic

Run before each commit; Xcode Cloud repeats the same steps.

```sh
scripts/format.sh
scripts/lint.sh
scripts/build.sh Debug
scripts/test.sh
scripts/audit.sh
```

- Zero warnings on iOS, macOS, tvOS, visionOS and in the package tests.
- `scripts/test.sh` uses the simulator only through sim-monitor (`scripts/simulator.sh acquire`, `TABLY_TEST_DESTINATION="platform=iOS Simulator,id=<udid>"`, `release`).
- `scripts/ui-test.sh` checks the layout on large screens (iPad).
- `scripts/store-test.sh` runs `TablyStoreTests` with the `StoreKit` test plan (see [subscription-sandbox.md](subscription-sandbox.md#local-storekit)).
- `scripts/audit.sh` only runs when the package has the `TablyAudit` target (migration, preview and volume).
- Tests that depend on the system language model fail in the simulator; run them on the device and do not count it as a regression.

## Before distributing

Manual script for each candidate build. Check each item on the build that goes to review and note the build number.

Build: `____` · Date: `__/__/____`

### Devices

- [ ] Physical iPhone with the TestFlight build (Release, CloudKit production environment).
- [ ] Second signed device with the same iCloud account (iPad or another iPhone).
- [ ] Mac with the macOS app, if the release goes to the Mac.
- [ ] Apple TV or tvOS simulator, if the release goes to Apple TV.
- [ ] Apple Vision Pro or visionOS simulator, if the release goes to visionOS.
- [ ] Each platform in the submission has real screenshots of it (see [app-store/media/README.md](app-store/media/README.md)).

### CloudKit and reading without a network

- [ ] Public database schema (flags and versions) published to Production by the user in the CloudKit Console.
- [ ] Airplane mode: the feed and the posts already opened appear from the cache, with the "Sem conexão" chip.
- [ ] Sync between devices, backup and export come back with the saved items of phase 11 (`backlog.md`).

### Interface per platform

- [ ] iPhone portrait and landscape: open the feed, a post with comments and a profile, and rotate with the post open.
- [ ] iPad: sidebar, post beside the feed, Split View and Stage Manager; rotation with the post open.
- [ ] Mac: resized window, Settings in its own window, keyboard shortcuts and menus.
- [ ] Apple TV: focus with the remote on all screens, layered icon with depth on focus, Top Shelf, context menus in place of swipe gestures.
- [ ] visionOS: ornaments, depth and touch targets.
- [ ] Light and dark theme, each accent color and the 10 languages (long texts in German and Russian, no truncation).
- [ ] Empty states with an example and a guide; errors with a message and a way out.

### Accessibility

- [ ] VoiceOver: each control has a label, value and hint; reading order makes sense; charts and bars have a summary.
- [ ] Dynamic Type up to the largest accessibility size, with no cut or overlapping text.
- [ ] Reduce Motion swaps the Lottie animations for the still pose.
- [ ] Increased contrast and Differentiate Without Color: state does not depend on color alone.

### Integrations on the device

- [ ] App Intents and App Shortcuts: Siri phrases in pt-BR and in English, and in the Shortcuts app.
- [ ] Widgets in each size, with real data, and tapping to open the right screen.
- [ ] Control Center and Action button controls, if any.
- [ ] Notifications with an action, deep links (`tably://...`) and universal links.
- [ ] Face ID, camera and other permissions: request, refusal and the path to Settings.

### Purchases in the sandbox

Full script in [subscription-sandbox.md](subscription-sandbox.md).

- [ ] Subscribe with the free trial and see the "Free Trial" state with the end date.
- [ ] Accelerated renewal becomes a paid subscription with no action from the person.
- [ ] Turning off renewal keeps Tably Pro until the date and then the paywall returns.
- [ ] Restore purchases on a second device with the freshly installed app.
- [ ] Ask to Buy stays pending and unlocks when approved.

### Forced update

Details in [force-update.md](force-update.md#how-to-test).

- [ ] `AppRelease` policy with the minimum above the installed build blocks the app on launch.
- [ ] Airplane mode and reopen: stays blocked (the cache counts).
- [ ] **Update** opens the app's page on the App Store (**Export Data** comes back with the saved items of phase 11).
- [ ] Lower the minimum in the admin and return to the foreground after 1 minute: the block goes away.
- [ ] Only the recommended above: the notice appears once for that version.
- [ ] Final policy in Production leaves the review build at `current`.

In the simulator the app uses the local database with CloudKit off; on devices, the `iCloud.tably` container needs the capabilities and the signing.
