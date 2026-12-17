# Automate the filming, never the premise

> **A proposal from 2026-12-14, not approved and not started** (see
> `docs/backlog.md`). It was written when the repo held one game at its root. If it
> goes ahead, it lives inside one game folder, and every path below (`src/`,
> `tests/`, `docs/video/`, `docs/progress.md`, `video/`) means a path inside that
> folder. `AGENTS.md` wins wherever this differs.

Yes: we can make viral-style short story videos from our own Roblox game, and owning the place helps rather than hinders. The late-2026 wave is animation-first: posed avatars on custom sets, a deadpan scripted voice-over, word-by-word captions and a deliberately clunky look that keeps the production bar low. Its biggest single hit, @larpniverse's "In This Town Everybody Goes Out Partying Except Me" (13 Nov 2026), passed 36M views in six days and about 109M by 12 December, but most of its reach after mid-November came from other people performing its sound, not from the story. The leading account, Gneef, peaked in mid-to-late October, and commercial AI generators now mass-produce the "In this town" wrapper, so copying the template is both saturated and exactly what YouTube's inauthentic-content rule penalises across a whole channel. The plan therefore automates the craft (camera, timing, voice, captions, mix and export) with a client-side director in Luau and an off-engine Remotion and ffmpeg toolchain, while every premise stays human-approved and different. Pilots should run 30 to 45 seconds, be filmed silent in our own place with hand-built avatars, use stock (never cloned) voices and library or CC0 music, and be written for a general audience aged 13 and up. Three facts must be settled before anything else is built: what Studio MCP's `video_capture` actually outputs, how to get a 9:16 frame on this Mac's only monitor (which is 1440 pixels tall, with OBS not installed), and how to burn in captions when this Mac's ffmpeg has no libass and no drawtext.

## The biggest hit spread as a sound, and the format peaked in October

### The partying-town clip worked as a premise plus a performable sound

