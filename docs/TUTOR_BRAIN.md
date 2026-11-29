# The tutor brain and voices: how to change them

Scol has two separate "AI" jobs. No key is ever inside the app.

| Job | What it does | Where it runs | What it uses now |
| --- | --- | --- | --- |
| **Brain** | Teaches each level in the tutor's own words, answers the child's questions (🎙️) and "🤔 Explain more" | The `brain` function in the Supabase project `scol` | A list of AIs tried in turn: OpenRouter free → Google Gemini → Gemini Lite → Kimi |
| **Voice** | Speaks every line, each character in its own voice | The `brain` function (`mode: speak`): made once with Gemini speech and kept in the Supabase storage bucket `voices`, then kept on the phone | Gemini voices (one per character); Microsoft Edge voices only as a stand-in |

Lessons are fixed text in `content/`, checked by people. Questions, hints, answers and explanations after a mistake
are always said exactly as written. The teaching steps (`## say`) are different: before a level starts, the brain
reads the whole lesson and writes what the tutor says at each teaching step, like a real tutor would: it starts from
something the child knows, points at the picture on the board, keeps every fact and number of the written step, adds
nothing new, and ends with a small check or a bridge to the next step. The written lesson line stays on screen under
the tutor's words, so a parent can always see the checked text.

How this stays within free AI limits: a level is written **once** per language, tutor and mood, and the result is kept
on the server (table `brain_teach`) and on the phone. Every other child gets the same words without asking the AI
again, and a level that was taught once works offline. The teach request sends only lesson text and a random
phone id, never anything about the child. Parents can turn it off in the Parents area ("The tutor teaches in its own
words"); then the tutor reads the lines as written, as before. The `PROMPT_VERSION` constant in the brain function
makes every level be written again when the teaching prompt changes.

The brain also says which pieces of the board picture the tutor should touch while speaking (for example the three
corners of a triangle while counting them), so the tutor floats over the board instead of only moving left and right,
and a child who finds the words hard can follow the pictures. Each piece of a picture is numbered in the request.

The child's own questions and "Explain more" are still answered live, one call each.

**Hello and the child's name:** the first line of every level is a random hello from `intro` in
`content/_app/phrases.json`; about half of them use the child's first name (`{name}`). This is said by the phone, never
sent to the AI, so the brain's cached lesson stays the same for every child.

## The tutor's rules, whatever AI is behind it

`supabase/functions/brain/rules.ts` is the tutor's charter: a short list of rules every mode (teaching a level, a live
talk, reading progress) starts from, for every provider in `brain.json`. Change a model or add a company and the rules
still hold. In short: a patient one-to-one tutor, never a narrator; short sentences and the simplest words; start from
what the child knows; the child's name now and then; wrong answers corrected kindly, never the bare answer first; keep
the talk two-way with a short question back; only true facts, within the syllabus; never the screen, never personal
details, never unsafe topics; plain spoken text. Edit the file, commit, and the deploy applies it.

## Three jobs

- **Teach** (`mode: teach`): a whole level written out and cached, with the board items to touch (see below).
- **Talk** (no mode): one turn of a live, two-way conversation. The app sends the last six turns, the lesson notes, the
  child's first name and a short progress summary (name replaced by `{name}`), so the tutor can be personal and answer
  "how am I doing?". The Ask sheet listens again after each answer until the child taps **End**.
- **Report** (`mode: report`): the weekly report told in the tutor's own words, for the parent (Listen in the Parents
  area) or the child. Cached until the facts change; the name is put back on the phone.

## When one AI runs out, the next one answers

`content/_app/brain.json` has a `providers` list. The brain tries them top to bottom: if one is busy, out of free
requests or broken, the next one answers. The app does not change. Each entry:

```json
{
  "name": "Google Gemini",
  "base_url": "https://generativelanguage.googleapis.com/v1beta/openai",
  "model": "gemini-flash-latest",
  "key_secret": "GEMINI_API_KEY"
}
```

- **Reorder** the list to change which AI is asked first.
- **Add a company:** any service that speaks the OpenAI "chat completions" format works. Add its key as a GitHub
  secret, then add an entry. Examples:

