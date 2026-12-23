# When something fails

Every tool stops with a line that starts with `STOP:` and says what to do. More help:

| What you see | What to do |
|---|---|
| "no Studio window has the place open" | Open the place file; its name must equal `place` in story.json. Switch the MCP server on in Studio's Assistant settings, then restart Studio. |
| "User is moderated", 403, or models that do not load | Stop. The person has to read the notice on roblox.com. Do not look for a way around it. |
| `film.py draw` stops or is very slow | It needs a graphics driver that works in Chrome. Update the driver, close games, draw fewer shots at a time. |
| "is not spoken in shot" | The word belongs to a line outside this shot, or the shot starts after it. `edit.py plan` before the shots exist shows every word with its time. |
| "the scene has a mistake" | The first lines name the file and the line. Fix it, `stop`, `push`, `play`. |
| Still pictures are pink | The shot has a mistake (see Studio's output), or the picture was taken too early. Run it again. |
| Pictures lie on their side in Studio | That is right. The camera is turned so a wide window films a tall video. |
| "found N shots in the recording but expected M" | Studio was covered or too slow. Keep its window visible, close other programs, film fewer shots at a time. |
| "The recording was not found" | Studio may save it elsewhere in your version: find the .mp4 and use `film.py cut <video> a1,a2 <file>`. |
| Everything is too dark or too bright | The preview cannot show this. Take stills in Studio, then change the mood or add `X.light`. |
| Soft pictures | Make the Studio window bigger, close its side panels, set the graphics quality to the highest level. |
| "TOO SHORT" in `edit.py plan` | The voice changed after filming. Push and film that shot again. |
| The free voice fails | It is an unofficial door to Microsoft Edge's voices and needs internet. Lines that worked are kept: run the same command again after a few minutes. Or use another provider or your own recording. |
| Studio's filming on a Mac | Not tested. Script, voice, sound, preview, drawing, edit and thumbnail do not need Windows. Set `STUDIO_MCP` to the server's path to try. |
