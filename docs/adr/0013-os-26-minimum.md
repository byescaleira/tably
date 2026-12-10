# 0013. Minimum system 26 with what belongs to 27 behind `#available`

- **Status:** Accepted ("go ahead and generate everything", 2026-10-29)
- **Date:** 2026-10-29
- **Change:** [`TBL-018`](../../spdd/prompt/TBL-018-202610292000-[Refactor]-design-kit-adoption-bricolage-os26.md)

## Context

Tably was born with minimum 27 on iOS, macOS, tvOS and visionOS. Rule 13 of the constitution, which applies to all workspace apps since 2026-10-28, asks for minimum 26, building with the newest SDK. The kit also requires 26.

## Decision

- Minimum 26 in `TablyKit/Package.swift` and in the project targets; `MARKETING_VERSION` `1.0.0`.
- What belongs to 27 stays behind `#available`, with a fallback on 26:
  - Search tab: `.prominent` on 27 and `.search` on 26;
  - Listen audio: `connectNode` and `playAudio()` on 27, `connect` and `play()` on 26;
  - recording your own voice: `installAudioTap` on 27, `installTap` on 26;
  - pause on interruption: `didBecomeInactiveNotification` on 27, `interruptionNotification` on 26;
  - code redemption: `offerCodeRedemption(options:)` on 27, without options on 26;
  - mini player in the tab bar: `tabViewBottomAccessory(isEnabled:)` from 26.1, and on 26.0 the accessory always present with the player only when there is something to play.

## Consequences

- The app reaches those still on 26.
- This machine only has the 27.1 runtime: the 26 paths were only compiled, not run.
- On 26.0 the bar accessory may show empty while nothing plays.

## Alternatives considered

- **Keep 27:** goes against the constitution and cuts off those who have not updated.
