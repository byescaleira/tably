# Listen (phase 7c) (historical)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-008-202610291904-[Codify]-listen-on-device-voices.md`](../spdd/prompt/TBL-008-202610291904-[Codify]-listen-on-device-voices.md).

Phase 7c of the [roadmap.md](roadmap.md) makes Tably read the post and the comments aloud, like a podcast. The voice is generated on the device itself by Pocket TTS, from Kyutai, which clones a voice from 5 to 20 seconds of audio, with no training. Tably ships with a default voice, Tabby, an original character with Rafael's voice (cloned with his authorization), and users can create their own voice inside the app, by recording or choosing an audio file. Everything is free: no paid cloud service. Everything is Pro and sits behind the remote flag `voices`. The decisions are in [decisions.md](decisions.md); what is missing, in [backlog.md](backlog.md).

## Principles

- **The text and the voice do not leave the device.** The app generates the speech and clones the voice locally. The network only serves to download the language model and the ready-made voices.
- **Everything in the app, nothing to install.** Creating a voice takes less than a minute: record or choose an audio, trim the excerpt, confirm and listen. There is no training, computer or MCP.
- **No voice without consent.** Before creating a voice, the person confirms that it is theirs or of someone who authorized it. The Pocket TTS license forbids cloning a voice without consent.
  - Created voices are private: they stay only on the person's devices and are not shared.
  - The 5 ready-made voices are recordings authorized in writing.
- **Listening is consumption.** It also works on Apple TV and AirPlay, and changes nothing on TabNews. Creating a voice needs a microphone or files, so it does not exist on Apple TV: there the ready-made and the synced voices appear.
- **Code is not read.** Code blocks, tables and formulas are skipped with a short spoken notice ("Code block skipped").
- **Everything is Pro and can be turned off.** It sits behind the `voices` and `pro` flags until the phase 11 store. Turning off `voices` hides Listen and the voices screen, without deleting what was already downloaded or created.

## Engine: Pocket TTS

