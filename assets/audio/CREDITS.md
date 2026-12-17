# Audio credits

The music and the recorded effects are **CC0 1.0 Universal** (public domain):
free to use and to change, no credit required. These are the people to thank anyway. All of it was
fetched from GitHub; the OpenGameArt files came by way of the
[zuujis-cc0](https://github.com/zuujis-cc0) mirrors, and every mirror used
carries a CC0 licence file.

No recording is used as it came: each file was trimmed, filtered, level-matched and
re-encoded, and many are two or three recordings laid together.

## Music

| File | Track | By |
|---|---|---|
| `music_calm` (Meadow, menu) | [Sunset Walk](https://opengameart.org/content/sunset-walk-ambient-quiet-sweet-loop) | KiluaBoy |
| `music_hushed` (Forest) | [Ambient Relaxing Loop](https://opengameart.org/content/ambient-relaxing-loop) | isaiah658 |
| `music_exposed` (Rocky Cliffs) | [Fairies Talking](https://opengameart.org/content/sci-fi-adventure-eastern-quiet-piano-loop) | KiluaBoy |
| `music_thin` (Snowline) | [Snowfall](https://opengameart.org/content/snowfall) | Kistol |
| `music_vast` (Glacier) | [Snow Theme, slowed](https://opengameart.org/content/snow-theme) | CleytonKauffman |
| `music_violent` (Storm Peaks, and bosses) | [Eye of the Storm](https://opengameart.org/content/eye-of-the-storm) | Joth |
| `music_serene` (Above the Clouds) | [Underwater Ambient Pad](https://opengameart.org/content/underwater-ambient-pad) | isaiah658 |
| `music_weightless` (Space Ascent) | [Outer Space Loop](https://opengameart.org/content/outer-space-loop) | wipics |

## Made for this game

Nearly every sound effect is **synthesised from scratch** by
`tools/audio/make_sounds.py`, with no recording and no library in it: every
blow, monster, boss, coin, skill, fanfare and menu whoosh. `SOUNDS` at the foot
of that script is the list. There is nobody to credit.

## Recorded effects

| File | Made from | By |
|---|---|---|
| `step_grass`, `step_snow`; part of `step_rock`, `step_ice`, `step_dirt` | [Impact Sounds](https://kenney.nl/assets/impact-sounds) | Kenney |
| `ui_click`, `ui_hover` | [Interface Sounds](https://kenney.nl/assets/interface-sounds) | Kenney |
| part of `step_dirt`, `step_rock` | [Different steps](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud) | TinyWorlds |
| `thunder` | [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2) | rubberduck |
| `wind_light`, `wind_gust`, part of `wind_heavy` | [windy ambient noise](https://opengameart.org/content/windy-ambient-noise) | - |
| part of `wind_heavy` | [wind1](https://opengameart.org/content/wind1) | Luke.RUSTLTD |
| `birds` | [Ambient Bird Sounds](https://opengameart.org/content/ambient-bird-sounds) | isaiah658 |
| `rain` | [Rain (loopable)](https://opengameart.org/content/rain-loopable) | Ylmir |

A number on the end (`step_snow_3`) is another take of the same sound;
`AudioManager.play()` picks between them.

## Caveat: measured, not heard

These were made, chosen and mixed without being listened to. Every file was
measured instead (`tools/audio/measure.py`; the table is in docs/EFFECTS.md):
length, loudness, peak, silence at both ends, how bright it is, and how well the
two ends of a loop meet. That is enough to know nothing is silent, clipped,
shrill or badly matched. It is not enough to know that it sounds *right*.