| Company | base_url | example model | key_secret |
| --- | --- | --- | --- |
| OpenRouter | `https://openrouter.ai/api/v1` | `google/gemma-4-31b-it:free` | `OPENROUTER_API_KEY` |
| Google Gemini | `https://generativelanguage.googleapis.com/v1beta/openai` | `gemini-flash-latest` | `GEMINI_API_KEY` |
| Hugging Face | `https://router.huggingface.co/v1` | `Qwen/Qwen3-32B` (any chat model it lists) | `HF_TOKEN` |
| Kimi (Moonshot) | `https://api.moonshot.ai/v1` | `kimi-k3` | `KIMI_API_KEY` |
| DeepSeek | `https://api.deepseek.com/v1` | `deepseek-chat` | `DEEPSEEK_API_KEY` |

- **Wrong model name?** The deploy log ("Deploy tutor brain" in the Actions tab) tests every AI in English and
  Malayalam, and when a name is wrong it prints the names that key can use.
- `fallback_models` (OpenRouter only) are other free models tried inside the same OpenRouter account. Note that
  OpenRouter's free limit (50 a day) counts for the whole account, so a *different company* is the real backup.

Commit the change: the deploy runs by itself. Edit only the values; the file must stay complete, from `{` to `}`.

**Limits** (also in `brain.json`): `device_limit` questions per phone per day (40) and `daily_limit` for all phones
together (1000). They stop anyone from running up your bill, because the server address in the app is public.
A level served from the server's memory does not count; only a level written for the first time does.

**Mood:** the parent's "Tutor's mood" setting (Happy, Normal, Calm, Strict) is sent along, so answers match the mood.

## Voices

Each tutor in `content/_app/tutors.json` has a `voice` per language, plus `rate` (speed) and `pitch`:

```json
"voice": { "en": "en-IN-PrabhatNeural", "ml": "ml-IN-MidhunNeural" }, "rate": "+6%", "pitch": "+8Hz"
```

Indian Edge voices: English `en-IN-NeerjaNeural`, `en-IN-NeerjaExpressiveNeural` (women), `en-IN-PrabhatNeural`
(man); Malayalam `ml-IN-SobhanaNeural` (woman), `ml-IN-MidhunNeural` (man). Any other Edge voice name works too
(the full list: run `pip install edge-tts` then `edge-tts --list-voices`). Different `rate` and `pitch` make the
same voice sound like a different character.

- **Add a new voice to a tutor:** change its `voice`, `rate` or `pitch`, commit. Nothing else is needed.
- **Add a new tutor:** copy a tutor block, give it a new `id`, name and voice.
- `"ready_made": true` (only Mio now): the "Make tutor voices" workflow makes all lesson lines ahead of time, so
  Mio also works offline. Other tutors' lines, the brain's teaching and answers, and every line in a mood other than
  normal are made on the phone the first time they are needed (the whole lesson is prepared while the child listens
  to the first line) and kept, so the second time is offline too.
  Making every tutor ready-made would add about 60 MB per tutor to the repository.
- **The phone's own voice is never used.** Every line is an Edge voice: a ready-made file, or made on the phone
  (long lines such as the parent report or a brain answer are made sentence by sentence, each tried three times,
  so the voice starts quickly and one slow connection does not silence the tutor). Without internet a new line is
  shown as text only. The Parents area shows the last voice problem in plain words ("Voice: ..."), which is the first
  thing to look at if a line was silent. The app refreshes its list of ready-made files when a level starts, looks for
  a ready-made file even when its list is old, learns the server's clock if Edge refuses (a phone clock that is off
  used to mean no Edge voice at all), and in a mood other than normal falls back to the normal-mood ready-made file.
- The mood setting changes speed and pitch on top of the tutor's own setting.

