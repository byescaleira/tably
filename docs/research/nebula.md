I have completed thorough research. Here is my detailed markdown guide.

---

# Nebula Swift HTTP Client — Research Report

## Important: The library as described could not be located

After extensive searching, I was **unable to find any public Swift HTTP client library named "Nebula"** that is part of a "Tofu / lucabelezzi" community and used alongside a "Cosmos" SwiftUI design system. The specific combination of names and ecosystem you described does not appear to exist as a publicly indexed, installable Swift package. I will not fabricate repository URLs, versions, or code examples for a library I cannot verify exists — doing so would risk giving you non-functional, hallucinated instructions.

Below I document (a) exactly what I searched, (b) the closest real candidates under the "Nebula" name, (c) the closest real candidates for the *feature set* you described, and (d) what I found about the people/ecosystem names you mentioned. You can use this to either point me to the correct identifier or pick a real substitute.

---

## 1. What I searched

I ran the following queries (via WebSearch + WebFetch) and followed every promising lead:

- `Nebula Swift HTTP client library lucabelezzi Tofu`
- `lucabelezzi github Swift Cosmos SwiftUI design system`
- `"Nebula" Swift package HTTP client endpoint router`
- `belluccaz github Nebula Swift networking` (the DEV.to post `dev.to/belluccaz/hello-devto-community-2f6g` resolved to `github.com/lbalmendra`, a cybersecurity/.NET profile — **no Swift, no Nebula, no Cosmos**)
- `site:github.com lucabelezzi OR lucabelezal OR belluccaz Nebula`
- `devtofu github Nebula Cosmos Swift` (the `devtofu` / "Tofu" GitHub user is an Objective-C iOS developer — all popular repos are Obj-C, e.g. TTNetwork on AFNetworking; **no Nebula, no Cosmos, no Swift HTTP client**)
- `"Tofu" Swift iOS ecosystem library Cosmos design system github`
- `"Cosmos" SwiftUI design system Brazil Swift package github lucabelezal`
- `Nebula Swift networking library endpoint async await interceptor SPM`
- `"Nebula" "Cosmos" Swift package networking design system`
- `lucabelezal OR "lucas nascimento" swift networking package endpoint HTTP`
- Fetched the gists of `lucabelezal` (Lucas Nascimento, Senior iOS Engineer at Itaú Unibanco, São Paulo) — only UIKit extensions and a SwiftUI MVVM+Coordinator architecture note; **no Nebula, no Cosmos, no networking library**.

I also checked your local working directory `/Users/rafael.escaleira/Documents/projects/personal/tably` — it is empty (only a `.claude/` folder), with no `Package.swift`, `Package.resolved`, or source files referencing Nebula/Cosmos/Tofu.

---

## 2. Real projects named "Nebula" (none match the description)

