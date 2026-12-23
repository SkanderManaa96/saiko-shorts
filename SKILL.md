---
name: saiko-shorts
description: Make a finished vertical Roblox story Short (YouTube Shorts, TikTok, Reels) from one idea - hook and script, voices, original music and sound effects, block characters and sets, drawn on the computer or filmed in Roblox Studio, word-timed captions, checks, thumbnail, title, description and tags. Use when someone wants a Roblox story video, an "In my town" style Short, a narrated Roblox skit, or wants to fix, re-voice or re-film one made with this skill.
---

# Saiko Shorts

One idea in, one finished Short out. You write the story and the shots; the scripts in `tools/` do the slow work. The person only makes choices.
In this file, `SKILL` means the folder this file is in. Run every tool with Python 3.10 or newer: `python SKILL/tools/<tool>.py`. Run a tool without arguments to read its options.

## Rules that do not bend
- **Stop where it says STOP** and wait for a yes. Never publish, upload or post anything yourself.
- **Never ask for a password or a key in the chat**, and never print one. Keys go into `SKILL/.env`, typed by the person.
- **Everything is original.** No copied scripts, characters, music, logos, real people or voices imitating them. Take a structure from a video someone likes, never its content.
- **Safe for a young audience.** Nobody is hurt on screen, no swearing, no scares for their own sake. Never show a viewer's name unless they typed it as a username and the person agrees; never make a real viewer the joke.
- **Respect the Roblox account.** The kit uploads nothing and inserts nothing from the Creator Store. If Studio says the user is moderated, banned or signed out, stop. Tell the person to read the notice on roblox.com. Never work around it.
- **Say what you really checked.** You see pictures, not motion, and you cannot hear. Ask the person to watch and listen once.

## Set up (first time)
1. `python -m pip install -r SKILL/requirements.txt`
2. `python SKILL/tools/voice.py check` shows which voices are ready. The free voice needs no account.
3. Node.js, for `film.py preview` and `film.py draw`: a drawn film of the scene, no Roblox needed. The first use downloads a small browser, which can take a few minutes.
4. Only for filming in real Roblox (Windows): Roblox Studio installed and signed in, and its MCP server switched on (Studio's Assistant settings, MCP servers; guide: create.roblox.com/docs/studio/mcp). The person makes a **new** empty Baseplate place and saves it to a file with a clear name. Never film in a place they care about without asking.

## Make a video
Work in the person's own folder: `videos/<short-name>/`. `SKILL/example/` is a complete small video; copy its shape, never its story.

| # | Step | How |
|---|---|---|
| 1 | **Idea** | Read `references/story.md`. Offer 5 ideas: opening line, what we see, the turn, the last line. Say which one you would make and why. **STOP** |
| 2 | **Script** | Write the lines, 20 to 60 seconds. Read it once as a stranger: is it clear in 2 seconds, is every line something you can see? **STOP** |
| 3 | **Voice** | Put the lines in `story.json`, then `voice.py make <video>`. Give them `voice/voice.mp3`. Too slow or fast: change `speed`. **STOP** |
| 4 | **Shots** | `edit.py plan <video>` lists the time of every spoken word. Write `shots` in `story.json`: one clear action each, a new picture every 1 to 3 seconds. Then `edit.py animatic <video>`: cards with the real voice, music and sounds. |
| 5 | **Scene** | Read `references/studio.md`. Write `cast.luau`, `sets.luau`, `shots.luau`. |
| 6 | **Preview** | `film.py preview <video>`: fix every `CHECK` line, then look at `sheets/preview.jpg` and fix what is unclear. |
| 7 | **Draw** | `film.py draw <video>` films every shot without Studio into `takes/` (name shots to redo only those). `film.py sheet <video>`, look at it, fix, show the person. **STOP** Then go to step 9, unless they want real Roblox pictures. |
| 8a | **Studio** (optional) | With the place open: `film.py push`, `play`, `still`, `check`. Look at `sheets/still.jpg`: real light and colours show only here. Show the person. **STOP** |
| 8b | **Film** (optional) | `film.py roll <video>` films and cuts every shot. Then `stop`, and `sheet` to look at the takes. Studio's window must stay visible. |
| 9 | **Finish** | `edit.py render <video>`, `check.py <video>`. Look at `out/contact.jpg` and `out/opening.jpg` yourself before you say it is done. |
| 10 | **Package** | Read `references/publish.md`. Always deliver thumbnail, title, description, tags and a pinned comment with the video. **STOP: they publish it themselves.** |

To change one shot later: edit it, `draw <video> <shot>`, `render` (in Studio: `push`, `play`, `roll <video> <shot>`, `stop`, `render`). Nothing else has to be made again. A line that changes gets a new voice, and shots whose length changed are listed by `edit.py plan`.

## story.json
```json
{
 "title": "Every Lie Turns Off A Light",
 "place": "MyPlace",
 "speakers": {
  "narrator": { "provider": "free", "voice": "en-US-AnaNeural", "speed": 1.12, "actor": "me" },
  "mom": { "provider": "free", "voice": "en-US-AvaNeural" }
 },
 "lines": [ { "say": "In my town, every lie turns off a light." }, { "who": "mom", "say": "Did you eat the cake?", "pause": 0.4 } ],
 "shots": [ { "id": "a1", "line": 0, "see": "Night street. A lamp goes dark", "sfx": [["whoosh", 0]] },
            { "id": "a2", "line": 0, "at": "light", "see": "Close on the lamp" } ],
 "music": [ { "from": "a1", "mood": "playful", "level": -15 } ],
 "overlays": [ { "shot": "a2", "at": 0.2, "text": "ONE LIE", "y": 0.16 } ]
}
```
- `lines`: `pause` = silence after the line in seconds (0.12 if left out). `read` = how the voice should say it when the spelling misleads. `"lips": false` = nobody's mouth moves (a voice from elsewhere).
- `speakers`: `actor` = whose mouth moves, if it is not the speaker's own name. Fish Audio: `"provider": "fish", "voice": "<id>"`. ElevenLabs: `"provider": "elevenlabs", "voice": "<id>"`. The person's own voice: record the lines in order in one file, then `voice.py import <video> <file>`.
- `shots`: `line` = the line it starts on, `at` = a spoken word (`"light"`, `"the#2"`, `"light+0.2"`) or seconds. `sfx` = `[name, seconds into the shot, extra dB]`. `"flash": "white"` = a flash on the cut.
- `music`: moods and sound names: `python SKILL/tools/sound.py list`. `"none"` = silence, strong just before a big moment.
- `caption_y`: height of the captions, 0.72 if left out. Keep faces above them.

## What makes it good
- The first picture already shows the rule or the problem. No intro, no logo, no greeting.
- Every shot shows the verb of its line. "Stands and talks" is not a shot.
- One picture, one idea. Big readable faces for feelings, one wide shot when the place changes.
- The ending answers the opening in a way nobody expected, then asks one question that is fun to answer.
- Quiet before loud: drop the music just before the twist.

## Files
`references/story.md` ideas, script, hook | `references/studio.md` characters, sets, camera, every command of the rig | `references/publish.md` thumbnail, title, description | `references/troubleshooting.md` when something fails | `example/` a complete video folder
