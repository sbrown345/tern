# Making the sounds and voices again

To build Tern, you only need `bun game/art/getsounds.ts`. This page is for a new sound or line, or for replacing one.

They were made with ElevenLabs' models through [fal.ai](https://fal.ai), on a paid account, in December 2026. Agents can use fal's MCP server. The same words give a different recording each time, so a new one won't match the old one. Making all of them again costs roughly $1. Ask the user before spending credits.

## Sound effects

Model: `elevenlabs/sound-effects/v3`

| Input | Effects | Level backgrounds (`bed…`) |
|---|---|---|
| `text` | The words of `asked` in [`sounds.json`](sounds.json), without the length at the end | The same |
| `duration_seconds` | The length at the end of `asked` | 15 |
| `prompt_influence` | 0.4 to 0.7, mostly 0.6 | 0.5 |
| `loop` | Left out | `true` |
| `output_format` | `pcm_44100` | `pcm_44100` |

[`layers.json`](layers.json) has the words for the parts that `layers` in `sounds.json` mixes together. The last five, `shot` to `link`, were made as above. The rest came from the older model `fal-ai/elevenlabs/sound-effects/v2`, with `prompt_influence` 0.5 and `output_format` `mp3_44100_192`.

1. Ask for the sound. For another take, ask again with the same words.
2. Save it as a mono 16-bit FLAC in `.cache/tern-sounds/takes`, named after the sound: `boom.flac`, then `boom2.flac`.
3. Run `bun game/art/sounds.ts`. It writes every wav again, and a different ffmpeg changes them slightly, so in both repos keep only the changes to the sounds you meant to replace.
4. Commit the take and its wav to the private repo `tern-sounds`, and `files.json` here. Never commit the sounds here.

## Voices

Model: `elevenlabs/tts/eleven-v4`

| Speaker | `voice` | `stability` |
|---|---|---|
| Mechanic | `George` | 0.4 |
| Keeper | `Lily` | 0.6 |

Both use `output_format` `pcm_44100` and `timestamps` `true`.

[`lines.json`](../voice/lines.json) has each line's speaker, words and acting. The acting goes in front in square brackets, with an empty line between lines:

```text
[tired, quiet, dry] Night shift. Just me, and twelve sleepers.

[puzzled] Door's dead. The fuse box must be by the shelves.
```

1. Ask for many lines of one speaker at once, so that the voice stays the same. The mechanic's took two requests and the Keeper's one.
2. Cut them apart by the timestamps, and save each as `game/voice/takes/NAME.flac`.
3. Run `cd game/voice && bun install && bun speak.ts`. It trims and evens them out, and puts the Keeper on the station's loudspeakers.