| Repo | Language | What it is | Match? |
|---|---|---|---|
| [OffskyLab/swift-nebula](https://github.com/gradyzhuo/swift-nebula) | Swift | Distributed **RPC framework** over TCP via Swift NIO, custom binary protocol (NMT), MessagePack. Explicitly **"zero HTTP for internal traffic"** — not an HTTP client. Not by Tofu/lucabelezzi. | No |
| [calebmsword/nebula](https://github.com/calebmsword/nebula) | JavaScript | Requestor factories for async JS, works with Parsec. | No |
| [slackhq/nebula](https://github.com/slackhq/nebula) | Go | Overlay networking tool (Slack). | No |
| [PineStreetLabs/nebula](https://github.com/PineStreetLabs/nebula) | Go | Wallet interface for the Cosmos **blockchain** ecosystem (Cosmos SDK, not a UI design system). | No |
| [universe-software/nebula](https://github.com/universe-software/nebula) | JavaScript | HTTP/JSON protocol for server-heavy apps. | No |
| [VxidDev/Nebula](https://github.com/VxidDev/Nebula) | Python | ASGI web framework with decorator routing. | No |

**None of these** is a Swift HTTP client with the endpoint/Codable/interceptor feature set you described, and none is connected to a "Cosmos" SwiftUI design system or a "Tofu/lucabelezzi" author.

---

## 3. The "Cosmos" name — also no matching SwiftUI design system found

- [evgenyneu/Cosmos](https://github.com/evgenyneu/Cosmos) — a popular (~2.2k star) **star-rating control** for iOS/tvOS in Swift. Not a design system.
- "Cosmos" is listed on [designsystemsbrasileiros.com](https://designsystemsbrasileiros.com/cosmos/) as a Hotmart (Brazilian company) design system, but the detail page shows "Nenhum resultado encontrado" and no public repo / Swift package.
- Salesforce has an internal "Cosmos" design system implemented in [salesforce/SharedUI-iOS](https://github.com/salesforce/SharedUI-iOS) — unrelated.
- [CosmosSwift/swift-cosmos](https://github.com/CosmosSwift/swift-cosmos) — a Swift port of the Cosmos SDK **blockchain** framework (SwiftNIO/Tendermint). Not a UI design system; not by Tofu/lucabelezzi.

No SwiftUI design system named "Cosmos" by `lucabelezzi`/`lucabelezal`/`belluccaz`/`devtofu` was found.

---

## 4. The "Tofu" / author leads

- **`devtofu`** (GitHub user "Tofu", blog tofu.wiki): 112 repos, almost all **Objective-C** (TTNetwork, TTPlayer, AFNetworking forks). No Nebula, no Cosmos, no Swift HTTP client.
- **`lucabelezal`** (Lucas Nascimento, São Paulo, Senior iOS Engineer at Itaú Unibanco): 122 repos including ExpandableTableView, Skeleton (shimmer), GhibliApp-iOS, iOS-MVVM-Xcode-Template. Gists cover SwiftUI MVVM+Coordinator and UIKit extensions. **No Nebula, no Cosmos, no networking library.**
- **`lbalmendra`** (the URL behind DEV.to user "belluccaz"): a cybersecurity/Linux/.NET profile. No Swift.

The premise of a "Tofu / lucabelezzi" community producing both a Nebula HTTP client and a Cosmos SwiftUI design system is **not corroborated by any public source I could find.**

---

## 5. Real Swift libraries that match the *feature description*

If the "Nebula" name is mistaken and you actually want a Swift HTTP client with endpoint definition, async/await, Codable decoding, typed errors, interceptors/middleware, retries, and environment switching, these are the closest real, SPM-installable libraries. **These are not Nebula and not by the Tofu/lucabelezzi author — I'm listing them so you have working alternatives.** I have not read their full READMEs in this pass; the feature lists below are from search snippets and would need verification before use.

### a. [TelemTobi/swift-networking](https://github.com/telemtobi/swift-networking) — closest feature match
Type-safe endpoints via an `Endpoint` protocol (enum-driven), async/await, request & response **interceptors**, **environment switching** (live/test/preview), retry with exponential backoff, JSON mapping. Swift 5.9+, Xcode 15+.
```swift
.package(url: "https://github.com/telemtobi/swift-networking.git", from: <verify-in-readme>)
```

### b. [ANSCoder/Nexio](https://github.com/ANSCoder/Nexio)
Actor-based, `Endpoint` protocol, auth strategies, **interceptor pipeline** (`adapt`/`retry`), retry with backoff, async/await, SwiftUI image loading (`NexioImage`). Swift 6.2+, zero external deps.
```swift
.package(url: "https://github.com/ANSCoder/Nexio", from: "1.0.0")
```

### c. [brillcp/Networking](https://github.com/brillcp/Networking)
`Requestable` protocol (enum-based endpoints), `NetworkInterceptor` with `adapt`/`retry`, JWT refresh via interceptors, retry policy with exponential backoff, multipart uploads, async/await + URLSession.
```swift
.package(url: "https://github.com/brillcp/Networking.git", .upToNextMajor(from: "0.9.14"))
```

### d. [SwiftyJoeyy/swift-networking](https://github.com/SwiftyJoeyy/swift-networking)
Declarative, macro-based (`@Request`, `@Client`), interceptors, `.response()` / `.decode(as:)`, async/await `dataTask`/`downloadTask`. Apache 2.0, latest 1.1.6.
```swift
.package(url: "https://github.com/SwiftyJoeyy/swift-networking.git", from: "1.0.0")
```

### e. [vetrek/SmartNet](https://github.com/vetrek/SmartNet)
Three paradigms (async/await, Combine, closures), generic type-safe `Endpoint` with auto decoding, **middleware system** with pattern matching, configurable retry. Zero external deps.
```swift
.package(url: "https://github.com/vetrek/SmartNet.git", from: "2.0.1")
```

---

## 6. What I cannot provide (and why)

You asked for concrete, copy-pasteable Swift code for Nebula covering: endpoint definition, SPM URL + version, Codable decoding, typed errors/status-code mapping, middleware (auth/logging/retries), base URL/environment switching, mocking/testing, project structure, and companion libraries (NebulaTest, Cosmos integration).

**I will not fabricate these.** A repo URL, a version tag, and code snippets for a library I cannot locate would be invented, and would fail at `swift package resolve` at best, or silently mislead your project at worst. Every item in your 10-point list depends on the library actually existing with a documented API, which I could not verify.

---

## 7. Recommended next steps

To unblock this, please confirm one of the following:

1. **The exact GitHub URL** of the Nebula library (e.g. `https://github.com/<owner>/Nebula`). Even if private, a URL lets me check whether it's been made public or mirrored.
2. **The correct spelling of the author handle.** I checked `lucabelezzi`, `lucabelezal`, `belluccaz`/`lbalmendra`, and `devtofu` — none had Nebula. If the handle is different (e.g. `lucabelezzi` vs `lucabelezal` vs another variant), provide it and I'll re-run.
3. **Whether "Nebula" is an internal/private or renamed package.** If it's a private repo or a personal portfolio project not indexed by search engines, I won't be able to retrieve it via WebSearch/WebFetch; you'd need to paste the README or source.
4. **Whether you'd accept a substitute.** If the name is uncertain, I can do a deep read of one of the real libraries in §5 (e.g. TelemTobi/swift-networking, which matches the endpoint + interceptor + environment-switching feature set most closely) and produce the full 10-point guide with real, verified code examples for that library instead.

I'd recommend option 4 with **TelemTobi/swift-networking** as the substitute unless you can supply the real Nebula URL — it matches the described feature set (endpoint protocol, async/await, interceptors, environment switching, retries) most precisely.

---

## Sources

- [OffskyLab/swift-nebula](https://github.com/gradyzhuo/swift-nebula)
- [calebmsword/nebula](https://github.com/calebmsword/nebula)
- [slackhq/nebula](https://github.com/slackhq/nebula)
- [PineStreetLabs/nebula](https://github.com/PineStreetLabs/nebula)
- [devtofu GitHub profile](https://github.com/devtofu)
- [lucabelezal GitHub profile](https://github.com/lucabelezal)
- [lucabelezal gists](https://gist.github.com/lucabelezal)
- [lbalmendra GitHub profile](https://github.com/lbalmendra)
- [DEV.to belluccaz post](https://dev.to/belluccaz/hello-devto-community-2f6g)
- [evgenyneu/Cosmos](https://github.com/evgenyneu/Cosmos)
- [Cosmos (Hotmart) on designsystemsbrasileiros.com](https://designsystemsbrasileiros.com/cosmos/)
- [CosmosSwift/swift-cosmos](https://github.com/CosmosSwift/swift-cosmos)
- [TelemTobi/swift-networking](https://github.com/telemtobi/swift-networking)
- [ANSCoder/Nexio](https://github.com/ANSCoder/Nexio)
- [brillcp/Networking](https://github.com/brillcp/Networking)
- [SwiftyJoeyy/swift-networking](https://github.com/SwiftyJoeyy/swift-networking)
- [vetrek/SmartNet](https://github.com/vetrek/SmartNet)