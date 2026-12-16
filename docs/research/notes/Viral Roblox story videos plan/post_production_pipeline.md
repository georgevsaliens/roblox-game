# Automated post-production pipeline for short vertical story videos (voice, captions, music, editing, export, posting)

Summary of the recommended toolchain. Each part is argued and sourced in the sections below.

- **Input.** An agent turns the story script into a timeline JSON (lines, speakers, clip in/out points, effect cues, SFX cues).
- **Voice.** ElevenLabs Text to Dialogue (Eleven v4 or v3) on a paid Starter or Creator plan. Kokoro (Apache-2.0, local) is the free option for drafts.
- **Word timings.** Forced alignment of the known script against the audio: the ElevenLabs forced-alignment endpoint, or locally stable-ts `align()` with its MLX backend.
- **Render.** Remotion, which is free for a team of 2, with `@remotion/captions` for word-by-word captions. The alternative is ffmpeg with ASS subtitles, but that needs an ffmpeg build with libass, and the Homebrew build on this Mac lacks it.
- **Audio and encode.** ffmpeg for the audio mix (`sidechaincompress` ducking, two-pass `loudnorm` to about -14 LUFS and -1 dBTP) and for the final H.264 encode.
- **Music and SFX.** A subscription library (Epidemic Sound or Artlist) or CC0 sources. Trending sounds are left to the human, in the app.
- **Posting.** Upload to TikTok drafts and to YouTube as private, then a human finishes and publishes.
- **Secrets.** Keep them in the macOS Keychain or in environment variables, never in the repo.

## Text to speech (2026): which engines give expressive multi-character dialogue and allow commercial use; can TikTok's built-in voices be used outside the app?

### Takeaway
ElevenLabs is the strongest scriptable choice for expressive multi-character dialogue. Its Text to Dialogue API (Eleven v4/v3) takes per-turn voices and inline audio tags, and every paid plan includes a commercial licence; the free plan does not. OpenAI's steerable `gpt-4o-mini-tts` is deprecated and shuts down on 6 Jan 2027, so do not build on it now. Google's Gemini TTS is a credible multi-speaker alternative. Among local models, Kokoro (Apache-2.0) is safe for commercial use but not expressive; F5-TTS weights are non-commercial. TikTok's in-app voices are reachable only through unofficial reverse-engineered endpoints, which no source shows to be permitted.

