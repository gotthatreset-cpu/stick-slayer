# Accounts, and saves that travel

One account, the same five saves on every device. `autoload/account.gd` does it,
over plain HTTPS to Google Firebase: Authentication for the e-mail address and
password, Firestore for the saves. Nothing to install, and no server of our own.

Until `data/online.json` names a project, there is no "Log in" anywhere. With one,
it is on the title, in Settings and in the pause menu; all lead to the page on the
title, as another device's save must not take the place of one that is being played.

## Setting it up, once

In the [Firebase console](https://console.firebase.google.com/), with the Google
account the game's players should belong to. The free plan (Spark) is enough, and
asks for no card.

1. **Create a project.** Analytics is not needed: switch it off.
2. **Security > Authentication**, Get started, **Sign-in method**: enable
   **Email/Password**, and leave "Email link" off. Save.
3. **Firestore**, Create database: Standard edition, a location near the players
   (it cannot be changed later), **production mode**.
4. In Firestore, the **Rules** tab: replace all of it with
   [online/firestore.rules](../online/firestore.rules) and **Publish**. Without
   this nobody can save anything; with test mode instead, anybody could read
   everything.
5. The cogwheel, **Project settings**, Your apps, the web one (`</>`): register
   it, without Hosting. It shows a `projectId` and an `apiKey`. Those two go into
   `data/online.json`. They are not secrets: every copy of the game has them, and
   the rules are what guards the saves.

What the free plan holds: 20,000 saves sent and 50,000 looks a day, 1 GB in all. A
player sends one every five minutes of play and one on leaving.

## Which save is right

`Account.decide()`, with every case in `tools/validate.gd`. In short: every save
online has a stamp, and a device may only write over the stamp it last saw. Went on
in one place: that one. In both: the player is asked, and may keep both. A save
that is replaced stays beside it as `slot_N_before.json`. A device with an older
game never touches a save from a newer one, so `Account.BUILD` goes up with every
version.

## The leaderboard

`autoload/board.gd`: one small document for each player who has chosen a name,
`board/<who>`, with the furthest stage of all their saves. Ascending takes nothing
from it. Everybody who is logged in may read the list, and write only their own.

There is no server that plays along, so a place on it is what a game says of itself.
The rules turn away what cannot be (a stage that does not exist, a score that does
not add up), and somebody who takes the game apart can still cheat. A card that
does not belong there, or a name nobody should have to read: Firestore, `board`,
delete the document. The player may put themselves on it again.

After a change to `online/firestore.rules`, publish it as in step 4 above. Until the
part about `board` is published, the page says that the leaderboard is not open yet,
and everything else goes on working.

## Trying it

Google's emulators, on this machine only: `firebase emulators:start --project
demo-stick --only auth,firestore` in `online/` (it wants a recent Java). Then:

```
python tools/online_rules.py                                         who may read what
godot --headless --path . res://scenes/test/try_account.tscn         one player, four devices
godot --path . res://scenes/test/try_account_screens.tscn -- FOLDER  the pages, with pictures
```

`try_account.tscn -- real` goes to the project in `data/online.json` instead: one
made-up player, deleted again at the end.
