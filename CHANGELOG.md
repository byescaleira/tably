# Changelog

All notable changes to Tably. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [semantic versioning](https://semver.org/): the app's `MARKETING_VERSION` (the same in every target) is the version in this file, and each version sent to the store gets the tag `vX.Y.Z`.

## [Unreleased]

### Changed

- Each change is shown in its pull request before the deep validation, and every merge waits for an ok, the one of the phase pull request included ([ADR 0015](docs/adr/0015-result-first-and-every-merge-with-an-ok.md)).

### Fixed

- The account test no longer depends on today's date. Its sample session expired on 2026-11-20, and `scripts/verify.sh --full` had failed since then.

## [1.0.0] - 2026-10-30

### Added

- Settings on a folded device mark the row of the page open on the other side; scrolling text disappears before the crease; folding or rotating does not reload the section ([TBL-021](spdd/README.md)).
- `scripts/store-media.py` sends the store screenshots to App Store Connect through the API (`list`, `replace`, `repair`), with `scripts/asc.py` shared with `sandbox-tester.py`.
- iPhone Duo half open: with the screen folded, every tab puts the list on one side of the fold and what opens on the other. Upright, the list is on the left; lying flat, the post is on top and the list below. Settings pages open on the other side, the screens' background covers the crease, and nothing crosses the fold ([TBL-021](spdd/README.md)).
- Full Developer page (Debug only): flags with default, on or off and "Restore Defaults", an event log, diagnostics to copy and share, and "Delete Preferences", built from byescaleira-kit pieces ([TBL-019](spdd/README.md)).
- Bricolage Grotesque font on large titles, section titles, main buttons, Markdown headings and the Trending cloud; SF Pro everywhere else ([TBL-018](spdd/README.md)).
- `scripts/verify.sh` (`--quick` and `--full`) and `scripts/kit-access.sh`.
- The byescaleira-workspace SPDD process: `AGENTS.md`, the constitution, ADRs, `spdd/` with one `[Codify]` canvas per capability, and `.byescaleira-sdd.json` ([TBL-001](spdd/README.md)).

### Changed

- The store header and search art show the open iPhone Duo, with Apple's official bezel, the Feed and the post.
- The site uses Bricolage Grotesque on titles, buttons, prices and numbers and the system font in the body, like the byescaleira-workspace template; SF Rounded is gone. It gained `llms.txt`, and the CSP allows `font-src 'self'` in the local server and in the Caddy block.
- byescaleira-kit comes in by version `0.7.2` (`from: "0.7.2"`), no longer by commit.
- The store media captions use Bricolage Grotesque on titles and SF Pro on the subtitle.
- On Apple TV, the Feed order and the Profile and Library scopes show as pills instead of the segmented picker; low-power mode is read at the root; the tour describes Trending; the admin controls the app's four flags.
- Design, components, guides, language and animation come from byescaleira-kit; the template copies are gone ([ADR 0011](docs/adr/0011-byescaleira-kit.md)).
- Minimum system 26 on iOS, macOS, tvOS and visionOS, with what belongs to 27 behind `#available` ([ADR 0013](docs/adr/0013-os-26-minimum.md)); version `1.0.0`.

### Removed

- The rounded font across the app ([ADR 0012](docs/adr/0012-bricolage-emphasis-font.md)).