"Huss huss huss" is the panting refrain in a Roblox-animated TikTok posted by **@larpniverse on 13 November 2026**, which Know Your Meme files as "Huss Huss Huss / In This Town Everybody Goes Out Partying Except Me" ([meme.com](https://meme.com/memes/huss-huss-huss-in-this-town-everybody-goes-out-partying-except-me)). A blocky avatar dribbles a basketball alone on a night street and explains, in a "calm, weary voice", that everyone in his town goes out partying except him; the joke is "a serious, documentary-style narration of an absurd complaint" ([Alphabetaminds](https://alphabetaminds.com/articles/huss-huss-huss-roblox-meme-taking-over-tiktok)). It passed **36M views in its first six days** ([Alphabetaminds](https://alphabetaminds.com/articles/huss-huss-huss-roblox-meme-taking-over-tiktok)), about 97.7M later in November ([Grokipedia](https://grokipedia.com/page/In_This_World_Roblox_meme)) and **about 109M by 12 December** ([Townrule](https://townrule.com/guides/everybody-goes-out-partying-except-me/)). Townrule describes a cut of **about 75 seconds and roughly 260 words**, which works out at about 3.5 words per second. It moves through seven beats: the premise, a montage of the town's parties, "But not me", a public test where he is mocked, a win with a callback line, the town copying him, and an absurd deflating coda ([Townrule](https://townrule.com/guides/everybody-goes-out-partying-except-me/)). Sources disagree on whether that full payoff is in the original, since Oakgen and husshusshussai describe only the opening monologue ([Oakgen](https://oakgen.ai/blog/huss-huss-huss-meaning-and-script); [husshusshussai.video](https://husshusshussai.video/huss-huss-huss-meme)).

How it spread teaches more than the plot does. From 15 November the audio became a remix, then lip-dubs, a gym clip, a dance and a cat video. By 25 November **more than 523,000 TikToks used the sound**, and a single lip-sync had collected 112,100 shares ([husshusshussai.video](https://husshusshussai.video/huss-huss-huss-meme)). Pepelly reads the appeal as being left out, told by someone who doesn't much mind, with panting that makes it absurd rather than sad, and puts the core audience at **about 7 to 12 years old** ([Pepelly](https://pepelly.app/en/guides/in-this-town-roblox-meme/)). The clip also tapped an older "While They Are Out Partying" grindset trend that dates to at least December 2025 ([Grokipedia](https://grokipedia.com/page/In_This_World_Roblox_meme)). My reading is that the clip's real asset was a first line paired with a sound people wanted to perform: the story got the views, and the sound got the reach. That argues for giving each recurring character an original, performable non-verbal refrain of our own, and it rules out reusing "huss" in any form.

### Rule stories were the wave, and Gneef led it

The clip rode a wave it did not start. The dominant late-2026 format is the **"In This Town / In This World" rule story**: an impossible social rule in the first line, one character on the wrong side of it, then a twist ([Grokipedia](https://grokipedia.com/page/In_This_World_Roblox_meme)). Virlo's sample of Roblox storytelling shorts, updated 3 Dec 2026, counted **2.6K videos with 2.6B views**, and "In This Town/World" was the largest theme, at 82 videos ([Virlo](https://virlo.ai/agents/roblox-storytelling-cg2spb)).

The leader is **Gneef** on YouTube, with 2.46M subscribers, 2.39B total views and 92 uploads in the past 28 days. All five of its biggest Shorts went up between 16 and 24 October: 1,000,000 Steps (36.86M), Never Be Caught Awake (35.8M), String on Back (33.27M), Knocker Copies Voice (31.49M) and One Tower (29.01M) ([vidIQ](https://vidiq.com/youtube-stats/channel/@gneef/)). Gneef gained 1.41M subscribers and 1.12B views in October but only 350K and 571M in November ([vidIQ](https://vidiq.com/youtube-stats/channel/@gneef/)). **The wave peaked in mid-to-late October**, and the partying-town clip carried it into meme culture on the way down.

On TikTok, @talesbyyoshi's rule stories reach 2.2M to 6.0M views ([Hooked](https://www.hooked.so/viral-videos/tiktok/roblox)). Virlo's breakout accounts show how little follower counts matter: @blockotown averages 7M views on 162K followers, @neyroblox23 3.2M on 80.6K, and @kipstoriess 2.1M on 23.9K ([Virlo](https://virlo.ai/agents/roblox-storytelling-cg2spb)).

Older Roblox story formats are far smaller. Brookhaven "Part 2" roleplay sagas collect tens of thousands of likes ([TikTok](https://www.tiktok.com/@madaroblox_yt/video/7426859252305775904)). Horror clips mostly use footage from existing games such as The Hob and 99 Nights in the Forest ([Hooked](https://www.hooked.so/viral-videos/tiktok/roblox)). Russian-language Roblox serials reach 600K to 3M views an episode with static avatars over blurred backgrounds ([Mel.fm](https://mel.fm/zhizn/razbor/7280145-on-obeshchal-zhdat-menya-no-cherez-5-let-ego-novaya-nazvala-menya-nishchetoy-kak-robloks-serialy-zak)).

The wave is made by animators, not roleplayers. Gneef credits a team for scripting, editing and animation ([Grokipedia](https://grokipedia.com/page/In_This_World_Roblox_meme)), and a Freelancer job asks for a Blender animator to copy its style ([Freelancer](https://www.freelancer.co.nz/projects/blender/Roblox-Blender-Animator-for-Story)). The wrapper is now a commodity: Vhoo, makeviral and Oakgen all sell "In This Town" generators or templates ([Vhoo](https://vhoo.ai/roblox-video-ai); [makeviral](https://www.makeviral.ai/tools/in-this-town-ai-video-generator); [Oakgen](https://oakgen.ai/blog/huss-huss-huss-meme-explained)).

### The rising formats outside Roblox all run on melodrama

Outside Roblox, the fastest-rising story formats run on betrayal, cheating and reversal.

AI fruit dramas grew from **8% to 19% of weekly videos** on Slice's tool between 12 October and 23 November 2026. In Slice's sample, **47% are about betrayal and 35% about cheating; 28% are numbered episodes and 19% end on a cliffhanger** ([Slice research](https://slice.video/research/ai-fruit-drama-trend)). Fruit Love Island, an AI dating-show parody, reached about 3M TikTok followers in roughly nine days before TikTok took its episodes down on 28 March 2026 ([Wikipedia](https://en.wikipedia.org/wiki/Fruit_Love_Island)).

Paid vertical microdramas are an industry of their own. ReelShort's revenue reached **$785M in 2025** by Media Partners Asia's estimate ([IndianTelevision](https://indiantelevision.com/iworld/reelshort-set-to-cross-1-bn-as-micro-drama-market-gathers-pace/)), from episodes of about 1.5 to 2 minutes that each end on a hook ([Lab Thoughts Substack](https://labthoughts.substack.com/p/two-minute-titans-the-business-model)).

In-engine machinima is the closest cousin to what we would make. MobsCartoon has 8.5M subscribers for Minecraft stories ([vidIQ MobsCartoon](https://vidiq.com/youtube-stats/channel/UCfwZGdBr3fo4svCHnbCtZVQ)). Yarik Paw's cinematic Minecraft Shorts reportedly grew very fast in 2025, though the press-release outlets that report it disagree on the figures ([BroadwayWorld](https://www.broadwayworld.com/article/From-Kyiv-Stages-to-Global-Screens-How-Yarik-Paw-Turned-Minecraft-Into-Cinematic-Art-20250812)).

Reddit stories read by AI voices over parkour footage are the cautionary case: YouTube's inauthentic-content examples name channels that "upload narrated stories with only superficial differences between them" ([ghacks](https://www.ghacks.net/2025/07/15/youtube-wont-allow-inauthentic-videos-to-be-monetized-no-more-ai-trash/)). The common thread is that cheap, templated growth is fragile, which leaves an original, Roblox-built series on firmer ground ([Tubefilter](https://www.tubefilter.com/2026/07/13/youtube-inauthentic-content-monetization-policy-update/)).

## How the videos hold attention, from the first second to the loop

### Voice: one recognisable voice, sped up, played straight

Two voice routes dominate.

Faceless Roblox story channels use an ElevenLabs narrator. One niche guide calls "Adam" "the default voice that viewers have come to associate with this style" and speeds it to **1.3×** in CapCut with pitch change on ([Viral Video Guide](https://sites.google.com/view/viral-video-guide/home)). ElevenLabs lists Brian, Liam, Adam, Jessica, Matilda and Sarah among the voices popular on social video ([ElevenLabs help centre](https://elevenlabs.io/docs/help-center/product/voices/voice-library/what-voices-are-popular-on-tik-tok-you-tube-and-social-media)). Its retired voices Antoni and Arnold now route to Adam ([ElevenLabs legacy voices](https://elevenlabs.io/docs/help-center/product/voices/my-voices/what-are-legacy-voices)).

TikTok-native creators use the built-in text-to-speech. Its best-known voice, "Jessie", is Canadian radio host Kat Callaghan ([Good Morning America](https://www.goodmorningamerica.com/living/story/meet-woman-tiktoks-famous-jessie-voice-92990300)). Jessie replaced a voice whose actor, Bev Standing, sued TikTok in 2021 ([Shopify](https://www.shopify.com/blog/tiktok-ai-voice)). Tryclico suggests comedy at 1.15 to 1.35× with the pitch raised two to five semitones, and horror near normal speed, but cites no data ([Tryclico](https://tryclico.com/blog/how-to-make-roblox-story-videos)).

The voices recur for two reasons that are easy to infer and unmeasured. A familiar voice tells the viewer the genre in the first syllable. And inside TikTok, the built-in voice costs nothing and carries no licence risk.

Delivery matters as much as timbre. The partying-town clip works because the narrator plays an absurd premise completely straight ([Alphabetaminds](https://alphabetaminds.com/articles/huss-huss-huss-roblox-meme-taking-over-tiktok)), and the Russian serials show that crude home-made voice-over is enough when the story lands ([Mel.fm](https://mel.fm/zhizn/razbor/7280145-on-obeshchal-zhdat-menya-no-cherez-5-let-ego-novaya-nazvala-menya-nishchetoy-kak-robloks-serialy-zak)). The plan's position is to choose one distinctive stock narrator for the channel rather than the niche-default Adam, so that the voice signals us rather than the genre.

### Sound effects: a small fixed vocabulary everyone already reads

Stings form a shared vocabulary. The vine boom marks a punchline: VoxBooster says "one or two booms per video hits hardest" ([VoxBooster](https://voxbooster.com/blog/meme-sound-effects)), and a faceless-story guide pairs a boom with each of two or three meme cut-ins ([Viral Video Guide](https://sites.google.com/view/viral-video-guide/home)). "Bruh" marks a letdown ([Know Your Meme](https://knowyourmeme.com/memes/bruh-sound-effect-2)).

The Roblox "oof" was replaced on 29 July 2022 after a licensing dispute, and restored as the default sound on 31 July 2025 ([PC Gamer](https://pcgamer.com/oof-the-iconic-roblox-death-noise-has-been-replaced-with-a-way-uglier-sound); [Roblox DevForum](https://devforum.roblox.com/t/%E2%80%9Coof%E2%80%9D-is-back-as-default-sound-on-roblox/3852055)). It is usable again, but its history is a warning against relying on any "iconic" sound whose licence we do not hold.

Sad piano, violin and phonk carry emotional beats, under a music bed set about 10 dB below the voice ([Viral Video Guide](https://sites.google.com/view/viral-video-guide/home)). These sounds recur because viewers already know what they mean: a boom says the joke landed before the viewer has decided whether it did. That makes stings cheap to use and easy to overuse, so the audio gate below caps booms at three.

The final mix target in the niche is **−14 LUFS integrated with a −1 dBTP ceiling**. That is a vendor consensus, not a platform spec: YouTube normalises to about −14 and only turns loud audio down, while TikTok and Instagram publish no target ([Forasoft](https://www.forasoft.com/learn/audio-for-video/articles-audio/lufs-targets-per-platform-2026); [OpusClip](https://opus.pro/blog/best-loudness-normalizers)).

### Captions: big, synced to each word, inside a 900 by 1400 box

The house style is bold, all-caps captions that appear word by word, a few words at a time, with the current or key word recoloured, usually in yellow. Submagic's "Hormozi" specs name TheBoldFont or Anton in uppercase, four to six words over two lines in CapCut, and a 15-character line in Premiere ([Submagic](https://www.submagic.co/blog/how-to-make-alex-hormozi-captions)).

Placement follows safe zones that platforms publish mainly for ads. Reap advises margins of 10 to 15% at the sides, about 15% at the top and 25 to 35% at the bottom of a 1080×1920 frame ([Reap](https://reap.video/blog/short-form-video-safe-zones)). A common cross-platform box is **about 900×1400 pixels, centred** ([AdaptlyPost](https://adaptlypost.com/blog/social-media-safe-zones-2026-complete-guide)).

The evidence that captions help is modest but consistent. Meta's internal study found **12% more view time** with captions, and a controlled Facebook test found completion rising from 6.84% to 7.09% ([Kapwing](https://kapwing.com/resources/subtitle-statistics)). A 400-video academic sample associates on-screen text with virality ([arXiv 2111.02452](https://arxiv.org/abs/2111.02452v1)).

The practical rule is that every video must make sense with the sound off. Dialogue therefore needs a different treatment from narration, such as a speaker label or an in-world bubble, so the viewer can tell who is talking. That point is my inference, since no source documents a Roblox convention. Fonts need checking: "The Bold Font" is free for personal use only ([CufonFonts](https://www.cufonfonts.com/font/the-bold-font)), so the plan uses SIL Open Font Licence families such as Anton or Montserrat.

### Camera and movement: static avatars suffice, so the camera does the work

Low-effort serials barely move their characters: static avatars over blurred backgrounds still reach 600K to 3M views an episode ([Mel.fm](https://mel.fm/zhizn/razbor/7280145-on-obeshchal-zhdat-menya-no-cherez-5-let-ego-novaya-nazvala-menya-nishchetoy-kak-robloks-serialy-zak)). Polished stories keyframe rigs and cameras in Moon Animator 2. Its camera track exports as a folder of CFrameValues that a script must play back ([DevForum: Getting started with Moon Animator 2](https://devforum.roblox.com/t/getting-started-with-moon-animator-2-unofficial/476330)), and the free Moon2Cutscene module plays its saves at runtime ([DevForum](https://devforum.roblox.com/t/moon2cutscene-play-moon-animator-2-files/3001411)). Roblox's own Freecam gained roll, smoothing ("Stiffness"), a Player Lock follow mode and cinematic post-processing on 3 September 2026 ([DevForum: Enhanced Freecam](https://devforum.roblox.com/t/full-release-enhanced-freecam-capabilities/4848482)), but it is driven by hand.

For agents, a scripted camera is the reproducible route. The client sets `CameraType` to `Scriptable` and drives `CFrame`, `FieldOfView` and `Focus` from a `RunService.PreRender` handler, which Roblox documents as the replacement for `RenderStepped` ([RunService](https://create.roblox.com/docs/reference/engine/classes/RunService.md)). Focus pulls use `DepthOfFieldEffect` ([DepthOfFieldEffect](https://create.roblox.com/docs/reference/engine/classes/DepthOfFieldEffect.md)).

The paid CineCam v3 plugin ($5.99, July 2026) shows the feature set creators expect: per-keyframe FOV, easing, angular-noise shake, hard cuts, look-at tracking, Catmull-Rom paths, letterbox and fades ([DevForum](https://devforum.roblox.com/t/plugin-cinecam-v3-%E2%80%94-build-preview-camera-cutscenes-live-in-studio-no-playtesting-needed/4713811)). The shot grammar that follows is my inference, since no source quantifies it: an establishing wide, over-the-shoulder for dialogue, close-ups at a narrow 30 to 40 degree field of view for emotional lines, a low angle for a rival, and a Dutch roll for tension.

Actors come from `Players:CreateHumanoidModelFromDescriptionAsync`; the version without "Async" is deprecated ([Players](https://create.roblox.com/docs/reference/engine/classes/Players.md)). `Humanoid:MoveTo` gives up after 8 seconds ([Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid.md)). Emotes play through `HumanoidDescription:SetEmotes` and `Humanoid:PlayEmote` ([Emotes](https://create.roblox.com/docs/characters/emotes.md)). Dynamic heads expose facial controls through `FaceControls`, each set between 0 and 1 ([FaceControls](https://create.roblox.com/docs/reference/engine/classes/FaceControls.md)).

There is no lip-sync API; avatars lip-sync only from a player's live microphone ([Roblox Help](https://en.help.roblox.com/hc/en-us/articles/17877687557396-Animate-Your-Avatar)). Clips authored in the place play in Studio without uploading, through `RegisterKeyframeSequence` and `RegisterAnimationClip`, whose IDs work only in Studio ([AnimationClipProvider](https://create.roblox.com/docs/reference/engine/classes/AnimationClipProvider.md)). That suits a pipeline that only ever films in Studio.

One date binds all director code. From **18 February 2027** every R15 game gets AnimationConstraint joints: writing Motor6D `C0`/`C1` will error, and procedural poses must go through `IKControl` or `joint.Transform` in `PreSimulation` ([AnimationConstraint](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint.md)).

### Pace, hooks, length and endings: test the numbers, because they are thin

CapCut is the niche's default editor. The documented techniques are trimming dead air ([Viral Video Guide](https://sites.google.com/view/viral-video-guide/home)), a zoom punch placed **3 to 8 frames before** the stressed word and then held ([cursa.app](https://cursa.app/en/page/keyframes-in-capcut-smooth-zooms-reframes-and-motion-that-follows-the-subject)), brief shakes on impacts ([CapCut](https://www.capcut.com/features/how-to-add-camera-shake-in-capcut-capcut-workflow)), and meme cut-ins with a boom. No source measures cut rates in viral shorts. Tryclico's "a cut every 1 to 2 seconds, 25 to 45 cuts per short, about 3.5 words per second", and its claim that 65 to 70% of viewers swipe within three seconds if the opening is still, are unsourced ([Tryclico](https://tryclico.com/blog/how-to-make-roblox-story-videos)).

The hook evidence is better. In TikTok's ad guide, **over 63%** of the highest-click-through videos put their key message in the first three seconds ([Influencer Marketing Hub](https://influencermarketinghub.com/viral-tiktok-hooks-examples/)). Semrush found more than one in three viral TikToks showing a person speaking within three seconds ([Semrush](https://www.semrush.com/blog/hooks-of-viral-tiktoks/)). Virlo's niche advice is to "create social conflict or betrayal within the first 5 seconds" ([Virlo](https://virlo.ai/agents/roblox-storytelling-cg2spb)).

The structure follows from that evidence. A rule line comes first, then the odd one out, escalation in single-image beats, a public test or reveal, and finally a twist, loop or deflation, with no spelled-out moral ([Townrule](https://townrule.com/guides/everybody-goes-out-partying-except-me/); [Tryclico](https://tryclico.com/blog/how-to-make-roblox-story-videos)). A loop works when the last line completes the first thought. It must still make sense on first viewing, or viewers "feel tricked" ([faceless.so](https://faceless.so/blog/how-to-create-a-seamless-video-loop)). Since 31 March 2025 every replay of a YouTube Short counts as a public view, while the stricter "engaged views" still decide revenue ([TechCrunch](https://techcrunch.com/2025/03/26/youtube-is-changing-how-youtube-shorts-views-are-counted)).

Length is the real tension. The case for short:

- OpusClip's sample of 1,449 TikToks puts the **median viral video at 41 seconds**, against 50 overall, and 15–30-second videos are over-represented in the viral tier ([OpusClip](https://www.opus.pro/blog/how-long-should-a-tiktok-be-2026)).
- OpusClip also reports a clip that failed at 52 seconds and did three times better cut to 38 ([OpusClip](https://www.opus.pro/blog/how-long-should-a-tiktok-be-2026)).
- YouTube blocks Shorts over one minute that carry any active copyright claim ([YouTube Help](https://support.google.com/youtube/answer/6013276)).

The case for long:

- Buffer's 1.1M TikToks show videos over 60 seconds getting **43.2% more median reach** than 30–60-second ones ([Buffer](https://buffer.com/resources/longer-tiktoks-get-more-views-data/)).
- TikTok's Creator Rewards pays only for videos over a minute ([TikTok Newsroom](https://newsroom.tiktok.com/introducing-the-new-creator-rewards-program)).

The position: write pilots to **30 to 45 seconds**, about 110 to 150 words at the partying-town clip's rate, with exactly one reversal. Make 61-to-75-second cuts only after a format has shown it holds attention and the account is near the payout thresholds.

### Posting: what the platforms say they reward

Instagram has said the most. Mosseri names average watch time, likes per reach and **sends per reach** as the numbers to watch ([Social Media Today](https://www.socialmediatoday.com/news/instagram-shares-algorithm-insights-2025/738034/)). Instagram favours original content, demotes Reels that carry another app's watermark, caps hashtags at five (which Mosseri says "don't help reach") and rewards recency ([Buffer](https://buffer.com/resources/instagram-algorithms/)). Trial reels, launched 10 December 2024, show a video to non-followers first ([Meta Newsroom](https://about.fb.com/news/2024/12/trial-reels-try-content-non-followers-first/)). They are the only official A/B-style tool on any of the three platforms.

YouTube describes Shorts as tested on a "seed audience" first. It says upload volume and time of day do not matter, and warns against deleting and re-uploading ([TechCrunch](https://techcrunch.com/2023/08/25/youtube-demystifies-the-shorts-algorithm-views-and-answers-other-creator-questions/)). The "viewed vs swiped away" figure in Studio analytics is the hook metric ([CoSchedule](https://coschedule.com/social-media-marketing/youtube-metrics)).

TikTok's official explanation is generic ([TikTok Newsroom](https://newsroom.tiktok.com/en-us/how-tiktok-recommends-videos-for-you/)). Since January 2026 its US algorithm has run through a joint venture and is being retrained on US data ([9to5Mac](https://9to5mac.com/2026/01/23/tiktok-is-officially-us-owned-for-american-users-heres-whats-changing/)), so older TikTok folklore is suspect.

On cadence, Buffer's data on 11.4M posts finds that two to five TikToks a week earn about 17% more views per post than one a week ([Buffer](https://buffer.com/resources/how-often-should-you-post-on-tiktok/)). For Instagram, Buffer's sweet spot is three to five a week ([Buffer](https://buffer.com/resources/how-often-to-post-on-instagram/)). The plan posts two to five a week per platform and sends one clean, watermark-free master everywhere. It judges each video by viewed-vs-swiped, average watch time and sends, not by public view counts.

## Originality is the binding constraint, ahead of Roblox, AI-label and music rules

### Roblox tolerates videos of our own place, but grants no brand licence

Roblox's Terms of Use (effective 1 Nov 2026) bar reproducing or displaying Content "except as expressly authorized" (§9.2) ([Roblox Terms of Use](https://en.help.roblox.com/hc/en-us/articles/115004647846-Roblox-Terms-of-Use)). The express authorisation is the "Using Licensed Music in Videos" article. It permits monetised "Video Captures" on social platforms, but not their use "in a film, TV show, commercial or series" ([Roblox: Using Licensed Music in Videos](https://en.help.roblox.com/hc/en-us/articles/360038525351)). The Name and Logo Guidelines (1 Nov 2026) forbid the Roblox logo and Tilt outside the official "Now on Roblox" badge, and forbid implying endorsement. They also bar "Classic Roblox Avatars" (R6 and R15) from "commercial content" without a licence ([Roblox Name and Logo Guidelines](https://en.help.roblox.com/hc/en-us/articles/115001708126)).

Roblox plainly courts video creators through its Video Stars Program ([Roblox Video Stars Program](https://en.help.roblox.com/hc/en-us/articles/360026092011)), but the written basis is thin and could be withdrawn. The defensible posture is the one our setup gives almost for free:

- film only in our own place, on sets we built;
- dress actors in hand-built outfits, never real users' avatars or default bodies;
- keep other players out of frame;
- never use the logo or Tilt;
- film with no in-game audio at all, which takes Roblox's licensed APM music, and its "series" restriction, out of the question.

### AI labels: the visuals are exempt, so the voice decides

All three platforms exempt stylised animation, so the Roblox visuals need no label; the voice is what decides.

YouTube requires disclosure when AI "makes a real person appear to say or do something they didn't do" ([YouTube Help](https://support.google.com/youtube/answer/14328491)), which a generic synthetic narrator does not. A secondary reading of TikTok's rules reaches the same answer for generic text-to-speech, while requiring labels for cloned voices ([Hootsuite](https://blog.hootsuite.com/ai-disclosure-policy-for-tiktok/)). Instagram is the broadest. Meta asks for labels on "realistic-sounding audio" that has been digitally generated ([Instagram Help Center](https://help.instagram.com/761121959519495)), and since **2 December 2026** unlabelled realistic AI content cannot be recommended to new audiences ([TechCrunch](https://techcrunch.com/2026/12/02/instagram-cracks-down-on-undisclosed-realistic-ai-generated-content/)).

The position is to label every Reel that uses a lifelike AI voice, since the label costs nothing and the penalty for omitting it is lost reach. ElevenLabs output may carry provenance metadata that triggers automatic labels, and ElevenLabs' policy forbids stripping it ([ElevenLabs Use Policy](https://elevenlabs.io/use-policy)), so the pipeline never strips metadata.

### Money is far off, and templated stories put it at risk

YouTube's inauthentic-content rule (15 Jul 2025) names this genre's risks almost word for word. It excludes content "that looks like it's made with a template", "videos where characters are put in the same situation over and over again with the same outcome", "templated storylines", and "AI-generated content made with generic or unoriginal templates giving the impression of mass production". It allows the "same intro and outro", and series where "each video has a distinct storyline, focus, or concept" ([YouTube Help](https://support.google.com/youtube/answer/1311392)). In July 2026 YouTube split the category in three and made it apply to whole channels ([Tubefilter](https://www.tubefilter.com/2026/07/13/youtube-inauthentic-content-monetization-policy-update/)).

The other two platforms push the same way. TikTok keeps "unoriginal or reused material without anything new" out of its For You feed ([TikTok Community Guidelines](https://www.tiktok.com/community-guidelines/en/integrity-authenticity)). Instagram's rule of 30 April 2026 withdraws non-follower recommendations from accounts that mostly repost ([Tubefilter](https://tubefilter.com/2026/04/30/instagram-removes-algorithm-recommendations-repost-content-aggregator)).

Earning is a distant goal for a new channel anyway. From **1 February 2027**, a share of YouTube Shorts revenue requires 10M qualified Shorts views in 90 days, and creators keep 45% ([YouTube Help](https://support.google.com/youtube/answer/12504220)). TikTok's Creator Rewards needs a personal account held by someone 18 or over, with 10K followers and 100K views in 30 days, and pays only on videos over a minute ([TikTok Newsroom](https://newsroom.tiktok.com/introducing-the-new-creator-rewards-program?lang=en)).

This is the design constraint the whole plan hangs on: **automate the craft, never the premise.** Templates may cover the intro and outro; every video needs its own rule, its own protagonist choice and its own outcome.

### Music: never bake a trending song into the master

In-app sounds are licensed per platform. A TikTok business account sees only the Commercial Music Library ([TikTok Ads Help](https://ads.tiktok.com/resources/help/article/how-to-use-the-commercial-music-library)), whose licences are "not valid for cross-posting to YouTube or Instagram" ([Soundstripe](https://www.soundstripe.com/blogs/tiktok-music-licensing-rules)). YouTube Audio Library tracks are cleared for YouTube; use elsewhere is unclear except for CC-BY tracks ([LicenseOrg](https://licenseorg.com/guide/music-audio/youtube-audio-library)).

Four sources are cleared for a master that goes to all three platforms:

- Epidemic Sound or Artlist Social, at about $10 a month, each clearing one channel per platform ([Artlist pricing](https://artlist.io/page/pricing); [Epidemic Sound Creator plan](https://www.epidemicsound.com/our-plans/personal-subscription/));
- CC0 effects from freesound ([freesound FAQ](https://freesound.org/help/faq));
- Pixabay ([Pixabay licence summary](https://pixabay.com/service/license-summary/));
- ElevenLabs Music, which is cleared for commercial use from the Starter plan ([ElevenLabs API pricing](https://elevenlabs.io/pricing/api)).

Suno is still in litigation, with dispositive motions reset to April 2027, and Udio has disabled downloads ([AI Vortex](https://www.aivortex.io/legal/ai-case-law/suno-udio-music-ai/)). YouTube is also rolling out the exclusion of fully AI tracks from subscription payouts ([Tubefilter](https://www.tubefilter.com/2026/12/07/youtube-demonetizing-ai-music/)). Trending sounds therefore stay a human job, added inside each app. If the channel ever promotes our game, its music must be treated as commercial.

### Voices: stock voices only, and meme voices count as real people

ElevenLabs' Prohibited Use Policy (9 Oct 2026) bars cloning a voice without consent, and bars using recordings of anyone under 18 to build a voice model ([ElevenLabs Use Policy](https://elevenlabs.io/use-policy)). Tennessee's ELVIS Act added voice to the state's right of publicity from 1 July 2024, with treble damages for knowing use ([Davis Wright Tremaine](https://www.dwt.com/blogs/artificial-intelligence-law-advisor/2024/04/tennessee-elvis-act-ai-voice-replica)). In *Lehrman v. Lovo*, a New York federal court let voice actors' New York Civil Rights Law §§50–51 claims proceed on 10 July 2025 ([S.D.N.Y. opinion](https://www.nysd.uscourts.gov/sites/default/files/2025-07/Lovo%20v%20Lehrman.pdf)). The federal NO FAKES Act has sat on the Senate calendar since 24 June 2026 and is not law ([GovInfo](https://www.govinfo.gov/content/pkg/BILLS-119s4591rs/html/BILLS-119s4591rs.htm)).

A "known meme voice" usually belongs to a real person, so recreating one with AI is cloning. TikTok's built-in voices are licensed for use inside TikTok's editor, and the research found no licence basis for ripping them for other platforms. The position: stock library voices only, never a prompt for a voice that "sounds like" someone, and a written consent record if a team member's own voice is ever cloned.

### A young audience: write for 13 and up, and decide made-for-kids honestly

Pepelly's estimate of a 7-to-12 audience collides with platform rules:

- TikTok accounts are for ages 13 and up, and only users 16 and up have their videos shown in For You ([TikTok Community Guidelines: Youth Safety](https://www.tiktok.com/community-guidelines/en/youth-safety)).
- Instagram's teen accounts default to PG-13 and hide alcohol content ([TechCrunch](https://techcrunch.com/2025/10/14/instagram-defaults-to-pg-13-content-for-teens-adds-more-parental-controls)).
- Australia has banned under-16 accounts since 10 December 2025 ([eSafety Commissioner](https://www.esafety.gov.au/about-us/industry-regulation/social-media-age-restrictions)).
- The UK laid draft under-16 regulations on 8 December 2026, and Ofcom's consultation runs to 27 January 2027 ([Ofcom consultation](https://www.ofcom.org.uk/online-safety/protecting-children/consultation-guidance-for-social-media-services-on-new-duties-to-raise-the-user-age-to-16)).

On YouTube, marking a video "made for kids" turns off comments and personalised ads. YouTube lists "animated content that appeals to everyone" and "a gaming video that features adult humor" as general-audience examples ([YouTube Help](https://support.google.com/youtube/answer/9528076)). The amended US children's privacy rule (COPPA) has been fully enforceable since 22 April 2026 ([Federal Register](https://www.federalregister.gov/documents/2025/04/22/2025-05904/childrens-online-privacy-protection-rule)).

The position:

- write for a general audience aged 13 and up, with deadpan humour adults also enjoy;
- set the made-for-kids flag honestly for each video;
- never ask viewers for usernames or ages;
- keep out alcohol (the "partying" premise is the cautionary example), romance involving child characters, "true story" framing, and realistic horror aimed at small children.

### Copying: ideas are free, expression is not, and platform rules are stricter

US copyright does not protect ideas, formats, titles or catchphrases, only their expression ([US Copyright Office, Circular 33](https://www.copyright.gov/circs/circ33.pdf)). Scripts, specific dialogue and detailed beat sequences are protected, and the platforms' originality rules reach further than copyright does. "In this town" as an opener is therefore a genre convention anyone may use. The partying-town lines, Gneef's titled premises and Virlo's listed hooks, by contrast, go on a do-not-reuse list. No agent is ever asked to "rewrite" a named video.

## An eight-stage pipeline that agents can run in this repo

The plan borrows the animation studio's order of work: voice before picture. The director needs line timings to place cuts and gestures, and once takes are automated, filming again is cheap. Everything is filmed silent and all sound is added in post. One more design choice runs through every stage. Framing and motion are filmed in Roblox, while emphasis (punch-ins, shakes, freeze frames, flashes and stings) is added in the edit. Emphasis is what gets tuned most, and re-rendering an edit costs less than filming again.

### Stages, owners and outputs

| Stage | Owner | Produces | Lives in | Gate |
|---|---|---|---|---|
| 1. Concept | Human picks, agent drafts | `brief.md`: the one-line rule, the protagonist, a beat sheet with one reversal, the ending type, an originality note | `docs/video/episodes/<slug>/` | G1 |
| 2. Script | Agent | The `lines` table in the scene file; `lune run script <slug>` prints it as a screenplay | `src/shared/scenes/<Slug>.luau` | G2, plus a human taste check |
| 3. Voice and timing | Off-engine tool | Audio per line or one dialogue file, word-alignment JSON, a generated timing module | `video/out/<slug>/voice/`; `src/shared/scenes/<Slug>Timing.luau` | Words per second in range |
| 4. Staging | Agent | `shots`, `blocking`, `fx` and `captions` added to the scene file | Scene file | G3, run inside `lune run check` |
| 5. Filming | studio-playtester | One or more takes, each with a manifest and frame times | `video/out/<slug>/takes/` | G4 |
| 6. Edit | Off-engine tool | Trimmed picture with captions and emphasis; mixed audio | `video/out/<slug>/picture.mp4`, `mix.wav` | G5, G6 |
| 7. Export | Off-engine tool | `master_music.mp4`, `master_nomusic.mp4`, `caption.txt`, `credits.json` | `video/out/<slug>/` | G7 |
| 8. Review and posting | Human | `review.md` (approvals, AI-label and made-for-kids decisions) and `metrics.md` at 48 hours and 7 days | `docs/video/episodes/<slug>/` | G8 |

### Where each piece lives

Project memory goes in `docs/video/`:

- `playbook.md`: this pipeline written as instructions to agents, including the style defaults in this report;
- `ideas.md`: a bank of premises with their status, plus a log of outcomes already used, so that no two episodes share "the same situation with the same outcome";
- `do-not-reuse.md`: the list described in the copying section above;
- one folder per episode.

Scene files go in a new folder, `src/shared/scenes/`. Recording that folder, and the `video/` folder described below, in that game's `docs/decisions.md` is part of the first build. Scene files are pure Luau and load the schema with relative string requires, so Lune can load and validate every scene during `lune run check`.

The pure rules go in `src/shared/logic/`, with specs in `tests/`:

- `SceneSchema` holds the types and a `validate` function.
- `Cues` turns cue strings into seconds.
- `Timeline` decides which events are due at time t.
- `ShotMath` does dolly, orbit, Dutch roll, seeded-noise shake and easing on plain numbers, so Lune can test it without Roblox types.
- `ScriptLint` counts words and checks words per second, hook length and banned phrases.

Off-engine code lives in a `video/` folder. It has its own `package.json` (Remotion and `@remotion/captions`) and its own `pyproject.toml` (uv, with Kokoro, `stable-ts[mlx]` and a small ElevenLabs client). `lune run check` only touches Luau files, so the two toolchains do not collide. Rendered media goes in `video/out/`, which is added to a `.gitignore` in that game's folder along with `video/node_modules/` and `video/.venv/`.

Sets live in the place, not in Git, as `Workspace.Sets.<Name>`. Each has a `Marks` folder of invisible anchored parts whose CFrames give actors their positions and facings. Prebuilt actor rigs live in the place under `ReplicatedStorage.Cast`, outside the Rojo-managed `Shared` folder, so Rojo leaves them alone.

AGENTS.md asks for approval before adding a Wally package; in the same spirit, the humans should approve the Node and Python toolchain before it lands. Each episode's folder is its record, and `docs/progress.md` gets entries only for changes to the director or the tooling.

### The scene file format

A scene is a typed Luau table. Cues are symbolic:

- `"0"` means seconds from the start of the take;
- `"L2"` means the start of line L2, and `"L2.end"` its end;
- `"L2.w5"` means the start of that line's fifth word;
- any cue can take an offset such as `"+0.3"` or `"-0.2"`.

`Cues.luau` resolves them against the generated timing module, so a re-voiced line moves every cut and gesture tied to it without anyone editing the scene. The `fx` list is applied in the edit, not in Roblox. Bracketed delivery tags in a line (ElevenLabs-style `[sighs]`) are sent to the voice but stripped from captions and word counts. The premise below is invented only to show the format and has not passed G1.

```luau
--!strict
-- src/shared/logic/SceneSchema.luau (types only, abridged)
export type Cue = string -- "0", "L2", "L2.end", "L2.w5", "L2+0.3"
export type Line = { id: string, who: string, text: string }
export type Shot = {
	from: Cue,
	kind: "wide" | "medium" | "closeup" | "ots" | "low" | "insert",
	subject: string, -- actor id, or a mark name for inserts
	over: string?, -- second actor, for over-the-shoulder
	fov: number?, -- vertical, in degrees
	dutch: number?, -- roll, in degrees
	move: { kind: "hold" | "dolly" | "orbit" | "crane", amount: number }?,
}
export type Action = {
	at: Cue,
	who: string,
	action: "place" | "walkTo" | "anim" | "emote" | "face" | "lookAt" | "hide",
	mark: string?,
	clip: string?, -- name of a clip stored in the place
	expression: string?, -- preset that maps to FaceControls values
	seconds: number?,
}
export type Fx = {
	at: Cue,
	kind: "punch" | "shake" | "freeze" | "flash" | "sting" | "musicDrop",
	amount: number?,
	sound: string?, -- key into video/assets, listed in credits.json
}
export type Scene = {
	id: string,
	set: string, -- Workspace.Sets.<set>
	look: string, -- lighting and grading preset
	cast: { [string]: { rig: string, mark: string } }, -- rig in ReplicatedStorage.Cast
	lines: { Line },
	shots: { Shot },
	blocking: { Action },
	fx: { Fx },
	captions: { hook: string, style: string },
	endHold: number,
}
```

```luau
--!strict
-- src/shared/scenes/LastBus.luau (illustrative premise, not approved)
local SceneSchema = require("../logic/SceneSchema")

local scene: SceneSchema.Scene = {
	id = "LastBus",
	set = "BusStop",
	look = "dusk",
	cast = {
		milo = { rig = "MiloHoodie", mark = "A" },
		driver = { rig = "DriverCap", mark = "D" },
	},
	lines = {
		{ id = "L1", who = "narrator", text = "In this town, the last bus waits for exactly one person." },
		{ id = "L2", who = "narrator", text = "For eleven years, that person has been Milo." },
		{ id = "L3", who = "driver", text = "[flat] You know I can see you jogging." },
	},
	shots = {
		{ from = "0", kind = "wide", subject = "milo", fov = 55, move = { kind = "dolly", amount = -3 } },
		{ from = "L2.w5", kind = "closeup", subject = "milo", fov = 32 },
		{ from = "L3", kind = "ots", subject = "driver", over = "milo", dutch = 6 },
	},
	blocking = {
		{ at = "0", who = "milo", action = "anim", clip = "JogLoop" },
		{ at = "L2+0.3", who = "milo", action = "walkTo", mark = "B", seconds = 2.0 },
		{ at = "L3.w4", who = "driver", action = "face", expression = "unimpressed" },
	},
	fx = {
		{ at = "L2.w5", kind = "punch", amount = 1.15 },
		{ at = "L3.end", kind = "sting", sound = "thud_cc0" },
	},
	captions = { hook = "THE BUS ONLY WAITS FOR ONE PERSON", style = "anton-yellow" },
	endHold = 0.8,
}

return scene
```

### The in-game director (Luau)

The in-game part is a single client controller, `src/client/controllers/DirectorController.luau`, listed in `main.client.luau`. It does nothing outside Studio (`RunService:IsStudio()`). Its `Start()` only connects to the `TakeScene` attribute on `workspace`, so it never yields.

When that attribute is set to a scene id, the director runs a take:

1. Load the scene module and its timing module.
2. Clone the cast from `ReplicatedStorage.Cast` and pose them on their marks.
3. Hide the interface with `StarterGui:SetCore("TopbarEnabled", false)`, which hides all core UI ([StarterGui](https://create.roblox.com/docs/reference/engine/classes/StarterGui.md)), retrying under `pcall` until the call is accepted.
4. Park the local character off set and switch the camera to `Scriptable`.
5. Show a one-second slate and a one-frame white sync flash at t = 0.
6. Run the whole take from one `PreRender` connection. It adds up frame times into a single clock, fires every blocking event whose time has passed, and works out the current camera position from t with `ShotMath`.
7. After `endHold`, set `TakeDone` on `workspace`.

There are no chains of `task.wait`, which drift a little at every boundary. Building actors on the client means nothing replicates during a take. Walks use `PivotTo` or tweens along precomputed paths rather than `MoveTo`, which varies from take to take (my inference). The director never writes Motor6D `C0`/`C1`.

Captions are added in post rather than shown in-world. Roblox's MCP `screen_capture` already drops BillboardGuis during play ([DevForum](https://devforum.roblox.com/t/mcp-screencapture-omits-billboardgui-default-proximityprompt-and-roblox-top-bar-ui-during-play-mode/4736693)), and nobody yet knows whether `video_capture` does the same.

### The off-engine toolchain (Python, Node and ffmpeg)

**Voice.** ElevenLabs Text to Dialogue takes a voice per turn and bracketed delivery tags; Eleven v4 is the recommended model ([ElevenLabs Text to Dialogue docs](https://elevenlabs.io/docs/capabilities/text-to-dialogue)). The free plan forbids commercial use and requires attribution ([ElevenLabs help](https://elevenlabs.io/docs/help-center/legal/can-i-publish-the-content-i-generate-on-the-platform)), so published videos need a paid plan. v4 lists at $0.08 per 1,000 characters; Starter is $6 a month for 75,000 characters and Creator $22 for 275,000 ([ElevenLabs API pricing](https://elevenlabs.io/pricing/api)). A 45-second script is roughly 700 to 800 characters, so Starter covers dozens of takes a month (my estimate). Drafts use Kokoro, which is Apache-2.0 licensed and runs locally ([Kokoro-82M model card](https://huggingface.co/hexgrad/Kokoro-82M)), but it needs `espeak-ng`, which this Mac lacks. OpenAI's speech models are ruled out because they shut down on 6 January 2027 ([OpenAI deprecations](https://developers.openai.com/api/docs/deprecations)).

**Word timings.** The script is already known, so the pipeline uses forced alignment rather than transcription. That means either ElevenLabs' forced-alignment endpoint, which returns each word's start and end with a per-word loss score ([ElevenLabs forced-alignment reference](https://elevenlabs.io/docs/api-reference/forced-alignment/create)), or stable-ts `align()` running locally on Apple's MLX backend ([stable-ts](https://pypi.org/project/stable-ts/)). A small script turns the alignment into the timing module and runs `lune run format` on it.

**Edit.** Each take is trimmed at the sync flash, found with ffmpeg's scene detection. The scene is exported as JSON with `lune run scene-export <slug>`. A Remotion composition then takes that JSON, the trimmed take and the alignment: `createTikTokStyleCaptions()` builds the caption pages ([Remotion captions API](https://www.remotion.dev/docs/captions/api)), and the `fx` list drives the punch-ins, shakes and freezes. Remotion is free for companies of up to three people ([Remotion license pricing](https://www.remotion.dev/docs/license/pricing.md)), and it sidesteps this Mac's ffmpeg, which cannot burn in subtitles.

**Mix.** ffmpeg's `sidechaincompress` ducks the music under the voice, then two passes of `loudnorm=I=-14:TP=-1:LRA=11` set the loudness.

**Export.** One encoding profile serves all three platforms: `libx264` high profile, yuv420p, 30 fps, `-g 60`, CRF 18, 1080×1920, `+faststart`, with AAC audio at 48 kHz and 128 kbps, the ceiling in Instagram's API spec ([Instagram IG User media reference](https://developers.facebook.com/docs/instagram-platform/instagram-graph-api/reference/ig-user/media)). Two masters come out: `master_nomusic.mp4` for TikTok drafts, where a human adds a trending sound in the app, and `master_music.mp4` with cleared library music.

**Secrets.** The ElevenLabs key lives in the macOS Keychain and is read at run time with `security find-generic-password`. It never goes in the repo or in an env file inside it.

### Filming a take with the studio-playtester

The studio-playtester is the only agent that starts play. Its tool list does not yet include `mcp__Roblox_Studio__video_capture`, so the first build adds it there and to `.claude/settings.json`.

A take needs some setup first. A human has `rojo serve` running. Studio stays visible, because it drops to about 15 fps in the background and stops rendering when minimised ([roblox-cli](https://github.com/Ilm-Alan/roblox-cli)), and `caffeinate -d` keeps the display awake.

The playtester then runs the take:

1. Start play.
2. Start `video_capture` with the Client data model.
3. Set `workspace:SetAttribute("TakeScene", "<Slug>")` through `execute_luau` in Client context. This changes runtime state, not a script, so it stays within the rules.
4. Poll until `TakeDone` is set.
5. Stop the capture. It returns JSON with a status of "completed" or "partial", plus paths to the video, a manifest and the frame times.
6. Stop play and read the console.

Roblox announced video capture on 24 November 2026 without giving its format, resolution, frame rate, duration limit or audio, and users reported a stuck camera and a VRAM error ([DevForum announcement](https://devforum.roblox.com/t/studio-mcp-server-updates-video-capture-saveplace-and-submitfeedback/4998177)). Roblox's in-client Captures stop at 30 seconds with no in-game audio ([CaptureService](https://create.roblox.com/docs/reference/engine/classes/CaptureService.md)), so they cannot film a whole story. OBS, driven through obs-websocket's `StartRecord` and `StopRecord`, is the fallback recorder ([OBS KB](https://obsproject.com/kb/macos-screen-capture-source)), but **OBS is not installed on this Mac**.

The 9:16 frame is a hardware problem here. The only attached display is a 5120×1440 monitor at 1× scaling. Studio's 3D view can be at most 1440 pixels tall minus its toolbars, so a native 1080×1920 view cannot fit.

A custom 1080×1920 Device Simulator device with `ActualResolution` scaling is the documented portrait route ([StudioDeviceSimulatorService](https://create.roblox.com/docs/reference/engine/classes/StudioDeviceSimulatorService.md)). It has two problems: nobody has checked how it behaves when the device is taller than the screen, and custom Phone or Tablet devices show a 40-pixel gap bug ([DevForum bug report](https://devforum.roblox.com/t/guis-incorrectly-scale-because-of-empty-40-pixel-spacer-at-top-of-screen-when-using-a-custom-device-on-phone-or-tablet-mode/3296924)).

Unless `video_capture` renders at its own resolution, the practical route is to film a 16:9 view of about 2560×1440, crop the centre 810×1440 and scale it up 1.33× to 1080×1920. My inference is that on this monitor the crop loses nothing a portrait window would gain. Roblox's field of view is vertical, so the centre slice of a landscape frame shows exactly what a portrait view would, which means `ShotMath` must keep subjects in the centre third. The laptop's built-in Retina panel may allow more pixels if the lid is opened; that needs a test.

### What only a human does

The humans own taste, the place and the accounts. On taste, they:

- approve each premise (G1);
- check taste after the script and again after the draft cut;
- make the final call on whether anything is too young or too edgy.

In the place, they:

- build each set and its marks, and save the place;
- build the cast rigs;
- create the 9:16 device, if that route wins.

For the accounts, they:

- choose the narrator voice;
- pay for ElevenLabs Starter and one music subscription, and safelist the channels;
- keep the API key in the Keychain;
- choose between a personal and a business TikTok account.

Around each post, they:

- set the AI label and made-for-kids flag;
- add trending sounds in each app and post;
- reply to comments;
- record the metrics at 48 hours and 7 days.

### Quality gates

| Gate | Checks | How | Fails when |
|---|---|---|---|
| G1 Premise | The rule, protagonist choice and outcome differ from every used one in `ideas.md`; nothing from the do-not-reuse list; suitable for 13 and up | Human reads `brief.md` | Any match, or the human says no |
| G2 Script | 105–155 words; first line 12 words or fewer; no run of four or more words from the do-not-reuse list; no request for names or ages; no alcohol | `ScriptLint` spec in `lune run check`, then a human read | Any rule broken |
| G3 Scene | Validates; every cue resolves; every actor and mark named; a visual change at least every 3 seconds; 30–45 seconds in total | `SceneSchema` and `Timeline` in Lune | Any error |
| G4 Take | `TakeDone` set; status "completed"; no console errors or warnings; regular frame times; length within 0.2 s of plan; sync flash found | studio-playtester, then ffprobe | Any miss means filming again |
| G5 Captions | Caption words match the script; every caption inside the 900×1400 box; hook text in the top band; four words or fewer per caption | Remotion caption data checked against the script | Mismatch or overflow |
| G6 Audio | −14 ±1 LUFS integrated; −1 dBTP or lower; three booms at most; music ducked under the voice | ffmpeg `ebur128` and `loudnorm` | Out of range |
| G7 Export | 1080×1920, 30 fps, H.264 high, yuv420p, AAC 48 kHz, faststart; no watermark; `credits.json` lists every asset and its licence | ffprobe plus a small script | Any miss |
| G8 Human | Watched on a phone with sound on and off; the jokes land; label and made-for-kids set | Human, recorded in `review.md` | The human says no |

### Retention checklist

| When | What must happen | Basis |
|---|---|---|
| 0–1 s | Motion on screen, the rule spoken, hook text visible | Key message in the first 3 s ([Influencer Marketing Hub](https://influencermarketinghub.com/viral-tiktok-hooks-examples/)); speaking early ([Semrush](https://www.semrush.com/blog/hooks-of-viral-tiktoks/)) |
| 1–5 s | The conflict is clear: who is on the wrong side of the rule | ([Virlo](https://virlo.ai/agents/roblox-storytelling-cg2spb)) |
| Every 1.5–3 s | A visual change: cut, camera move, punch-in or insert | Unsourced claim ([Tryclico](https://tryclico.com/blog/how-to-make-roblox-story-videos)), so treat it as a hypothesis to test |
| Middle | Single-image beats, one joke each | ([Townrule](https://townrule.com/guides/everybody-goes-out-partying-except-me/)) |
| About two-thirds in | Exactly one reversal; two in a minute means "neither lands" | ([StudioBinder](https://www.studiobinder.com/blog/micro-drama-script/)) |
| End | Callback, loop or deflation; no moral; no "comment below" | ([faceless.so](https://faceless.so/blog/how-to-create-a-seamless-video-loop)); ([Tryclico](https://tryclico.com/blog/how-to-make-roblox-story-videos)) |
| Whole video | 30–45 seconds; understandable with the sound off | ([OpusClip](https://www.opus.pro/blog/how-long-should-a-tiktok-be-2026)); ([Kapwing](https://kapwing.com/resources/subtitle-statistics)) |

### Prompting a session to make one video

A session needs only an approved premise and the playbook, so the prompt can be this short:

> Make video `last-bus` end to end. The premise is approved in docs/video/ideas.md. The game is games/<name>. Follow its docs/video/playbook.md on branch feat/<name>-video-last-bus. Stop for my approval after the script and after the draft cut.

The session then works through the pipeline:

1. Read the playbook, the do-not-reuse list and the last ten briefs.
2. Write `brief.md`, then the scene's `lines`, and run `lune run check` so `ScriptLint` runs.
3. Print the screenplay and stop for approval.
4. Generate the voice and timing, stage the shots, and run the check again.
5. Hand the studio-playtester the game's place IDs and a concrete scenario: "start play, start video capture, set TakeScene to LastBus, wait for TakeDone, stop capture, stop play; report the file paths, the status and the console".
6. Run the edit and export, fill in G1 to G7 in `review.md`, and stop for the draft-cut review.
7. Commit the scene, the timing module and the episode docs on the branch, never the media.

One video is a single-system job, so the session works alone. Builders are for the one-off construction of the director and the toolchain, where the files are disjoint.

## Build a 20-second pilot first, and test the unknowns before trusting the plan

### First-build sequence

| Step | What gets built | Who | Done when |
|---|---|---|---|
| 1. Capture spike | Add `video_capture` to the playtester's tools and settings; record a 20 s and a 90 s take of an existing game with a visible BillboardGui; compare a Device Simulator portrait view with a 16:9 crop | Main session, then studio-playtester | ffprobe results (codec, resolution, fps, audio, duration limit, UI layers, frame pacing) are written into `docs/video/playbook.md` |
| 2. Pure rules | `SceneSchema`, `Cues`, `Timeline`, `ShotMath`, `ScriptLint` and their specs | One builder | `lune run check` passes |
| 3. Minimal director | `DirectorController` and a 15 s, one-actor, three-shot test scene on a bare set, with slate and sync flash | Main session, which owns `main.client.luau` | The playtester returns a completed take with `TakeDone` set and a clean console |
| 4. Off-engine skeleton | `video/` with Kokoro voice, alignment, timing writer, flash trim, Remotion captions, ffmpeg mix and export | A second builder, in parallel with step 3 | Pilot #0 (20 s, never posted) passes G4 to G7 |
| 5. Human preparation | First real set and marks; three cast rigs; the playbook, ideas and do-not-reuse files; narrator voice chosen; ElevenLabs Starter and one music subscription | Humans | Files exist and the place is saved |
| 6. Pilot #1 | One original 35–45 s story through every gate, posted on one platform | Session and humans | `metrics.md` has the 48-hour and 7-day numbers |
| 7. After 3–5 posts | Posting automation, lip movement and authored animation clips | As needed | Only once pilots show the format holds attention |

Step 7 covers three things, built only once the pilots justify them:

- **Posting automation.** TikTok drafts go through `video.upload`, which allows at most five pending shares a day ([TikTok upload reference](https://developers.tiktok.com/doc/content-posting-api-reference-upload-video)). YouTube gets private uploads through `videos.insert` ([YouTube videos.insert reference](https://developers.google.com/youtube/v3/docs/videos/insert)). Instagram gets trial reels.
- **Lip movement.** Each line's loudness envelope is computed offline, written into the timing module and mapped to `FaceControls.JawDrop`. That needs no audio uploaded to Roblox and no AudioAnalyzer (my inference).
- **Authored clips.** Moon Animator clips for body animation.

### Facts that are unverified and must be tested first

| Item | Status | First test |
|---|---|---|
| `video_capture` output: codec, resolution, fps, the duration that triggers "partial", audio, which UI layers appear, frame pacing | Undocumented ([DevForum announcement](https://devforum.roblox.com/t/studio-mcp-server-updates-video-capture-saveplace-and-submitfeedback/4998177)) | Step 1 spike |
| 9:16 on a 5120×1440 monitor at 1× | Checked on this Mac on 14 Dec 2026: a 1080×1920 view cannot fit | Step 1: compare the simulator with the crop, and try the Retina panel |
| OBS fallback | Not installed; obs-websocket port 4455 and the macOS capture input name unconfirmed; needs Screen Recording permission | Install only if `video_capture` fails |
| ffmpeg cannot burn subtitles | Checked locally: no libass, freetype or drawtext in Homebrew ffmpeg 9.1 | Use Remotion; otherwise the `homebrew-ffmpeg` tap, which conflicts with core ffmpeg ([homebrew-ffmpeg tap](https://github.com/homebrew-ffmpeg/homebrew-ffmpeg)) |
| `CreateHumanoidModelFromDescriptionAsync` from client code | Unchecked | Use prebuilt rigs first; try it in step 3 |
| Catalog emotes playing on NPCs nobody owns | Inferred, not documented ([Emotes](https://create.roblox.com/docs/characters/emotes.md)) | Check that `PlayEmote` returns true in step 3 |
| Whether AudioAnalyzer needs audible output to read levels | Unchecked ([AudioAnalyzer](https://create.roblox.com/docs/reference/engine/classes/AudioAnalyzer.md)) | Avoid it with offline envelopes |
| Device Simulator 40-pixel gap on custom devices | Open bug report | Step 1 |
| Remotion render speed on the M3 Pro | No benchmark | Time pilot #0 |
| Kokoro on Apple Silicon | `espeak-ng` missing; the model card does not mention Apple's GPU backends (MPS or MLX) | Step 4, after approval to install |
| stable-ts versus ElevenLabs alignment accuracy | No measurement | Compare on pilot #0 |
| TikTok `video.upload` review beyond the sandbox; YouTube no longer forcing unverified projects to private | Docs silent, or an unannounced reversal ([YouTube upload guide](https://developers.google.com/youtube/v3/guides/uploading_a_video)) | Step 7 |
| TikTok AI-label rules for generic text-to-speech | Secondary source only ([Hootsuite](https://blog.hootsuite.com/ai-disclosure-policy-for-tiktok/)) | Re-read TikTok's help pages before the first post |
| How far the "Classic avatars in commercial content" clause reaches | Wording only ([Roblox Name and Logo Guidelines](https://en.help.roblox.com/hc/en-us/articles/115001708126)) | Use custom outfits; ask Roblox before monetising |
| Moon Animator 2 current price and features | Not read | Before step 7 |
| Whether @larpniverse posted a Part 2 and what tools they used; Townrule's plot versus Oakgen's | Unresolved | Affects only our reading of the example |

### Dates that change the plan

| Date | What changes | What it means for us |
|---|---|---|
| Jan 2026 | US TikTok moves to a joint venture, and its algorithm is retrained ([9to5Mac](https://9to5mac.com/2026/01/23/tiktok-is-officially-us-owned-for-american-users-heres-whats-changing/)) | Treat older TikTok advice as stale |
| 30 Apr 2026 | Instagram's unoriginal-content penalty widens ([Tubefilter](https://tubefilter.com/2026/04/30/instagram-removes-algorithm-recommendations-repost-content-aggregator)) | Never repost anyone's clips |
| Jul 2026 | YouTube splits inauthentic content into three categories and applies them to whole channels ([Tubefilter](https://www.tubefilter.com/2026/07/13/youtube-inauthentic-content-monetization-policy-update/)) | A distinct storyline and outcome in every video |
| 24 Sep 2026 | New TikTok Community Guidelines take effect ([TikTok Community Guidelines](https://www.tiktok.com/community-guidelines/en/integrity-authenticity)) | Originality and labels govern For You eligibility |
| Oct 2026 | The rule-story wave peaks ([vidIQ](https://vidiq.com/youtube-stats/channel/@gneef/)) | "In this town" will be stale by our first post |
| 2 Dec 2026 | Instagram stops recommending unlabelled realistic AI content to new audiences ([TechCrunch](https://techcrunch.com/2026/12/02/instagram-cracks-down-on-undisclosed-realistic-ai-generated-content/)) | Label any Reel with a lifelike AI voice |
| From 7 Dec 2026 | YouTube starts excluding fully AI music from subscription payouts ([Tubefilter](https://www.tubefilter.com/2026/12/07/youtube-demonetizing-ai-music/)) | Prefer human-made library music |
| 8 Dec 2026 to 27 Jan 2027 | UK draft under-16 regulations laid; Ofcom consultation open ([Ofcom consultation](https://www.ofcom.org.uk/online-safety/protecting-children/consultation-guidance-for-social-media-services-on-new-duties-to-raise-the-user-age-to-16)) | A smaller logged-in teen audience in the UK |
| 6 Jan 2027 | OpenAI `tts-1`, `tts-1-hd` and `gpt-4o-mini-tts` shut down ([OpenAI deprecations](https://developers.openai.com/api/docs/deprecations)) | Never build on OpenAI text-to-speech |
| 1 Feb 2027 | Shorts revenue requires 10M qualified views in 90 days ([YouTube Help](https://support.google.com/youtube/answer/12504220)) | No Shorts income early on |
| 18 Feb 2027 | Avatar Joint Upgrade ([AnimationConstraint](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint.md)) | The director must never write Motor6D `C0`/`C1` |
| 26 Feb 2027 | OpenAI `whisper-1` and `gpt-4o-transcribe` shut down ([OpenAI deprecations](https://developers.openai.com/api/docs/deprecations)) | Align locally or with ElevenLabs |
| Apr 2027 | Dispositive motions in the Suno litigation ([AI Vortex](https://www.aivortex.io/legal/ai-case-law/suno-udio-music-ai/)) | Avoid Suno until it is settled |
| Early 2027 | Roblox place branching ([DevForum: Creator Roadmap](https://devforum.roblox.com/t/creator-roadmap-2026-fall-update/4880208)) | Sets stay one-writer-at-a-time in Studio until then |
| Pending | NO FAKES Act ([GovInfo](https://www.govinfo.gov/content/pkg/BILLS-119s4591rs/html/BILLS-119s4591rs.htm)) | No change; our consent rule is already stricter |

### Three next actions

Once the plan is approved and has a game folder, each of these can be done with nothing done first:

1. **Give the playtester video capture.** Add `mcp__Roblox_Studio__video_capture` to the tools line of `.claude/agents/studio-playtester.md` and to the allow list in `.claude/settings.json`, so the capture spike can run.
2. **Start the do-not-reuse list.** Create `docs/video/do-not-reuse.md` with the partying-town lines, Gneef's premises and Virlo's hooks named in this report.
3. **Decide on the new folders.** The humans approve or reject `src/shared/scenes/` and the Node and Python toolchain in `video/`, and record the decision in that game's `docs/decisions.md`.

## Conclusion

Production is no longer the scarce input in this genre. AI generators already turn out "In this town" videos for anyone, and the platforms have begun to penalise exactly that output. What stays scarce is a premise nobody has used and a signature viewers recognise: a voice, a recurring cast, a refrain people want to perform. The pipeline's value is therefore not volume. It makes a well-shot, well-timed original film cheap enough that the humans can spend nearly all their time choosing premises. By the same logic, a pilot should be judged by how many people stay past the first two seconds and how many send it on, not by a public view count that YouTube now inflates with every replay.

Owning the place gives a second advantage that copycats lack. The sets built for stories can become the game's world, so the videos double as marketing once the game exists. That only holds if the stories stay original enough to survive the inauthentic-content rules, and if the music is treated as commercial from the first post. The format to build for is not "In this town", which peaked in October. It is the engine underneath it, shared by fruit dramas and microdramas: one clear rule or wrong, one reversal and a payoff worth sending, told safely for an audience of 13 and up.
