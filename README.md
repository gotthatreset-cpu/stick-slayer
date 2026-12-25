# Stick Slayer

A man who should have stayed dead walks down a road full of things that did not
either, and cuts them down by torchlight. You tap to hit
harder, spend the gold on gear and the levels on a tree of skills, and come back
stronger for the boss that got away.

Made with Godot 4.7.2 for Windows (wide), iPhone (upright) and Android
tablets (either way).

![The Blighted Fields](docs/shots/meadow.jpg)

<img src="docs/shots/phone.jpg" width="280"> <img src="docs/shots/boss_phone.jpg" width="280">

## Playing it

- **Windows:** download `StickSlayer.exe` from the latest release and run it.
- **iPhone:** the release has an unsigned `.ipa`; install it with a sideloading
  tool using your own Apple ID. See [docs/IOS.md](docs/IOS.md).
- **Android tablet:** download the `.apk` on it and tap it. See
  [docs/ANDROID.md](docs/ANDROID.md).

**The same game on all of them:** make an account on the title screen, or from
Settings or the pause menu, log in with it on the others, and the five saves follow. It is not needed to play. What is
kept, and where: [docs/PRIVACY.md](docs/PRIVACY.md).

**A save as a text file:** Saves, To file; and Load a save on the other side. It is
locked, and a changed one does not open.

Tap to hit (it takes energy), buy gear with gold, spend skill points in a tree
of 792 stars, and beat the boss of stage 100 to finish a world. Then ascend, and
let the guardians help with the next time round. The **Automator**, a node of the
tree, plays by a plan you write: when, and what, line by line. Hold a finger on a skill, or
the mouse over it, to see what it costs. On a phone, tap the open tab at the bottom
to fold the menu away. The corners button puts the tree on the whole screen, and
his looks and numbers are in Settings.

At level 10 five new branches open round the middle of the tree: the **paths**, all as
quick as each other. Whoever learns the first star of one becomes Frankenstein
(strength), the vampire (speed), the werewolf (rage), the necromancer (the dead fight
for him) and the reaper (critical blows). Each has a body, a way of fighting and
four skills of its own. Between those he has learnt he can change over at any time, by a
tap on the portrait.

Further on there are **artifacts**, made of the shards that bosses leave; six
**timed challenges** with bronze, silver and gold; **plans** that spend the skill
points for you, and that you can copy and send to somebody; worlds with **traits**
of their own; and, for everybody with an account and a name, a **leaderboard**.

Whatever is not open yet is not on the screen. A message says so when it is.

## Making it

- How it is put together: [docs/DESIGN.md](docs/DESIGN.md)
- Building for Windows: [docs/PC.md](docs/PC.md), for iPhone: [docs/IOS.md](docs/IOS.md),
  for Android: [docs/ANDROID.md](docs/ANDROID.md)
- Accounts and saves online: [docs/ACCOUNTS.md](docs/ACCOUNTS.md)

```
godot --headless --path . res://scenes/test/validate.tscn      checks the rules
godot --headless --path . res://scenes/test/playthrough.tscn   plays a world in seconds
```