- **Model:** [kyutai-labs/pocket-tts](https://github.com/kyutai-labs/pocket-tts).
  - It has 100 million parameters and runs in real time on the CPU, with 24 kHz output.
  - It speaks Portuguese, English, French, German, Spanish, Italian and Dutch.
  - The code is MIT and the weights are CC-BY-4.0, which asks for credit in About.
- **Cloning:** the voice is an embedding computed from the reference audio. Computing takes a few seconds, once; after that, loading the embedding is immediate.
- **Running on the iPhone** (decided in the technical test of 7c.3):
  - Through [FluidAudio](https://github.com/FluidInference/FluidAudio) 0.17.7 (Apache-2.0), a Swift package that runs Pocket TTS on Core ML, pinned to the version and used only by `TablyData` (`PocketSpeechEngine`).
  - Portuguese uses the 24-layer model (`portuguese_24l`), more natural; English, the normal model, because the 24-layer one does not exist in English.
  - int8 weights and CPU and GPU only (`avoidNeuralEngine`): the Neural Engine does not compile the 24-layer model, and with it the app went over 2 GB of memory and was terminated.
- **Measured on the iPhone 17 Pro:**

  | Model | Speed | Memory | Load |
  | --- | --- | --- | --- |
  | Portuguese, 24 layers | 1.7 to 1.9× real time | 961 MB | 3.9 s with the model on disk |
  | English, normal | ~2× | ~600 MB | 38 s the first time, with the download |

  - The first sentence takes about 6 s, because the model warms up. Listen prepares the model as soon as the post opens.
- **Voices dropped for quality:** Supertonic 3 (faster, but without naturalness) and Chatterbox (more natural, but with 2.2 GB and below real time). Cloud voice was also left out (the user's decision: nothing paid).
- **No espeak:** Pocket TTS has its own tokenizer. So the app does not embed GPL code and does not need to be published as GPL.

## Voices

- **Default:** Tabby, an original character with Rafael's voice, cloned from 17.5 s of his recording. The name recalls TabNews and not a person: no voice passes itself off as a real person. The voice files (512 KB per language) go inside the app; the models do not.
- **Ready-made (up to 5, later):**
  - The `Voice` records live in the public CloudKit database (`iCloud.tably`), read without an iCloud account: `id`, `name`, `language`, `style`, `kind` (`recording` or `character`), `revision`, `minimumApp`, the audio reference as a `CKAsset` (10 to 20 s), the preview (`CKAsset`, about 10 s) and the order.
  - The app keeps the catalog and rereads it at most every 6 hours.
  - Publishing a voice is creating the record in the CloudKit Console or in the admin (`docs/admin.md`), without a new build.
- **Created by the person** (on iPhone, iPad, Mac and Vision Pro):
  1. **Source:** record in the app, with a short text on screen to read and a bar level meter (up to 15 s); or choose an audio or video file (Files and Photos). Sharing to Tably stays in the backlog.
  2. **Excerpt:** the app suggests the best 10 seconds (continuous speech, without clipping and with little silence), and the person adjusts on a bar waveform. The minimum is 5 s.
     - The 10 s limit comes from the Pocket TTS cloning encoder in FluidAudio (fixed input of 240,000 samples at 24 kHz); the cloning of the technical test used the same path.
     - It warns when the audio is low, clipping or with too much silence.
  3. **Consent:** a guide asks for confirmation that the voice is the person's or of someone who authorized it. Without ticking it, it does not continue.
  4. **Name and preview:** the person gives a name and hears the voice reading a sentence.
  - **One voice, all downloaded languages:** the same excerpt generates the voice for each language with a model on the device, because each Pocket TTS pack has its own encoder (about 28 MB, downloaded on the first creation). When the person downloads another language later, the voice is generated for it from the stored excerpt.
  - **On the device:** `Application Support/Voices/Own/<id>/`, with the excerpt (`reference.caf`, 24 kHz mono), one voice file per language and the metadata (name, date). Outside the backup, like the models.
  - **Sync in Pro:** only the excerpt and the name go to private iCloud; each device generates the voice files locally, which also survives a change of model version.
  - Rename and delete through the swipe and the menu; deleting opens a guide.
  - **Entry:** the "Create Your Voice" row below the hero of the voices screen opens the creation guide (6 steps). It is off without a downloaded language or at the limit, with the reason in the footer. It does not exist on Apple TV.
  - Limit of 10 created voices.
- **Choice:** one voice per language, with the chosen mark and the "In Use" chip. The first voice of a language is already chosen.

## Models and downloads

- **One model per language, downloaded in the app:** the voice row shows how much will be downloaded and downloads only when the person asks.
  - Today the download comes from FluidAudio's public repository on Hugging Face, through FluidAudio itself: to disk, with resume and progress.
  - It goes to `Application Support/Voices`, outside the iCloud backup.
  - After the download, the app deletes the 27 sample voices that come in the pack.
  - Sizes measured on the iPhone 17 Pro:

    | Language | Download | On the device |
    | --- | --- | --- |
    | Portuguese | 1.56 GB | about 780 MB |
    | English | 433 MB | about 275 MB |

  - The download continues when the person leaves the screen, because it lives in the window's `VoiceLibrary`.
  - Apple's Background Assets come in 7c.7.
- **Default voice:** the voice files (512 KB per language) go inside the app.
- **Delete:** "Remove Download" on the swipe and the menu of a ready-made voice deletes that language's model, showing the space it frees. The voices stay and download again when the person listens.
- **Preview:** generated on the device with the voice, in a short sentence written in the voice's language (it lives in the code, outside the text catalog, because it is speech and not interface), and played right after. Tapping the "preparing" indicator cancels. The first time it takes a few seconds, because the model warms up; the row shows "Preparing the voice…".
- **Apple TV:** the Voices row does not appear until FluidAudio compiles for tvOS (backlog).

## Reading

- **What is read, in order:**
  1. title;
  2. "by <autor>";
  3. body, block by block: headings, paragraphs, lists with "item 1…" and quotes with "Quote:";
  4. at the end, "N comments" and, if the person chooses, the comments in tree order, with "<autor> replied" before each one.
- **Skipped:** code, tables, formulas, images and HTML, with a short sentence ("Code block skipped", "Table skipped"). Links are read by their text, never by the URL.
- **Language:**
  - Each excerpt uses the voice chosen for its language, detected with the `LanguageDetector` that already exists.
  - If the post is showing the translation, the translated version is read.
  - Without a voice for the language, the Listen button explains and leads to the voices screen.
- **Division:** the text becomes sentences (`NLTokenizer(.sentence)`). The whole post goes in a single Pocket TTS streaming session (`PocketTtsSession`): the voice is processed once and the audio arrives in 80 ms frames, tagged with the source sentence. So short sentences do not stall waiting for the next, and the highlight follows the frame that is playing.

## Player

- **Engine:**
  - `AVAudioEngine` with `AVAudioPlayerNode` and 24 kHz PCM buffers.
  - The speed goes from 0.75× to 2× (`AVAudioUnitTimePitch`, without changing the pitch).
  - Forward and back skip from sentence to sentence, or from comment to comment when the button is held.
- **Background and locked screen:**
  - `.playback` session with `.spokenAudio` and the `audio` background mode.
  - `MPNowPlayingInfoCenter` with title, author and progress by sentences.
  - `MPRemoteCommandCenter` to play, pause, forward and back.
  - Interruptions (the session becomes inactive) and disconnected headphones pause.
  - The model runs only on the CPU: iOS does not allow using the GPU with the app in the background.
  - **Stop** (`xmark` in the player and in the mini player menu) ends everything: the accessory disappears, the audio session is deactivated and the locked screen loses Now Playing.
- **AirPlay and Apple TV:** `AVRoutePickerView` in the player. On Apple TV, the post gains Listen and the player takes the screen, controlled by the remote.
- **Where it appears:**
  - **Post:** **Listen** button (`headphones`) in the bar, in a group of its own before the heart.
  - **Per platform, like the Music app** (the user's request on 2026-10-23):
    - **iPhone:** mini player above the tab bar (`tabViewBottomAccessory`), with the post title, play/pause and next. Tapping it opens the full player in a sheet that rises from the mini player.
    - **iPad:** the same tab bar accessory. With the sidebar open, it sits at the foot of the content, like Music on iPadOS. The full player opens in a sheet.
    - **Mac:** the controls and the now-playing display (title, author, progress bar) sit in the window's toolbar, like Music on macOS. The full player opens in a small window of its own, like Music's MiniPlayer.
    - **Apple TV:** the player takes the whole screen with the post text scrolling like the lyrics in Music on TV, and responds to the remote (pause, forward and back sentence by sentence). It depends on the engine on tvOS (backlog).
    - **Vision Pro:** the controls sit in an ornament below the window, like Music on visionOS.
  - **Full player:** title, author, progress bar (never a ring), speed, back and forward, AirPlay and the voice.
    - **Footer** (the user's request: "everything mini, badly distributed"): in a full-width glass panel. On top the bar and the current sentence; in the middle back, play (72 pt, prominent) and forward, spread out; below three equal columns: speed (the value, like "1×"), AirPlay and voices. The footer text stops at xxxLarge so the reading stays visible at AX.
    - Title and footer are `safeAreaBar`, so the text passes blurred under both (`scrollEdgeEffectStyle(.soft)`; on visionOS it stays without the effect).
    - **The text follows the reading, like the lyrics in Music** (the user's request on 2026-10-23): the post appears sentence by sentence, the one being read is highlighted and the text scrolls by itself to keep it in view. The ones already read are dimmer, and tapping a sentence jumps to it.
    - With Reduce Motion, the text jumps to the current sentence instead of scrolling animated.
    - VoiceOver reads the current sentence as the text's value, without announcing each scroll.
  - **Voices:** in the Settings tab, in the own section inside Pro, and through the player shortcut.
- **Accessibility:**
  - With VoiceOver on, Listen warns that it will play over it and pauses when VoiceOver speaks.
  - The controls have labels and values.
  - Reduce Motion removes the wave animation from the mini player.

## Construction

1. **Engine (7c.3):** `SpeechEngine` (protocol in the domain) with the `PocketSpeechEngine` in `TablyData`. The Voice Lab, the developer screen used to measure on the iPhone, left after the measurements.
2. **Domain:**
   - `Voice` (ready-made or created), `VoiceModelPack` (language, download state) and `VoiceSample` (the chosen excerpt, with the level check).
   - `SpeechScript`, which turns a `MarkdownDocument` with comments into excerpts with language.
   - Script tests: skipped code, links, lists and language per excerpt.
3. **Data:**
   - `CloudKitVoiceSource` (public `Voice` records), `VoiceModelStore` (Background Assets) and `VoiceStore` (created voices, embeddings and cache).
   - The `VoiceLibrary` and the 7c.2 voices screen start using these sources in place of the catalog on the VPS.
4. **`FeatureListen` feature:**
   - `VoicesModel`/`VoicesScreen` (already exists): downloaded languages, ready-made and created voices, preview, choose and delete.
   - `VoiceCreationModel`/`VoiceCreationScreen`: record or import, trim, consent, name and preview.
   - `PlayerModel` (sentence queue, advance synthesis, Now Playing and remote commands), mini player and `PlayerScreen`.
   - The post asks to listen through navigation. `FeatureContent` does not import `FeatureListen`: a `ListenRequest` in `FeatureCore` carries the script.
5. **Integrations:**
   - `audio` background mode and `NSMicrophoneUsageDescription` in the `Info.plist` (with the translations).
   - Background Assets (extension and manifest of the packs).
   - `Voice` record in the CloudKit public schema.
   - `voices` and `pro` flags.
6. **Texts:** keys in English with the 9 translations, including the spoken sentences ("by", "Code block skipped", "replied") in the voice languages.

## Steps

| Step | Delivery |
| --- | --- |
| 7c.1 | Piper tools in `scripts/voices/` (left in 7c.4a) and the test sentences |
| 7c.2 | Voices screen, shared state and verified download (over the VPS catalog, swapped in 7c.4a) |
| 7c.3 | Technical test: Pocket TTS on the iPhone through FluidAudio, the `SpeechEngine` engine and the default voice chosen |
| 7c.4a | Default voice inside the app, model download for each language (with progress, to disk and outside the backup), the voices screen adapted and the preview generated on the device; the VPS catalog, the zip reader and the Piper tools leave |
| 7c.4b | Listen to the post: script, Listen button, full player and mini player, model prepared when the post opens; goes up on TestFlight |
| 7c.5a | Engine and list of created voices: clone on the device (`SpeechEngine.cloneVoice`), `OwnVoiceStore` with excerpt, files per language and metadata, generation for languages downloaded later, rename and delete, and the created voices inside each language on the voices screen (microphone icon, "Your voice", Rename and Delete on the swipe and the menu) |
| 7c.5b | Create the voice: record or import, excerpt on the waveform with suggestion and warnings, consent, name and preview; microphone in the `Info.plist` (10 languages) and in the Mac entitlement |
| 7c.5c | Private sync in Pro (excerpt and name in the Library database, with reconciliation when the voices load) and the integration review adjustments |
| 7c.6 | Comments in the script with the "Read Comments" choice in the player, and the translated version (background, locked screen and AirPlay came in 7c.4b; the engine on tvOS stays in the backlog) |
| 7c.7 | Models in Apple's Background Assets and extra ready-made voices in CloudKit |

## What stays with you

- **Default voice:** already recorded (`audio.wav`, 17.5 s). A recording reading a news item with presenter energy, in a quiet place, makes the voice even livelier; it can be swapped at any time.
- **Extra ready-made voices (7c.7):** 10 to 20 clean seconds from each person who authorizes, with the authorization kept.
- **TestFlight (7c.4):** upload the build with the `voices` flag on only for you.
- **Device:** listen with headphones, on the locked screen and on AirPlay; the simulator does not show the real speed.
- **The Windows notebook is no longer needed.** There is no training or sentence set to generate.
