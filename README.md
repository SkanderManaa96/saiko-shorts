# Saiko Shorts

A free skill for [Claude Code](https://claude.com/claude-code) that turns one idea into a finished Roblox story Short: script, voices, original music, filming, captions, thumbnail and title.

Made by **SaikoSkan** ([youtube.com/@SaikoSkan](https://www.youtube.com/@SaikoSkan)).

> **Beta.** The script, voice, sound, preview, editing and thumbnail tools were tested from a clean install on Windows. That includes a full video drawn without Roblox. Filming inside Roblox Studio was tested only against a simulated Studio, and the Fish Audio voice has not been tested yet.

## What you need
- **Claude Code** with an account that includes it.
- **Python 3.10+** and **Node.js** (both free).
- **Windows.** Mac and Linux may work, but that is not tested.
- **Optional: Roblox Studio** (free), only if you want to film in real Roblox instead of the drawn look.
- A voice: the free one works without an account. Fish Audio and ElevenLabs work with your own key, and they may charge you. Your own recorded voice works too.

## Install
Windows PowerShell:
```powershell
git clone https://github.com/SkanderManaa96/saiko-shorts "$HOME\.claude\skills\saiko-shorts"
python -m pip install -r "$HOME\.claude\skills\saiko-shorts\requirements.txt"
```
Mac or Linux:
```bash
git clone https://github.com/SkanderManaa96/saiko-shorts ~/.claude/skills/saiko-shorts
python3 -m pip install -r ~/.claude/skills/saiko-shorts/requirements.txt
```
Start Claude Code in an empty folder and type:
```
/saiko-shorts In my town, nobody is allowed to say the word "Monday"
```

## Two ways to film
**Drawn (default):** your computer draws the same block characters and sets. No Roblox account, nothing to open. It looks like a toy-block cartoon, not like Roblox itself.

**In Roblox Studio (beta, Windows):**
1. Open Roblox Studio, make a **new Baseplate**, and save it to a file.
2. Switch on Studio's MCP server ([Roblox's guide](https://create.roblox.com/docs/studio/mcp)).
3. Keep the Studio window visible while it films. The picture lies on its side; that is how a wide window films a tall video.

Claude shows you the idea, the script, the voice and pictures of the scene, and waits for your yes each time. It never publishes anything.

## Good to know
- **Keys** belong in a file called `.env` in the skill folder (copy `.env.example`). Never paste a key into a chat, and never upload `.env`.
- **What goes online:** your lines are sent to the voice service you choose. The first time it listens to a recording, a speech model is downloaded once. Filming, music and editing happen on your computer.
- **Your account:** follow Roblox's rules. The kit uploads nothing to Roblox and uses nobody else's models. Your stories are still your responsibility.
- **Try the example:** `python tools/voice.py make example`, then `python tools/film.py draw example` and `python tools/edit.py render example`.

## Licence
MIT, see [LICENSE](LICENSE). Fonts and credits: [CREDITS.md](CREDITS.md). Not affiliated with or endorsed by Roblox, Anthropic, YouTube, Fish Audio, ElevenLabs or Microsoft. Roblox is a trademark of Roblox Corporation.