Hugging Face also has free Malayalam voice models (for example AI4Bharat's Indic Parler-TTS). They need a GPU
server to run fast enough, so they are a later option, not a free one.

**Before a paid launch:** the Edge voices are free but not licensed for commercial apps. Switch to a licensed
voice service (for example Azure Speech, which has these same voices, Google Cloud Text-to-Speech or Sarvam AI).

## Malayalam lessons

Maths has Malayalam written by hand. EVS Malayalam was added by AI with the "Add Malayalam to lessons" workflow
(`tools/translate_lessons.py`): it only adds `ml:` lines and keeps every English line exactly, and a file is saved
only if it passes the lesson check. **A Malayalam teacher should read the EVS Malayalam before launch.** To add
Malayalam to new English lessons, run that workflow from the Actions tab.

## Children's data

When questions are on, the words of the question and the lesson topic go to the brain and to the AI company.
The child's name, progress and voice recording are never sent; speech is turned into words by the phone.
Questions are off until a parent turns them on, and the switch explains this. Before launch, have the consent wording
checked against India's DPDP rules for children's data.

## Pictures

`visual: picture 🌱 💧` in a lesson asks for a cartoon drawn from that step's English words. The "Make pictures" workflow
(`tools/build_pictures.py`) draws the missing ones after every content change and once a day: with Gemini's image model
(`GEMINI_API_KEY`, free but a small daily limit), and when that is used up, with the same model through OpenRouter
(`OPENROUTER_API_KEY`, paid, a few rupees for all the pictures). Change `SCOL_IMAGE_MODEL_OPENROUTER` in the workflow
to use another image model there. It and saves them in the chapter's `images/` folder; the app shows the emoji until a picture has arrived.
To redraw a picture, change the step's words (or delete the file). The style line at the top of the tool sets the look.

## The characters' Gemini voices

Each tutor in `content/_app/tutors.json` has a `gemini_voice` (the same voices as the Gemini Live app: Mio Aoede,
Leo Puck, Yuki Kore, Ruby Zephyr, Ollie Charon) and a `style` that tells Gemini how the character talks. The app asks the brain server for a line
(`mode: speak`); the server makes it once with Gemini speech, keeps it in the public storage bucket `voices`, and hands
every later phone the same file. The phone keeps its copy, so a lesson heard once works offline. The Gemini key stays on
the server: the deploy takes the first of `NEW_GEMINI_API_KEY`, `GEMINI_NEW_API_KEY`, `GEMINI_NEW_KEY`, `NEW_GEMINI_KEY`,
`GEMINI_LIVE_API_KEY`, `GEMINI_LIVE_KEY`, `GEMINI_KEY`, `GEMINI_API_KEY` that is set (the deploy log says which). Speech
models are tried in the order of `voice_models` in `brain.json`; the deploy log lists the ones the key can use.

**Gemini Live voice.** Gemini speech has a small daily quota. When every speech model is out of quota (429), the
server makes the line with the Gemini Live native-audio model instead (same character voice, its own larger quota,
English and Malayalam), and keeps using it for ten minutes before trying speech again. Greetings and character hellos
ask for the Live voice first (`live: true`) because it sounds the most like a real person. Lines are kept under
`voices/g4/`.

**Only the words are spoken.** The text sent to a voice is only the line itself, never an instruction (an
instruction such as "Say this as a teacher..." gets read out). The Live voice gets its role in its system
instruction, and the server checks what it actually said (its transcript) against the line: a recording that read
out an instruction, answered the line, or added words is thrown away (`notTheLine`).

**Like a teacher, not a show.** The character `style`s describe a calm, natural teacher (no exaggerated excitement).
On the home screen the tutor greets the child by name and time of day in one flowing sentence (`welcome`,
`nextLesson`, `tapGo` in `phrases.json`). Now and then (about one line in seven, never close together, never before a
short word of praise) the tutor takes a quiet breath or a soft sigh before speaking (`breathPcm` in `pcm_out.dart`).

**One fixed voice per character, spoken live.** Every line the tutor says (lessons, greetings, praise, the
parents' report) is spoken by one Gemini Live session in the character's own Gemini voice (`app/lib/live_speaker.dart`):
the phone opens a voice-only session (no microphone) when a lesson or the parent screen opens, sends each line as a
`[SCREEN]` message, and plays the voice as it arrives. Nothing is made ahead line by line, so there are no bursts of
requests; one session per lesson stays far inside the key's limits (a phone may open 200 live sessions a day). The
session closes after three quiet minutes. If no live session can be had (no internet, a limit), lines already kept on
the phone still play, and anything else is shown as text; after a refused start the phone waits two minutes before
trying again, and after a "limit" answer from the server it asks for no new voice lines for ten minutes. The Live
button in a lesson opens a separate two-way talk with the microphone; the voice-only session closes while it runs.

**A fresh voice for every lesson.** Each lesson claims the live voice when it opens and gets a new session, so
the tutor never carries on with the lesson before; leaving a lesson (the close button, the Back gesture or
finishing it) stops the voice at once and ends that session.

**Back in a lesson.** The ◀ button beside Next shows and explains the previous teaching step again. Going forward
again skips questions already answered, so nothing is scored twice.

The server's per-line voice (`mode: speak`) now uses Gemini speech only. Its Live-voice backup was removed: asked to
read a line, the Live model often answered it instead ("now can you point to the healthy food"), and dozens of short
Live sessions at once used up the key's live limit, which made the lesson's Live button fail.

**The weekly report** is prepared when the parent screen opens: the tutor brain's words and the voice for them
are made in the background, so Listen starts at once.

**The mouth and the board follow the voice.** While a line plays, the app reads the loudness of the sound to open and
close the mouth, and follows how far through the line the voice is. The brain gives each board touch the word it
belongs to (`touch: [{item, at}]`), so the tutor reaches each picture as the word is said.

## Speed: everything is made ahead

The **Prepare lessons** workflow (`tools/prepare_lessons.py`) asks the server to teach every lesson for every tutor in
English and Malayalam and to make every line in every character's voice, after each brain deploy, after lesson changes,
and once a day. What is ready costs nothing, so each run finishes a little more (limits per run: `SCOL_PREPARE_TEACH`,
`SCOL_PREPARE_SPEAK`). In the app, the next lesson is prepared while the child is still on the current one (and the
tutor's pick is prepared on the home screen), so tapping on starts at once.

**Not the same words every time.** Each lesson has three wordings from the brain, used in turn when a child repeats a
lesson; praise, "try again" and the other shared lines have several wordings each (`tutors.json`, `phrases.json`) and
the app never repeats one it said in the last few lines.

## Clean sound

Every Gemini voice line is cleaned on the server before it is kept: a short burst of noise after the last word (which
speech models sometimes add) is cut, the silence at both ends is trimmed, and the line fades in and out. The phone
plays these lines as raw sound straight to the speaker (`app/lib/pcm_out.dart`), the way the Gemini Live app does,
instead of through the media player, and smooths the ends again, so a line never ends on a crackle or a click.
The phone plays these lines with its own small Android player (`app/android_extra/MainActivity.kt`, channel
`scol/speaker`), built the way the Scol by Google app plays Gemini audio: an AudioTrack with a roomy buffer, fed in
large blocks from a background thread. Whenever there is nothing to play it is given silence, so it never runs dry
(on some phones a dry speaker buzzes or crackles right after the tutor stops), and at the end of a line it is
paused and emptied while silence is still playing, then closed.

## Live lessons

The **Live** button in a lesson (top bar) teaches the whole lesson through one Gemini Live talk, as the Scol by
Google app does. The live tutor gets the lesson's steps and the tutor charter. Every line the tutor would say
(each teaching step, question, praise, hint) goes to it as a `[SCREEN]` message with what is on the board, and it
says it at once in its own words and voice; the child can talk to it at any time (the microphone stays on, in
the phone's echo-cancelling voice mode). Tap Live again to go back to the recorded voice.

## Gemini Live

The 🎙️ button starts a live spoken talk with the tutor through Gemini Live, in the character's own voice
(`app/lib/live.dart`). The Gemini key never goes into the app: the phone asks the brain server for a one-use pass
(`mode: live`, Gemini's "ephemeral token", valid for two minutes to start and half an hour in all), and the server
sends the tutor charter along with it. The phone adds the lesson, the child's first name and a progress summary,
records the microphone in the phone's echo-cancelling voice mode, and plays the tutor as it speaks. The two take
turns: no microphone sound is sent while the tutor speaks or for 0.7 s after (otherwise the tutor hears itself from
the speaker and keeps answering itself), and Gemini waits for 0.9 s of quiet before it decides the child has finished.
Tapping the tutor stops it so the child can speak; the red End button stops the talk. Each phone may start 30 live talks a day. If a live talk cannot
start (no internet, the limit), the sheet falls back to the phone's speech recognition and the tutor brain. The
model is `live_model` in `brain.json`; the deploy log holds a real live talk with a pass to show it works.