### Cited Findings
**ElevenLabs**
- API list prices per 1K characters: Eleven v4 $0.08, Eleven v4 Turbo $0.04, Eleven v3 $0.08, v3 Conversational $0.04, Multilingual v2 $0.08, Flash/Turbo $0.04. Max request size is 10,000 characters for v4 and 5,000 for v3. — [ElevenLabs API pricing](https://elevenlabs.io/pricing/api)
- Plan tiers on the same page:
  - Free $0: 10,000 v3/v4 characters.
  - Starter $6/month ($1 the first month): 75,000.
  - Creator $22/month: 275,000.
  - Pro $99/month: 1,238,000.
  - Turbo-class models give double the characters. On Free, Voice Library voices cannot be used through the API.
  - Source: [ElevenLabs API pricing](https://elevenlabs.io/pricing/api). The summariser matched rows to tiers by order, so confirm on the live page.
- The free plan "does not include a commercial license and cannot be used for any commercial purpose" and requires attribution ("elevenlabs.io" or "11.ai" in the title). All paid plans include a commercial licence, except output from Beta Services. — [ElevenLabs help: Can I publish the content I generate?](https://elevenlabs.io/docs/help-center/legal/can-i-publish-the-content-i-generate-on-the-platform)
- Text to Dialogue generates multi-speaker dialogue with Eleven v4 (recommended; 90+ languages) and Eleven v3 (70+ languages). Each turn has its own text and `voice_id`. There is "no limit on number of speakers per dialogue". Bracketed audio tags (`[whispers]`, `[sighs]`, `[excited]`) steer delivery, and the docs say results "may vary". — [ElevenLabs Text to Dialogue docs](https://elevenlabs.io/docs/capabilities/text-to-dialogue)
- Turn-taking tags such as `[interrupting]`, `[overlapping]` and `[cuts in]` are documented for multi-character scenes. — [ElevenLabs blog: v3 audio tags for multi-character dialogue](https://elevenlabs.io/blog/eleven-v3-audio-tags-bringing-multi-character-dialogue-to-life)
- Request limits differ by locale:
  - The Japanese docs advise keeping the combined text per dialogue request to 2,000 characters or fewer, and note an optional `seed` for consistency.
  - The English docs advise splitting long scripts and concatenating the audio.
  - Source: [ElevenLabs Text to Dialogue (JA)](https://elevenlabs.io/docs/ja/capabilities/text-to-dialogue), [EN](https://elevenlabs.io/docs/capabilities/text-to-dialogue). I did not verify the 2,000-character figure in the English docs.

**OpenAI**
- `gpt-4o-mini-tts` costs $0.60 per 1M text input tokens and $12 per 1M audio output tokens, with a maximum input of 2,000 tokens. The model page marks it Deprecated. — [OpenAI model page](https://developers.openai.com/api/docs/models/gpt-4o-mini-tts)
- Community estimates put this at about $0.015 per minute of audio. — [OpenAI community thread](https://community.openai.com/t/new-tts-api-pricing-and-gotchas/1150616); [Neowin](https://www.neowin.net/news/openai-announces-next-generation-audio-models-to-power-voice-agents/)
- The deprecation timeline:
  - `tts-1`, `tts-1-hd` and `gpt-4o-mini-tts`: notice 1 Oct 2026, shutdown 6 Jan 2027, replacement `gpt-realtime-2.1-mini`.
  - `whisper-1` and `gpt-4o-transcribe`: shutdown 26 Feb 2027, replacement `gpt-live-transcribe` or `gpt-transcribe`.
  - Source: [OpenAI deprecations](https://developers.openai.com/api/docs/deprecations)
- The replacement runs through the Realtime API and is not supported on `/v1/audio/speech`.
- The `instructions` parameter of `gpt-4o-mini-tts` steers accent, emotional range, intonation, impressions, speed, tone and whispering.
- There are 13 built-in voices; `marin` and `cedar` are recommended.
- Custom voices need a consent recording.
- The usage policy requires "a clear disclosure to end users that the TTS voice they are hearing is AI-generated".
- No word-level timestamps are mentioned.
- Source for the five points above: [OpenAI text-to-speech guide](https://developers.openai.com/api/docs/guides/text-to-speech)

**Google, Azure, Cartesia**
- Google Chirp 3: HD costs $30 per 1M characters, with the first 1M characters per month free. Billing must be enabled, and spaces and SSML tags count as characters. — [Google Cloud TTS pricing](https://cloud.google.com/text-to-speech/pricing). Figures come from localised copies of the page; the English table was cut off.
- Gemini TTS models:
  - `gemini-2.5-flash-tts` and `gemini-2.5-pro-tts` (single and multi-speaker).
  - `gemini-3.1-flash-tts-preview` (multi-speaker dialogue).
  - `gemini-2.5-flash-lite-preview-tts` (single speaker only).
  - All accept natural-language style prompts such as "Say the following in a friendly and amused way". There are 30 voices, and the examples use two speakers.
  - Token limits are 8,192 input and 16,384 output. No timestamps are described.
  - Source: [Google Gemini TTS docs](https://docs.cloud.google.com/text-to-speech/docs/gemini-tts)
- Azure Speech bills neural TTS per 1M characters with 0.5M characters free per month. HD voices are priced separately. Dollar figures were masked in the fetched pages. — [Azure Speech pricing](https://azure.microsoft.com/en-us/pricing/details/speech/)
- Cartesia (current model Sonic-3.6), 1 credit = 1 character:
  - Free: 20K credits, no commercial use.
  - Pro: $5/month for 100K credits, commercial use allowed.
  - Startup: $49 for 1.25M.
  - Scale: $299 for 8M.
  - Source: [Cartesia pricing](https://cartesia.ai/pricing)

**Local / open-source**
- Kokoro-82M has Apache-licensed weights and v1.0 has 54 voices across 8 languages. Install with `pip install kokoro>=0.9.2 soundfile` plus `espeak-ng`; it uses the `misaki` G2P library. The model card does not mention MPS or MLX. — [Kokoro-82M model card](https://huggingface.co/hexgrad/Kokoro-82M)
- Licences reported by secondary comparisons (verify each model card before shipping):
  - F5-TTS: the code is MIT but the weights are CC-BY-NC-4.0, so it is non-commercial.
  - Kokoro: Apache-2.0, with no voice cloning.
  - Dia (Nari Labs): Apache-2.0, two-speaker dialogue, described as "GPU only".
  - Chatterbox: MIT, but several sources say Resemble AI retired it in Aug 2026.
  - Piper: the original `rhasspy/piper` (MIT) is archived and development moved to `OHF-Voice/piper1-gpl` (GPL-3.0). Individual Piper voices carry their own licences.
  - Sources: [Cartesia: open-source TTS compared by licence](https://www.cartesia.ai/learn/open-source-tts); [Breakwave guide](https://breakwave.vercel.app/guides/open-source-text-to-speech); [Bitdoze](https://www.bitdoze.com/best-open-source-tts/); [AssemblyAI](https://www.assemblyai.com/blog/free-open-source-text-to-speech). These are aggregators, and they conflict on Chatterbox's retirement date.

**TikTok's built-in voices**
- TikTok's in-app TTS offers a library of AI voices, including the widely used "Jessie". — [Shopify: TikTok AI voice](https://www.shopify.com/blog/tiktok-ai-voice)
- Community projects call TikTok's TTS backend outside the app. MoneyPrinter's docs call the service "unofficial" and say it "may have rate limits or occasional downtime". — [tiktok-voice (GitHub)](https://github.com/Zain-Balkhi/tiktok-voice); [tiktok-tts (npm)](https://www.npmjs.com/package/tiktok-tts); [MoneyPrinter voice-synthesis docs](https://www.mintlify.com/FujiwaraChoki/MoneyPrinter/pipeline/voice-synthesis)
- MoneyPrinterTurbo defaults to "Edge TTS (free, no API key)". — [MoneyPrinterTurbo README](https://github.com/harry0703/MoneyPrinterTurbo)

### Inferences
- **Recommended voice:** ElevenLabs Text to Dialogue on a paid plan.
  - Cost: a 60-second story is roughly 900–1,100 characters, about $0.08–0.09 per take at the v4/v3 list price. Starter (75K characters for $6) covers about 60–70 one-minute takes a month; Creator ($22) covers about 250.
  - Re-rolls for bad takes are the hidden cost, so budget 2–3x.
- **Free iteration:** Kokoro locally for timing and editing drafts. It is commercially safe, but it has no emotion tags or cloning, so it suits narration better than dialogue.
- **Fallback for multi-speaker:** Gemini TTS (style prompts, two speakers) is the best second option. It returns no timestamps, so pair it with forced alignment.
- **Avoid:**
  - Any OpenAI Speech API integration: it stops working on 6 Jan 2027, three weeks after the date of these notes.
  - F5-TTS: non-commercial weights.
  - The unofficial TikTok TTS endpoints: no evidence of permission, and fragile.
  - Edge TTS used through unofficial access: the licence is unclear.
- **If the "TikTok voice" look is wanted:** the human can apply TikTok's own TTS in the app after a draft upload (see Posting automation). That keeps it inside TikTok's terms.

### Gaps
- Exact Azure Neural and HD per-million prices, and Gemini TTS per-token prices: masked on the pages fetched.
- Pricing and audio quality of `gpt-realtime-2.1-mini` for offline narration: not found.
- Whether Cartesia returns word timestamps: its docs redirected to a login page.
- The ElevenLabs Voice Library addendum's terms for commercial use of community voices: not retrieved.
- TikTok's terms on programmatic use of its TTS: no primary source found either way.
- No 2026 blind-listening benchmark comparing dialogue expressiveness across these engines was found.

## Timing: how to get word-level timestamps for captions (ElevenLabs with-timestamps, whisper.cpp, WhisperX, stable-ts) on Apple Silicon

### Takeaway
We already have the script, so use forced alignment of known text rather than transcription: it can never mis-hear a word. The options are the ElevenLabs forced-alignment endpoint (word-level, with a loss score), the character-level alignment from TTS with-timestamps (group characters into words yourself), or stable-ts `align()` locally on MLX. whisper.cpp word timing (`-ml 1`) is marked experimental. WhisperX falls back to CPU on Apple Silicon unless you use an MLX fork.

### Cited Findings
- **ElevenLabs with-timestamps.** `POST /v1/text-to-speech/{voice_id}/with-timestamps` returns `audio_base64` plus `alignment` and `normalized_alignment`. Each holds parallel arrays: `characters`, `character_start_times_seconds` and `character_end_times_seconds`. Timings are character-level; there are no word timings. — [ElevenLabs convert-with-timestamps reference](https://elevenlabs.io/docs/api-reference/text-to-speech/convert-with-timestamps)
- **ElevenLabs forced alignment.** `POST /v1/forced-alignment` takes an audio `file` (up to 1 GB) and a `text` transcript. It returns `characters` and `words`, each with start and end seconds (and a per-word `loss`), plus an overall `loss`. Diarisation is not supported. — [ElevenLabs forced-alignment reference](https://elevenlabs.io/docs/api-reference/forced-alignment/create)
- **Remotion converters.** Remotion ships `elevenLabsTranscriptToCaptions()` in `@remotion/elevenlabs`. It also has `toCaptions()` in `@remotion/install-whisper-cpp` and `@remotion/whisper-webgpu`, and `openAiWhisperApiToCaptions()` in `@remotion/openai-whisper`. All produce the shared `Caption` type. — [Remotion captions API](https://www.remotion.dev/docs/captions/api)
- **whisper.cpp.**
  - Licence: MIT. It treats Apple Silicon as "first-class" (NEON, Accelerate, Metal, and Core ML for the encoder on the Neural Engine).
  - `-ml 1` gives word-level timestamps (marked experimental).
  - `-owts` writes an ffmpeg karaoke script.
  - Source: [whisper.cpp README](https://github.com/ggml-org/whisper.cpp)
- **Robustness of Whisper word timings.** Whisper-based word timestamps "lack robustness because Whisper models have not been trained to output meaningful timestamps after each word". — [whisper-timestamped README](https://github.com/linto-ai/whisper-timestamped)
- **WhisperX on Apple Silicon.** WhisperX uses wav2vec2 forced alignment, but on Apple Silicon it is "configured to use CPU … due to compatibility issues". — [OpenTranscribe issue #48](https://github.com/attevon-llc/OpenTranscribe/issues/48)
- **MLX forks of WhisperX.** `whispermlx` replaces WhisperX's inference backend with mlx-whisper. `mlx-whisperx` uses mlx-whisper and then optionally applies WhisperX alignment and pyannote diarisation. — [whispermlx](https://github.com/kalebjs/whispermlx); [mlx-whisperx (PyPI)](https://pypi.org/project/mlx-whisperx/)
- **stable-ts 2.19.1.**
  - `model.align()` aligns known plain text to audio at word level, "faster than transcribing".
  - Backends: MLX (`stable-ts[mlx]`, `load_mlx_whisper()`, CLI `-mlx`), faster-whisper and Hugging Face.
  - Outputs: JSON, SRT/VTT with word timestamps, and ASS with word highlighting or karaoke-style fill.
  - Source: [stable-ts on PyPI](https://pypi.org/project/stable-ts/)
- **Remotion TikTok template.** It downloads whisper.cpp and the roughly 1.5 GB `medium.en` model on first run of `node sub.mjs`. — [remotion-dev/template-tiktok](https://github.com/remotion-dev/template-tiktok)
- **This Mac's tooling.** `whisper-cli` is not installed. `node`, `uv` and `ffmpeg` (Homebrew) are present. Verified locally with `which` on 14 Dec 2026.

### Inferences
- **Default:** take character timings from the TTS call (with-timestamps) or call forced alignment on the final mixed dialogue. Then group characters into words by whitespace in a small pure function, which is easy to unit-test.
- **Fully local and free:** `uv add stable-ts[mlx]` and call `model.align(audio, script_text)`. This keeps both cost and wrong words at zero.
- **Use transcription (whisper.cpp or WhisperX) only** when the audio is not ours, for example a human voice-over recorded without a script.

### Gaps
- No measured comparison of word-boundary accuracy (ms error) between ElevenLabs alignment, stable-ts and WhisperX on Apple Silicon was found. Benchmark on our own audio.
- ElevenLabs credit cost of the forced-alignment endpoint: not stated on the reference page.

## Captions: rendering animated word-by-word captions programmatically (ASS/libass + ffmpeg, Remotion captions, MoviePy); common fonts and their licences

### Takeaway
There are two practical routes:
- **Remotion.** `@remotion/captions` → `createTikTokStyleCaptions()` produces caption "pages", styled with React and CSS. This is most flexible for pops, bounces and per-word colour, and easy for agents to write.
- **ASS subtitles burned in with ffmpeg's `ass`/`subtitles` filter.** This is fast and scriptable from Python; stable-ts can write karaoke ASS directly. However, the Homebrew ffmpeg on this Mac has no libass and no drawtext, so it needs the `homebrew-ffmpeg` tap build.

MoviePy works but is slower and lightly maintained. For fonts, prefer SIL OFL faces; the popular "The Bold Font" and Komika Axis have unclear or personal-only licences.

### Cited Findings
- **`@remotion/captions`.** It provides `parseSrt()`, `parseVtt()`, `serializeSrt()`, `serializeVtt()`, `createTikTokStyleCaptions()` and the `Caption` type. — [Remotion captions API](https://www.remotion.dev/docs/captions/api)
- **Remotion caption features.** Captions are styled with HTML/CSS. Remotion offers caption presets ("Elements"), editing of page breaks, and export as burned-in video or `.srt`. — [Remotion captions overview](https://www.remotion.dev/docs/captions/)
- **TikTok template.** `remotion-dev/template-tiktok` is a ready template for "TikTok-style captions with Whisper.cpp". You preview with `npm run dev` and render with `npx remotion render`. — [template-tiktok](https://github.com/remotion-dev/template-tiktok)
- **stable-ts ASS output.** stable-ts writes ASS with word highlighting (configurable highlight colour) and karaoke-style progressive fill. — [stable-ts](https://pypi.org/project/stable-ts/)
- **This Mac's ffmpeg build.** The Homebrew ffmpeg is version 9.1. Its configure flags have no `--enable-libass` or `--enable-libfreetype`, and `ffmpeg -filters` lists no `ass`, `subtitles` or `drawtext` filter, so ASS burn-in is impossible with this build. Verified locally with `ffmpeg -version` and `ffmpeg -filters` on 14 Dec 2026.
- **ffmpeg builds with libass.** The `homebrew-ffmpeg/ffmpeg` tap's default build includes fontconfig, freetype and libass. Install it with `brew tap homebrew-ffmpeg/ffmpeg && brew install homebrew-ffmpeg/ffmpeg/ffmpeg`. It conflicts with an installed core `ffmpeg`. — [homebrew-ffmpeg tap](https://github.com/homebrew-ffmpeg/homebrew-ffmpeg). A core `ffmpeg-full` formula also exists: [formulae.brew.sh/ffmpeg-full](https://formulae.brew.sh/formula/ffmpeg-full). I did not check its libraries.
- **MoviePy.** Version 2.2.1 (21 May 2025), MIT licence. v2 introduced "major breaking changes" and v1 is unmaintained. The project page asks for maintainers and says MoviePy is slower than calling ffmpeg directly. — [MoviePy on PyPI](https://pypi.org/project/moviepy/)
- **"The Bold Font".** Listed as "Free for Personal Use"; "for commercial use, purchasing or donating may be required". — [CufonFonts: The Bold Font](https://www.cufonfonts.com/font/the-bold-font)
- **Komika Axis.** Sources conflict:
  - Font Squirrel shows the Apostrophic Labs licence, which bars modification and re-release without written permission: [Font Squirrel licence page](https://www.fontsquirrel.com/license/Komika-Axis).
  - Another site says "Free for personal use" and names a different designer: [DesignBeep](https://designbeep.com/2026/01/11/komika-axis-font/).

### Inferences
- **Pick Remotion for captions** if Remotion is the editor (see Editing and assembly). The `Caption[]` from alignment feeds `createTikTokStyleCaptions()` directly, and an agent can write per-word scale "pop" and colour in a React component.
- **If staying ffmpeg-only:** generate ASS from the word timings, using `\k`/`\kf` karaoke tags or one event per word with `\t` scale transforms. Then burn in with a libass-enabled ffmpeg, keeping captions inside the safe zone (see Loudness and export).
- **Fonts:** use SIL OFL Google Fonts (commonly Montserrat ExtraBold/Black, Anton, Bangers, Luckiest Guy), which can be bundled with the project. Avoid "The Bold Font" and Komika Axis unless a commercial licence is bought.

### Gaps
- The OFL status of Montserrat, Anton and Bangers was not confirmed in this session; the Google Fonts licence page returned no body text. Verify each family's `OFL.txt`.
- The exact options of `createTikTokStyleCaptions()` (for example `combineTokensWithinMilliseconds`) were not on the fetched API index page.
- Which fonts are actually most common on viral Roblox story channels: no data found.

## Editing and assembly: Remotion vs ffmpeg filtergraphs vs MoviePy vs CapCut/DaVinci Resolve scripting; driving zoom punches, shakes, freeze frames, transitions and SFX hits from a timeline JSON

### Takeaway
Remotion is the best fit for an agent-driven editor. A timeline JSON becomes React props, and effects are just interpolations. A team of two qualifies for the free licence (companies of up to 3 people), and it renders locally on the Mac. ffmpeg filtergraphs can do everything (`zoompan`, `xfade`, `tpad`, `adelay`+`amix`), but long expressions are brittle for agents to edit; use ffmpeg for audio and final encode. DaVinci Resolve's API is Studio-only (the free version lost Python scripting in 21.1). CapCut has no official API, and its draft-file hacks are fragile and possibly against its terms.

### Cited Findings
- **Remotion free licence.** It covers individuals and companies of up to 3 people. Companies with a headcount of 4 or more need a Company Licence, and from 5.0 contractors, freelancers and founders count toward headcount. — [Remotion license pricing](https://www.remotion.dev/docs/license/pricing.md); [Remotion 5.0 licence changes](https://www.remotion.dev/docs/license/5-0-changes.md)
- **Remotion Company Licence.**
  - "Creators": $25/month per seat, for manual creation including "with AI agents and Remotion Studio".
  - "Automators": $0.01 per render in blocks of 1,000, with a $100 monthly minimum, for batch or automated video products.
  - Enterprise: from $500/month.
  - Source: [Remotion license pricing](https://www.remotion.dev/docs/license/pricing.md)
- **Remotion 5.0 changes.** Automators must report render counts (minimal telemetry). The $100 minimum was dropped so that "Remotion now starts at $25/month". — [Remotion 5.0 licence changes](https://www.remotion.dev/docs/license/5-0-changes.md). This partly conflicts with the pricing page's $100 Automators minimum; it likely applies to Creators only.
- **ffmpeg on this Mac (9.1, Homebrew).**
  - Filters present: `loudnorm`, `sidechaincompress`, `xfade`, `zoompan`.
  - Hardware encoders present: `h264_videotoolbox`, `hevc_videotoolbox` and the AudioToolbox `aac_at` encoder, plus `libx264` and `libx265`.
  - Verified locally with `ffmpeg -filters` and `ffmpeg -encoders` on 14 Dec 2026.
- **MoviePy:** slower than raw ffmpeg; v1 unmaintained. — [MoviePy on PyPI](https://pypi.org/project/moviepy/)
- **DaVinci Resolve 21.1.** Blackmagic "moved the ability to script in Python to the Studio version", and the free edition keeps only limited Lua. — [Puget Systems on Resolve 21.1 scripting changes](https://www.pugetsystems.com/?p=49790)
- **Resolve external scripting.** External scripting (for example pydavinci, or `fuscript` from the command line) has long required Resolve Studio. — [pydavinci README](https://github.com/pedrolabonia/pydavinci); [Blackmagic forum](https://forum.blackmagicdesign.com/viewtopic.php?p=438043)
- **CapCut:**
  - There is no official CapCut editing or rendering API. A secondary source says CapCut's terms ban using "automated scripts … to interact with the Services". — [Wireflow: CapCut API](https://www.wireflow.ai/blog/capcut-api). This is secondary and the terms were not verified.
  - Unofficial tools (pyJianYingDraft, CapCutAPI/VectCutAPI, capcut-mate) generate `draft_content.json` drafts. In newer CapCut versions (for example 10.8), that file "is often not a plain-text JSON". — [pyJianYingDraft docs](https://docsearch.algolia.com/mcp/docs/repo/guanyixuan/pyjianyingdraft); [capcut-mate](https://github.com/Hommy-master/capcut-mate)

### Inferences
- **Timeline JSON shape:** `{ clips: [{src, in, out, start}], lines: [{speaker, audio, start, words: Caption[]}], fx: [{type: "punch"|"shake"|"freeze"|"transition"|"sfx", at, dur, params}] }`. Keep the timing maths as pure functions with unit tests.
- **Effects in Remotion** (component names from Remotion's docs as recalled; not re-verified in this session):
  - Zoom punch: `interpolate()` or `spring()` on `scale` around `fx.at`.
  - Shake: a seeded noise offset on `translate`, from `@remotion/noise`.
  - Freeze frame: `<Freeze frame={…}>`.
  - Transitions: `@remotion/transitions` `<TransitionSeries>`.
  - SFX hits: `<Audio>` placed in a `<Sequence from={fx.at}>`.
- **The same effects in ffmpeg:**
  - Zoom punch: `zoompan`, or `scale`+`crop` with `t`-based expressions.
  - Shake: `crop` with `x=…+A*sin(…)`.
  - Freeze frame: `tpad=stop_mode=clone`, or trim plus `loop`.
  - Transitions: `xfade=transition=…:duration=…:offset=…`.
  - SFX hits: `adelay` + `amix`.
  - An agent would generate the filtergraph from the JSON. It works, but debugging is harder.
- **Hybrid recommendation:** Remotion for picture and captions (one render), then ffmpeg for audio ducking, loudness and final encode. Remotion can also do the audio, but loudness normalisation is easiest in ffmpeg.
- **Do not plan on Resolve** (it would need a paid Studio licence) **or CapCut automation.**

### Gaps
- Remotion render speed for a 60-second 1080×1920 video on an Apple Silicon Mac: no benchmark found.
- The exact Remotion APIs for Freeze, transitions and noise were not re-fetched in this session; check the current docs before building.
- Whether the Resolve Studio API exposes full render-queue control: not confirmed.

## Music and sound effects: royalty-free or licensed sources (YouTube Audio Library, Pixabay, Epidemic Sound, Artlist, freesound), AI music commercial use in 2026, and trending platform sounds

### Takeaway
For a hobby team posting to TikTok, Reels and Shorts, the cleanest options are:
- A subscription (Epidemic Sound Creator or Artlist Music & SFX Social, both about $10/month billed annually), which clears one channel per platform.
- Or CC0 sources: freesound CC0 SFX, and Pixabay with no attribution.

YouTube Audio Library tracks are cleared for YouTube; use outside YouTube is unclear except for CC-BY tracks. Suno paid plans grant commercial rights; Udio disabled downloads. ElevenLabs Music is commercial on Starter and above. Trending sounds cannot be attached through any posting API, so they must be added by a human in the app.

### Cited Findings
- **YouTube Audio Library.**
  - Creative Commons tracks must credit the artist in the video description. — [YouTube Help: Audio Library](https://support.google.com/youtube/answer/3376882)
  - Adobe says the library is cleared for YouTube only. — [Adobe music licensing FAQ](https://helpx.adobe.com/premiere/mobile/add-audio/music-licensing-faq.html)
  - A licensing guide says standard-licence tracks are limited to YouTube while CC-BY tracks may be used elsewhere with credit. — [LicenseOrg: YouTube Audio Library](https://licenseorg.com/guide/music-audio/youtube-audio-library)
- **Pixabay Content License.**
  - Free to use and modify, with no attribution required.
  - Prohibited: standalone redistribution "where no creative effort has been applied", use as a trademark, and misleading uses.
  - It also says: "It is your responsibility to check whether you require the consent of a third party". The summary page does not mention Content ID.
  - Source: [Pixabay licence summary](https://pixabay.com/service/license-summary/)
- **Epidemic Sound Creator plan.**
  - Covers social media, web and podcasts, with one monetised channel per platform; 55,000+ tracks and 250,000+ sound effects.
  - Content published during the subscription stays cleared if channels were safelisted. Content published after it ends is not cleared. — [Epidemic Sound Creator plan](https://www.epidemicsound.com/our-plans/personal-subscription/)
  - Price: Personal $9.99/month, Personal Pro $14.99, Commercial $49.99 (third-party check, June 2026). — [Creator Stack Club review](https://www.creatorstackclub.com/software/epidemic-sound). Sources conflict on prices.
- **Artlist Music & SFX Social.**
  - Price: $9.99/month billed annually or $14.99 monthly; clears and monetises 1 channel per social platform, including TikTok. — [Artlist pricing](https://artlist.io/page/pricing)
  - Limits: no client, commercial or ads use. — [Artlist help center](https://help.artlist.io/hc/en-us/articles/29559573229725)
- **freesound licences.**
  - CC0: no credit, commercial use allowed.
  - CC BY: commercial use with credit.
  - CC BY-NC: no commercial use.
  - The legacy Sampling+ licence remains on some old uploads. Freesound can generate an attribution list.
  - Sources: [freesound FAQ](https://freesound.org/help/faq); [Creative Commons: Freesound 2.0 retiring sampling licenses](https://creativecommons.org/2011/09/12/celebrating-freesound-2-0-retiring-sampling-licenses/)
- **ElevenLabs Music API.** $0.15/minute (plus $1.50 per finetune), tracks up to 5 minutes, commercial licensing on Starter and above. — [ElevenLabs API pricing](https://elevenlabs.io/pricing/api). On the free plan, outputs may not be used commercially. — [Eleven Music terms](https://elevenlabs.io/eleven-music-model-specific-terms)
- **Suno and Udio (secondary sources, mostly mid-2026):**
  - Warner settled with Suno in Nov 2025, moving from "ownership" language to a commercial licence.
  - Suno Pro ($10/month) and above grant commercial rights with downloads.
  - UMG settled with Udio in Oct 2025, after which Udio disabled downloads, even for its $30 Pro plan.
  - UMG and Sony litigation against Suno continues (a motion to add 61,026 works; dispositive motions reset to April 2027).
  - Sources: [Dubspot: AI music licensing 2026](https://blog.dubspot.com/ai-music-licensing-explained-2026); [AI Vortex case timeline](https://www.aivortex.io/legal/ai-case-law/suno-udio-music-ai/); [OpusClip April 2026](https://www.opus.pro/blog/ai-music-news-april-2026); [Versely](https://www.versely.studio/blog/music-licensing-after-settlements). They conflict on whether Warner also settled with Udio.
- **Trending sounds and posting APIs:**
  - TikTok's upload-to-drafts flow sends the video to the creator's inbox, and the creator "continue[s] the editing flow in TikTok" to complete the post, where sounds are chosen. — [TikTok: upload content](https://developers.tiktok.com/doc/content-posting-api-get-started-upload-content)
  - The only music option in the API is `auto_add_music` for photo posts in Direct Post mode. — [TikTok photo post reference](https://developers.tiktok.com/doc/content-posting-api-reference-photo-post)
  - Direct Post apps must show "By posting, you agree to TikTok's Music Usage Confirmation". — [TikTok content sharing guidelines](https://developers.tiktok.com/doc/content-sharing-guidelines)
  - Instagram's API states "Music tagging is only available for original audio". — [Instagram IG User media reference](https://developers.facebook.com/docs/instagram-platform/instagram-graph-api/reference/ig-user/media)
  - A YouTube Short longer than 1 minute with an active Content ID claim "will be blocked globally". — [YouTube Help: Shorts up to 3 minutes](https://support.google.com/youtube/answer/15424877)

### Inferences
- **Lowest cost:** freesound CC0 for SFX (whooshes, hits, risers), plus Pixabay or a CC0 music pack. Keep a `credits.json` per video anyway.
- **Best value if music matters:** one Epidemic Sound or Artlist Social subscription. Safelist the channels before the first post.
- **AI music:** ElevenLabs Music on the same Starter or Creator plan as the TTS is the simplest commercially clear option, since it needs no second vendor. Suno Pro works but carries legal uncertainty. Avoid Udio, since it has no downloads.
- **Trending sounds:** the pipeline exports two masters, one with our music bed and one voice-plus-SFX-only. The human picks the "no music" master when adding a trending sound in the app. Upload-to-drafts makes this natural.

### Gaps
- Whether Pixabay music triggers Content ID claims on YouTube or TikTok: not addressed in Pixabay's summary, and no primary source found.
- Official Epidemic Sound and Artlist list prices for Dec 2026: third-party figures only for Epidemic.
- Whether YouTube Audio Library standard-licence tracks are permitted on TikTok: no official statement found.

## Loudness and export: LUFS targets, ducking, and per-platform export specs (resolution, fps, codec, bitrate, maximum length, safe zones)

### Takeaway
No platform publishes an official loudness target. The common rule of thumb is -14 LUFS integrated with a -1 dBTP ceiling, and sources range from -9 to -16. ffmpeg's `loudnorm` defaults (-24 LUFS, -2 dBTP) must be overridden. Duck the music under the voice with `sidechaincompress`.

Export 1080×1920 at 30 fps, H.264 (yuv420p, closed GOP), AAC 48 kHz, with `+faststart`; this meets Instagram's published API specs (≤25 Mbps, ≤300 MB, 3 s–15 min). Length limits are 3 minutes for Shorts and 15 minutes for Reels via the API; TikTok depends on the account. Keep captions inside roughly the central 900×1400 px.

### Cited Findings
- **Loudness targets.** No official TikTok or Instagram target exists. The most-cited figure is -14 LUFS with -1 dBTP; others quote -9 to -12 or about -16. — [Fora Soft: LUFS targets per platform 2026](https://www.forasoft.com/learn/audio-for-video/articles-audio/lufs-targets-per-platform-2026); [DEV: the -14 LUFS standard](https://dev.to/arthurvalle1_a2586dd2b4bc/mastering-for-reels-tiktok-and-youtube-shorts-the-lufs-14-standard-2ck5); [OpenClip: normalization targets](https://openclip.app/learn/audio-normalization). These are all vendor or blog sources.
- **browser-use's `video-use`.** It normalises to -14 LUFS, -1 dBTP, LRA 11. — [video-use loudness notes](https://instagit.com/browser-use/video-use/social-media-loudness-normalization-targets.md)
- **ffmpeg `loudnorm` options.**
  - Defaults: I=-24 (range -70 to -5), LRA=7, TP=-2.
  - Two-pass support: `measured_I`, `measured_LRA`, `measured_TP` and `measured_thresh` inputs, `print_format=json`, and `linear=true` by default.
  - `sidechaincompress` (AA->A) is present.
  - Verified locally with `ffmpeg -h filter=loudnorm` (ffmpeg 9.1) on 14 Dec 2026.
- **Instagram Reels API specs.**
  - Container: MOV/MP4 with no edit lists and the moov atom at the front.
  - Video: HEVC or H.264, progressive, closed GOP, 4:2:0; 23–60 fps; max 1920 columns; aspect 9:16 recommended; VBR max 25 Mbps.
  - Audio: AAC, 48 kHz max, 128 kbps.
  - Duration and size: 3 s–15 min; max 300 MB.
  - Source: [Instagram IG User media reference](https://developers.facebook.com/docs/instagram-platform/instagram-graph-api/reference/ig-user/media)
- **YouTube Shorts.** Square or vertical, up to three minutes. — [YouTube Help](https://support.google.com/youtube/answer/15424877)
- **TikTok API.**
  - Accepts `video/mp4`, `video/quicktime` and `video/webm`; chunked upload is supported. — [TikTok upload reference](https://developers.tiktok.com/doc/content-posting-api-reference-upload-video)
  - MP4 with H.264 is given as a supported format. The example `max_video_post_duration_sec` is 300; the real value comes per creator from the creator-info endpoint. — [TikTok Content Posting get started](https://developers.tiktok.com/doc/content-posting-api-get-started)
- **Safe zones (all approximate, reverse-engineered from app UIs):**
  - A "universal" safe zone of 900×1400 px centred in 1080×1920, with a bottom margin of 250–370 px. — [AdaptlyPost safe zones 2026](https://adaptlypost.com/blog/social-media-safe-zones-2026-complete-guide)
  - TikTok: a central 900×1492 safe area with the top 108 px blocked. — [ManyPixels TikTok specs](https://www.manypixels.co/blog/social-media-design/tiktok-ad-specs)
  - TikTok publishes downloadable safe-zone templates on its ad-specs page. — [AdMake: vertical video dimensions 2026](https://admakeai.com/blog/vertical-video-dimensions-2026)
- **1080×1920 consensus.** Guides agree on 1080×1920 (9:16) as the upload target for all three platforms. — [AdMake](https://admakeai.com/blog/vertical-video-dimensions-2026); [Hopper HQ](https://www.hopperhq.com/blog/tiktok-dimensions/)

### Inferences
- **Audio chain:** voice stems → `sidechaincompress` with music as the main input and voice as the sidechain → `amix` with SFX → two-pass `loudnorm=I=-14:TP=-1:LRA=11`, first pass with `print_format=json`, second with the `measured_*` values.
  - Starting points for the compressor: threshold about 0.05, ratio 8, attack 5 ms, release 250–400 ms. Or simply lower the music bed by about 12–18 dB under speech using the word timings already in hand.
  - These are typical starting values, not sourced specs; tune by ear.
- **One export profile for all three platforms:** `-c:v libx264 -profile:v high -pix_fmt yuv420p -r 30 -g 60 -bf 2 -crf 18 -maxrate 15M -bufsize 30M -c:a aac -ar 48000 -b:a 192k -movflags +faststart`.
  - `libx264` gives better quality per bit than `h264_videotoolbox`, which is faster.
  - Note that Instagram's spec says 128 kbps audio, so 128k is the conservative choice.
- **Caption placement:** captions at about 55–70% of frame height, horizontally within x 90–990, clear of the bottom 370 px and the top 110–200 px. This is a pure function worth unit-testing.

### Gaps
- No official LUFS figure from TikTok, Meta or YouTube was found.
- No primary TikTok source for its maximum upload length or file size in Dec 2026: secondary sources claim 60 minutes and 10 GB on desktop. Use the per-creator `max_video_post_duration_sec`.
- Official per-platform safe-zone pixel values: only TikTok's ad templates exist, and they were not fetched.

## Posting automation: TikTok Content Posting API, Instagram Graph API for Reels, YouTube Data API for Shorts; schedulers; is human-in-the-loop draft upload the sensible default?

### Takeaway
Yes, draft upload with a human in the loop is the sensible default.
- **TikTok Direct Post** from an unaudited app can only post `SELF_ONLY` (private) to accounts that are themselves private, for up to 5 users a day. The audit requires a broad-audience app, which a two-person internal tool is not. The upload-to-drafts flow (`video.upload`) puts the video in the creator's TikTok inbox to finish in the app, which is also where trending sounds get added.
- **Instagram** needs a professional (Business or Creator) account and `instagram_business_content_publish`, and the video must be at a public URL, or uploaded resumably when using Facebook Login.
- **YouTube** uploads cost 1 unit from a dedicated 100-uploads-per-day bucket, and the current guide says unverified projects are no longer forced private (a reversal worth verifying).
- **Buffer and Metricool** have APIs that cover TikTok and Reels and avoid each platform's app review, at the cost of a subscription.

### Cited Findings
**TikTok**
- Direct Post needs `video.publish` approval and the Direct Post configuration. "All content posted by unaudited clients will be restricted to private viewing mode." — [TikTok Content Posting get started](https://developers.tiktok.com/doc/content-posting-api-get-started)
- Unaudited clients:
  - "can allow up to 5 users to post in a 24 hour window".
  - "All user accounts … must be set to private at the time of posting".
  - Posts are `SELF_ONLY` only.
  - Source: [TikTok content sharing guidelines](https://developers.tiktok.com/doc/content-sharing-guidelines)
- The daily cap is "typically around 15 posts per day/creator account" across all Direct Post clients. — [TikTok content sharing guidelines](https://developers.tiktok.com/doc/content-sharing-guidelines)
- The audit requires apps "intended for a broad audience, not just test use or internal team use". — [TikTok content sharing guidelines](https://developers.tiktok.com/doc/content-sharing-guidelines)
- Direct Post UX rules: show a preview, the user must pick privacy manually with no default, comment/duet/stitch are off by default, a commercial-content disclosure toggle, and express consent before upload. — [TikTok content sharing guidelines](https://developers.tiktok.com/doc/content-sharing-guidelines)
- Upload-to-drafts:
  - Uses `POST /v2/post/publish/inbox/video/init/` with the `video.upload` scope.
  - Limits: 6 requests per minute per user token; "at most 5 pending shares within any 24-hour period" (error `spam_risk_too_many_pending_share`); `upload_url` expires after 1 hour.
  - Source: [TikTok upload reference](https://developers.tiktok.com/doc/content-posting-api-reference-upload-video)
- The upload-to-drafts page requires approval of the `video.upload` scope and says users "must click on inbox notifications to continue the editing flow in TikTok and complete the post". It does not mention an audit. — [TikTok: upload content](https://developers.tiktok.com/doc/content-posting-api-get-started-upload-content)

**Instagram**
- Requires an Instagram professional account. With Instagram Login the permissions are `instagram_business_basic` and `instagram_business_content_publish` (on `graph.instagram.com`); with Facebook Login they are `instagram_basic` and `instagram_content_publish`, plus Page permissions. — [Instagram content publishing](https://developers.facebook.com/docs/instagram-platform/content-publishing)
- Publishing flow: create a container with `media_type=REELS` and `video_url`, then call `media_publish`.
- The video must be at a public URL, or sent by resumable upload to `rupload.facebook.com`, which is only for Facebook Login for Business apps.
- Rate limit: "100 API-published posts" per rolling 24 h (the carousel section says 50, so the page is inconsistent). Check `/<IG_ID>/content_publishing_limit`.
- Source for the three points above: [Instagram content publishing](https://developers.facebook.com/docs/instagram-platform/content-publishing)

**YouTube**
- `videos.insert` "uses the dedicated Video Uploads quota bucket": 1 unit per call, with default limits of 100 uploads per day and 100 per minute per project. Max file 256 GiB; scope `youtube.upload` (among others). — [YouTube videos.insert reference](https://developers.google.com/youtube/v3/docs/videos/insert); [quota calculator](https://developers.google.com/youtube/v3/determine_quota_cost)
- Older documentation said 1,600 units per upload out of 10,000 a day; the current pages supersede it.
- The upload guide says: "Videos uploaded from unverified API projects aren't restricted to private viewing mode", and an API Compliance Audit is not needed to upload public or unlisted videos. — [YouTube uploading a video guide](https://developers.google.com/youtube/v3/guides/uploading_a_video). This reverses the private-only rule for unverified projects that applied from July 2020, per prior knowledge not re-verified in this session.
- The sample uses a Desktop OAuth client stored as `client_secrets.json` and caches tokens in `token.json`. — [YouTube uploading a video guide](https://developers.google.com/youtube/v3/guides/uploading_a_video)
- Shorts are square or vertical videos up to 3 minutes. — [YouTube Help](https://support.google.com/youtube/answer/15424877)

**Schedulers**
- Buffer describes itself as an official API partner for Instagram and TikTok. A June 2026 case study schedules Reels and TikToks through one GraphQL mutation. — [Buffer for developers](https://buffer.com/made-for/developers); [Buffer case study](https://buffer.com/resources/coding-kitty-case-study/)
- Buffer's roadmap lists TikTok content-disclosure settings as unsupported. — [Buffer API roadmap](https://developers.buffer.com/roadmap)
- A third party says Buffer's GraphQL API uses personal API keys, with third-party OAuth not yet enabled. — [Zernio on the Buffer API](https://zernio.com/blog/buffer-api)
- Metricool's REST API schedules to TikTok and Instagram with an account token, but "some planner features are unavailable through the API". — [Metricool API guide](https://help.metricool.com/basic-guide-for-api-integration-r97af.md); [Metricool publishing requirements](https://help.metricool.com/scheduling-and-publishing-options-and-requirements-crtqp)
- No public Later developer API was found.

### Inferences
- **Recommended default:**
  1. The pipeline writes `out/<slug>/{tiktok,reels,shorts}.mp4` plus `caption.txt` and `credits.json`.
  2. The human reviews the MP4 locally.
  3. Each platform's upload:
     - TikTok: upload to drafts through a sandboxed TikTok app with `video.upload`. This is below the 5-pending-shares-per-day limit for two people, and the human adds trending sound or TikTok TTS in the app, then posts.
     - YouTube: upload as `private` with title and description via `videos.insert`; the human flips it to public.
     - Instagram: post manually, or via Buffer.
- **Why not more automation:** full auto-posting gains little for two hobbyists. TikTok's audit is designed for public apps, and draft review catches TTS glitches and caption errors.
- **A scheduler** (Buffer or Metricool) is worth it only if the human wants one queue for all three platforms. It avoids Meta and TikTok app review entirely.
- **Secrets** (for example `ELEVENLABS_API_KEY`, TikTok client secret, Google `client_secrets.json` and `token.json`, Meta tokens):
  - Store them in the macOS Keychain and read them into environment variables at run time, for example `security find-generic-password -s elevenlabs -w`. Or keep a `.env` that lives outside the repo, or in `.gitignore`.
  - Keep OAuth token caches under `~/Library/Application Support/<tool>/`, not in the repo.
  - The project's AGENTS.md already forbids secrets in any file.
  - The `security` CLI usage here is from general knowledge, not re-fetched.

### Gaps
- Whether TikTok's `video.upload` scope requires any review beyond sandbox, or has limits beyond 5 pending shares, for an unaudited app: the docs fetched do not say.
- Whether the YouTube "unverified projects are not restricted" statement is a deliberate 2026 policy change: no announcement was found.
- Exact Dec 2026 prices for Buffer, Metricool and Later plans, and which plan unlocks API access: not retrieved.

## Precedent: open-source "AI shorts generator" projects and what to reuse or learn

### Takeaway
MoneyPrinterTurbo (MIT, about 149k stars, Python + ffmpeg, Apple Silicon build) is the most mature reference for the Python and ffmpeg route. It shows a provider-pluggable TTS layer and two caption-timing modes (TTS timestamps or faster-whisper). short-video-maker (MIT, archived) is the closest match to our proposed stack: Remotion, Kokoro, whisper.cpp, and an MCP server for agents. Remotion's `template-tiktok` is a direct starting point for captions. ShortGPT's licence is ambiguous, so do not copy from it. None of these supports bringing your own gameplay clips well; short-video-maker explicitly cannot.

### Cited Findings
- **MoneyPrinterTurbo.**
  - MIT licence; about 149.2k stars.
  - Python 3.11+ and ffmpeg; WebUI, API, CLI and AI-agent access.
  - TTS: Edge TTS (default), Azure, Gemini, MiniMax, ElevenLabs, Chatterbox, Kokoro, Fish Audio, VoxCPM and others.
  - Subtitles: `edge` (TTS timestamps, the default) or `whisper` (faster-whisper `large-v3`).
  - Output: 1080×1920 vertical.
  - Mac: a macOS 14+ Apple Silicon desktop build.
  - Source: [MoneyPrinterTurbo README](https://github.com/harry0703/MoneyPrinterTurbo)
- **short-video-maker.**
  - Archived ("feel free to fork it!"); MIT licence.
  - Stack: Remotion with kokoro-js TTS, whisper.cpp captions, Pexels backgrounds and ffmpeg.
  - Interfaces: an MCP server (`create-short-video`, `get-video-status`) and a REST API.
  - English only; you "cannot supply your own footage".
  - Requirements: 3–4 GB RAM; Kokoro and Remotion run on CPU; runs on Mac via npm with Homebrew ffmpeg and Node 22+.
  - Source: [short-video-maker README](https://github.com/gyoridavid/short-video-maker)
- **Remotion `template-tiktok`.** whisper.cpp captions through `sub.mjs`; render with `npx remotion render`; the README warns that "for some entities a company license is needed". — [template-tiktok](https://github.com/remotion-dev/template-tiktok)
- **ShortGPT licence.** Aggregators list it as MIT, but a mirrored LICENSE file describes a company licence with a 10% revenue share for some for-profits. — [Ecosyste.ms entry](https://awesome.ecosyste.ms/projects/github.com%2FRayVentura%2FShortGPT); [HF mirror LICENSE](https://huggingface.co/spaces/AchyuthGamer/ShortGPT/blob/515ea86cfc90df49714a608e6c1c4a9b6500847b/LICENSE). Unresolved; the official repo's LICENSE was not checked.
- **CapCut draft generators** (pyJianYingDraft, CapCutAPI/VectCutAPI, capcut-mate) exist as unofficial precedents for "agent writes a CapCut project". — [capcut-mate](https://github.com/Hommy-master/capcut-mate); [pyJianYingDraft docs](https://docsearch.algolia.com/mcp/docs/repo/guanyixuan/pyjianyingdraft)
- **browser-use `video-use`.** It documents a -14 LUFS / -1 dBTP / LRA 11 export normalisation for social uploads. — [video-use notes](https://instagit.com/browser-use/video-use/social-media-loudness-normalization-targets.md). Seen only through a third-party code browser, not the repo itself.

### Inferences
- **What to reuse:**
  - From short-video-maker: the architecture (Remotion composition fed by JSON, Kokoro for free drafts, whisper.cpp or alignment for captions, an MCP or CLI front-end). Its MIT code can be forked, but our version must accept our own gameplay clips and multi-speaker ElevenLabs audio.
  - From the Remotion TikTok template: the caption component.
  - From MoneyPrinterTurbo: the provider-abstraction pattern for TTS. Its ffmpeg and MoviePy-era assembly is less relevant if we pick Remotion.
- **What to learn:**
  - Every mature project lets the user choose the caption-timing source; TTS timestamps are the default because they are free and exact.
  - None of them automate posting with public visibility, which is consistent with the platform restrictions above.
- **Where the pipeline lives.** This repo is a Roblox/Luau project with Rojo. A Node (Remotion) plus Python (uv: stable-ts, kokoro) toolchain should live in its own top-level folder or a separate repo, so it does not interfere with `lune run check` or Rojo. AGENTS.md says to ask before adding dependencies; that rule is about Wally, but the spirit applies.

### Gaps
- Current maintenance status and last release dates of MoneyPrinterTurbo and ShortGPT: release sections were not visible.
- No open-source project was found that specifically assembles user-recorded gameplay clips with multi-character dialogue (the Reddit-story or "Roblox story" format). The closest are the stock-footage generators above.
