Every sound in the game. CREDITS.md says where each one came from.

  sfx/<id>.ogg
  sfx/<id>_2.ogg ...  more takes of the same sound, picked between at random
  music/music_<mood>.ogg

How each is played is in scripts/audio/sound_bank.gd; the moods are the ones in
data/zones.json. Replace a file with another of the same name and that is what
plays. Most of sfx is made by tools/audio/make_sounds.py, which writes over
them. Set Loop on in the Import dock for music, wind, birds, rain and storm_loop.
