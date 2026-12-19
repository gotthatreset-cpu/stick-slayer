# Audio credits

The recorded effects are **CC0 1.0 Universal** (public domain):
free to use and to change, no credit required. These are the people to thank anyway. All of it was
fetched from GitHub; the OpenGameArt files came by way of the
[zuujis-cc0](https://github.com/zuujis-cc0) mirrors, and every mirror used
carries a CC0 licence file.

No recording is used as it came: each file was trimmed, filtered, level-matched and
re-encoded, and many are two or three recordings laid together.

## Music

All eight pieces are **made for this game**, from scratch, by
`tools/audio/make_music.py`: no recording and no library in them, and nobody to
credit. (Up to version 1.2.0 the music was other people's CC0 work.)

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
| `rain` | [Rain (loopable)](https://opengameart.org/content/rain-loopable) | Ylmir |

A number on the end (`step_snow_3`) is another take of the same sound;
`AudioManager.play()` picks between them.

## Caveat: measured, not heard

These were made, chosen and mixed without being listened to. Every file was
measured instead (`tools/audio/measure.py`; the table is in docs/EFFECTS.md):
length, loudness, peak, silence at both ends, how bright it is, and how well the
two ends of a loop meet. That is enough to know nothing is silent, clipped,
shrill or badly matched. It is not enough to know that it sounds *right*.
