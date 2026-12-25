"""Writes data/tree.json: the skill tree, as large as a night sky.

    python tools/design/make_tree.py

In the middle, six arms of a hexagon, ring by ring: every node touches one or
two of the ring inside it, and every second ring can also be walked sideways.
What is where is the table ARMS.

Round that lie three belts of CONSTELLATIONS, nine to an arm, each a shape of
small nodes round a big one with a name of its own; and beyond the last belt one
LEGEND to an arm. Paths lead from each belt to the next. Nothing but those two
tables needs touching to change them. Never change an id: saves hold them.

When all that is made the arms move apart, and into five of the six gaps go the
branches of make_paths.py, which has to have run first.

The last node, in the very middle, can be bought again and again once all the
others are his. The script looks at what it made: nothing may lie closer than
APART to anything else, nor on a path that is not its own.
"""
import json, math

import make_paths

RINGS = 6
WIDE = 2.1  # from one ring of the middle to the next
BELTS = [(19.5, 2), (29.0, 3), (38.5, 4)]  # how far out, and how many to an arm
FAR = 47.0  # the legends
APART = 1.3
# kind of small node: (name, stat, value, op, words)
S = {
 "dmg": ("Sharper", "damage", .12, "add", "+12% damage"),
 "dmg2": ("Much Sharper", "damage", .25, "add", "+25% damage"),
 "boss": ("Giant Killer", "boss_damage", .15, "add", "+15% damage to bosses"),
 "btime": ("Steady Nerves", "boss_time", 2, "add", "2 more seconds for every boss"),
 "click": ("Heavy Fingers", "click", .04, "add", "Taps hit for 4% more of a swing"),
 "click2": ("Heavier Fingers", "click", .08, "add", "Taps hit for 8% more of a swing"),
 "cc": ("Keen Eye", "crit_chance", .02, "add", "+2% critical chance"),
 "cd": ("Cruel Edge", "crit_damage", .2, "add", "+20% critical damage"),
 "gold": ("Dead Men's Gold", "gold", .12, "add", "+12% gold"),
 "gold2": ("Kings' Gold", "gold", .25, "add", "+25% gold"),
 "chest": ("Grave Nose", "treasure_chance", .005, "add", "+0.5% chance of a chest"),
 "chestg": ("Deeper Graves", "treasure_gold", .3, "add", "+30% gold from chests"),
 "elite": ("Trophy Heads", "elite_gold", .4, "add", "+40% gold from dread monsters"),
 "en": ("Stamina", "energy_max", 8, "add", "+8 energy"),
 "enhit": ("Boiling Blood", "energy_hit", .25, "add", "+0.25 energy for every swing"),
 "enreg": ("No Rest", "energy_regen", .25, "add", "+0.25 energy a second"),
 "kill": ("Bloodrush", "kill_energy", 1, "add", "+1 energy for every monster"),
 "mana": ("Cold Mind", "mana_max", 8, "add", "+8 mana"),
 "mreg": ("Black Thoughts", "mana_regen", .08, "add", "+0.08 mana a second"),
 "cool": ("Obsession", "cooldown", .97, "mult", "Skills are ready 3% sooner"),
 "xp": ("Forbidden Lore", "xp", .06, "add", "+6% experience"),
 "haste": ("Quick Hands", "haste", .04, "add", "+4% attack speed"),
 "run": ("Hunted", "run_speed", .08, "add", "+8% running speed"),
 "cheap": ("Extortion", "gear_cost", .97, "mult", "Gear costs 3% less"),
}
# The big ones: name, effects, words. A skill effect unlocks that skill.
def sk(i): return [{"op": "skill", "stat": i}]
def ad(**k): return [{"op": "add", "stat": a, "value": v} for a, v in k.items()]
B = {
 "titan": ("Titan Strike", sk("titan"), "New skill: the next blow is twelve times as strong"),
 "warcry": ("War Cry", sk("warcry"), "New skill: twice the damage for a while"),
 "heavy": ("Heavy Hands", sk("heavy"), "New skill: six hits, three times as hard"),
 "storm": ("Blade Storm", sk("storm"), "New skill: taps by itself until his energy is gone"),
 "fortune": ("Fortune", sk("fortune"), "New skill: three times the gold for a while"),
 "autopilot": ("Automator", sk("autopilot") + ad(auto_points=6), "He follows a list of orders by himself, from a tree of its own"),
 "breath": ("Second Breath", sk("breath"), "New skill: turns mana into energy"),
 "rewind": ("Rewind", sk("rewind"), "New skill: the last skill is ready again"),
 "quickstep": ("Quickstep", sk("quickstep"), "New skill: runs and swings twice as fast"),
 "flurry3": ("Long Flurry", ad(flurry_hits=3), "Flurry has 3 more blows"),
 "flurry5": ("Endless Flurry", ad(flurry_hits=5), "Flurry has 5 more blows"),
 "heavy4": ("More Where That Came From", ad(heavy_hits=4), "Heavy Hands lasts 4 more hits"),
 "heavyp": ("Iron Knuckles", ad(heavy_power=1), "Heavy Hands hits 4 times as hard"),
 "stormr": ("Wild Storm", ad(storm_rate=2), "Blade Storm strikes 2 more times a second"),
 "stormc": ("Eye of the Storm", ad(storm_cost=-2), "Blade Storm uses less energy"),
 "titanp": ("Colossus", ad(titan_power=10), "Titan Strike is 22 times as strong"),
 "cryp": ("Battle Choir", ad(cry_power=.5), "War Cry makes him two and a half times as strong"),
 "cryt": ("Long Echo", ad(cry_time=10), "War Cry lasts 10 seconds longer"),
 "fort": ("Devil's Luck", ad(fortune_time=10), "Fortune lasts 10 seconds longer"),
 "forp": ("Midas Hands", ad(fortune_power=2), "Fortune gives 5 times the gold"),
 "breathe": ("Deep Breath", ad(breath_energy=40), "Second Breath gives 40 more energy"),
 "quickt": ("Second Wind", ad(quick_time=8), "Quickstep lasts 8 seconds longer"),
 "critm": ("Whispers", ad(crit_mana=.4), "Critical hits give 0.4 mana"),
 "gcrit": ("Assassin", ad(crit_chance=.08, crit_damage=1.0), "+8% critical chance, +100% critical damage"),
 "gdmg": ("Warlord", ad(damage=1.0), "+100% damage"),
 "gclick": ("Thousand Fists", ad(click=.25), "Taps hit for 25% more of a swing"),
 "ggold": ("King's Ransom", ad(gold=1.0), "+100% gold"),
 "gen": ("Never Tired", ad(energy_max=50, energy_regen=1.0), "+50 energy, +1 energy a second"),
 "gmind": ("Madness", ad(mana_max=50, mana_regen=.4), "+50 mana, +0.4 mana a second"),
 "ghaste": ("Blur", ad(haste=.25, run_speed=.5), "+25% attack speed, +50% running speed"),
}
# For each arm, ring 1..6, as many entries as the ring has nodes in one arm.
ARMS = [
 ("blade", "Blade", "#d0602c", [["dmg"], ["dmg", "titan"], ["boss", "warcry", "dmg"], ["dmg", "titanp", "btime", "dmg"],
   ["dmg2", "boss", "cryt", "dmg", "btime"], ["cryp", "dmg2", "boss", "gdmg", "dmg2", "boss"]]),
 ("luck", "Luck", "#c9952e", [["gold"], ["cc", "gold"], ["fortune", "cd", "chest"], ["cc", "gold", "chestg", "cd"],
   ["gold2", "cc", "fort", "elite", "chest"], ["cd", "gcrit", "chestg", "ggold", "gold2", "forp"]]),
 ("swift", "Swift", "#3a9088", [["haste"], ["run", "quickstep"], ["haste", "cheap", "run"], ["haste", "quickt", "cheap", "xp"],
   ["run", "haste", "cheap", "haste", "xp"], ["haste", "cheap", "ghaste", "haste", "run", "cheap"]]),
 ("vigor", "Vigor", "#64903e", [["enhit"], ["en", "enreg"], ["autopilot", "enhit", "kill"], ["en", "enreg", "enhit", "en"],
   ["kill", "en", "flurry5", "enreg", "en"], ["enhit", "en", "gen", "kill", "enreg", "en"]]),
 ("mind", "Mind", "#8478c4", [["mana"], ["breath", "mreg"], ["mana", "cool", "xp"], ["rewind", "mreg", "breathe", "cool"],
   ["mana", "xp", "cool", "mreg", "mana"], ["cool", "critm", "xp", "gmind", "mreg", "cool"]]),
 ("fist", "Fist", "#bc3430", [["click"], ["heavy", "click"], ["click", "storm", "flurry3"], ["click", "heavy4", "click", "cc"],
   ["stormr", "click2", "click", "heavyp", "click"], ["click2", "stormc", "click", "gclick", "click2", "cc"]]),
]


# ------------------------------------------------------------ the outer sky
# Small ones out here multiply: they are worth as much to somebody strong as to
# somebody weak. (name, stat, value, op, words, picture)
O = {
 "dmg": [("Edge", "damage", 1.08, "mult", "8% more damage, on top of all the rest", "dmg"),
         ("Keen Edge", "damage", 1.10, "mult", "10% more damage, on top of all the rest", "dmg2"),
         ("Wicked Edge", "damage", 1.12, "mult", "12% more damage, on top of all the rest", "dmg2")],
 "boss": [("Big Game Hunter", "boss_damage", 1.08, "mult", "8% more damage to bosses", "boss"),
          ("Giant Feller", "boss_damage", 1.10, "mult", "10% more damage to bosses", "boss"),
          ("Colossus Feller", "boss_damage", 1.12, "mult", "12% more damage to bosses", "boss")],
 "click": [("Strong Thumb", "click", 1.06, "mult", "Taps hit 6% harder", "click"),
           ("Iron Thumb", "click", 1.08, "mult", "Taps hit 8% harder", "click2"),
           ("Steel Thumb", "click", 1.10, "mult", "Taps hit 10% harder", "click2")],
 "gold": [("Toll of the Dead", "gold", 1.08, "mult", "8% more gold, on top of all the rest", "gold"),
          ("Robbed Crypt", "gold", 1.10, "mult", "10% more gold, on top of all the rest", "gold2"),
          ("Vault", "gold", 1.12, "mult", "12% more gold, on top of all the rest", "gold2")],
 "cd": [("Cruel Edge", "crit_damage", .2, "add", "+20% critical damage", "cd"),
        ("Crueller Edge", "crit_damage", .3, "add", "+30% critical damage", "cd"),
        ("Cruellest Edge", "crit_damage", .4, "add", "+40% critical damage", "cd")],
 "cc": [("Sharp Eye", "crit_chance", .01, "add", "+1% critical chance", "cc")] * 3,
 "btime": [("Cool Head", "boss_time", 1, "add", "1 more second for every boss", "btime")] * 3,
 "haste": [("Nimble", "haste", .04, "add", "+4% attack speed", "haste"),
           ("Nimbler", "haste", .05, "add", "+5% attack speed", "haste"),
           ("Nimblest", "haste", .06, "add", "+6% attack speed", "haste")],
 "run": [("Night Runner", "run_speed", .08, "add", "+8% running speed", "run")] * 3,
 "rush": [("Burning Soles", "rush_speed", .10, "add", "A rush is a little faster", "rush")] * 3,
 "cheap": [("Threats", "gear_cost", .98, "mult", "Gear costs 2% less", "cheap")] * 3,
 "chest": [("Corpse Picker", "treasure_chance", .003, "add", "+0.3% chance of a chest", "chest")] * 3,
 "chestg": [("Deep Chests", "treasure_gold", .4, "add", "+40% gold from chests", "chestg")] * 3,
 "elite": [("Skull Trophy", "elite_gold", .5, "add", "+50% gold from dread monsters", "elite")] * 3,
 "en": [("Last Breath", "energy_max", 10, "add", "+10 energy", "en")] * 3,
 "enhit": [("Rhythm", "energy_hit", .2, "add", "+0.2 energy for every swing", "enhit")] * 3,
 "enreg": [("Cold Air", "energy_regen", .25, "add", "+0.25 energy a second", "enreg")] * 3,
 "kill": [("Devour", "kill_energy", .5, "add", "+0.5 energy for every monster", "kill")] * 3,
 "mana": [("Dead Calm", "mana_max", 10, "add", "+10 mana", "mana")] * 3,
 "mreg": [("Black Trance", "mana_regen", .08, "add", "+0.08 mana a second", "mreg")] * 3,
 "cool": [("Ritual", "cooldown", .985, "mult", "Skills are ready 1.5% sooner", "cool")] * 3,
 "xp": [("Torn Page", "xp", .10, "add", "+10% experience", "xp"),
        ("Black Chapter", "xp", .12, "add", "+12% experience", "xp"),
        ("Forbidden Tome", "xp", .15, "add", "+15% experience", "xp")],
 "storm": [("Gust", "storm_power", .10, "add", "Blade Storm hits 10% harder", "stormr")] * 3,
 "flur": [("Quick Wrists", "flurry_power", .12, "add", "Flurry hits 12% harder", "flurry3")] * 3,
}
def mu(**k): return [{"op": "mult", "stat": a, "value": v} for a, v in k.items()]
# For each arm nine: (shape, name, effects, words, picture, what the small ones are, in turn).
CONSTELLATIONS = {
 "blade": [
  ("wheel", "Whetstone", mu(damage=1.35), "35% more damage", "dmg2", "dmg boss dmg"),
  ("crown", "First Blood", ad(first_blow=1), "The first blow on a monster is twice as strong", "gdmg", "dmg dmg btime"),
  ("diamond", "Headhunter", ad(boss_damage=.6), "+60% damage to bosses", "boss", "boss dmg boss"),
  ("comet", "No Mercy", ad(finish=.05), "Whatever has less than 5% health left falls at once", "cd", "dmg cd boss"),
  ("kite", "Avalanche", ad(titan_power=16), "Titan Strike is a good deal stronger", "titanp", "dmg boss btime"),
  ("wheel", "War Drums", ad(cry_power=.5, cry_time=5), "War Cry is stronger, and lasts 5 seconds longer", "cryp", "dmg dmg boss"),
  ("comet", "Twin Blades", ad(double_hit=.10), "One blow in ten counts twice", "gcrit", "dmg haste dmg"),
  ("crown", "Slow Death", ad(boss_time=6), "6 more seconds for every boss", "btime", "btime boss dmg"),
  ("diamond", "Glass Sword", mu(damage=2.2) + ad(boss_time=-5), "More than twice the damage, but 5 seconds less for bosses", "heavyp", "dmg boss dmg"),
 ],
 "luck": [
  ("crown", "Loaded Dice", ad(crit_chance=.06), "+6% critical chance", "cc", "cc gold cd"),
  ("wheel", "Grave Map", ad(treasure_chance=.02), "+2% chance of a chest", "chest", "chest gold chestg"),
  ("comet", "Bounty", mu(boss_gold=2), "Bosses leave twice the gold", "ggold", "gold gold elite"),
  ("diamond", "Worse Things", ad(elite_chance=.06), "Twice as many dread monsters", "elite", "elite gold cd"),
  ("wheel", "Golden Touch", mu(gold=1.6), "60% more gold", "gold2", "gold chestg gold"),
  ("kite", "Dissection", ad(crit_damage=1.5), "+150% critical damage", "gcrit", "cd cc cd"),
  ("diamond", "Dark Omens", ad(more_dust=1), "Every new boss leaves one more Stardust", "stardust", "gold cd xp"),
  ("comet", "Grave Goods", ad(fortune_power=2, fortune_time=5), "Fortune is richer, and lasts 5 seconds longer", "forp", "gold gold chest"),
  ("crown", "Gambler", ad(crit_damage=5, crit_chance=-.10), "+500% critical damage, but -10% critical chance", "fort", "cd cc gold"),
 ],
 "swift": [
  ("comet", "Tailwind", ad(rush_speed=.5), "A rush is half as fast again", "rush", "rush haste run"),
  ("wheel", "Hot Heels", ad(rush_gain=.6), "A rush gets going sooner", "rush", "haste rush xp"),
  ("crown", "Shortcut", ad(kills_less=1), "One monster fewer in every stage", "quickstep", "haste cheap run"),
  ("kite", "Blood Debt", mu(gear_cost=.85), "Gear costs 15% less", "cheap", "cheap gold cheap"),
  ("diamond", "Metronome", ad(haste=.3), "+30% attack speed", "haste", "haste haste cheap"),
  ("comet", "Marathon", ad(quick_time=10), "Quickstep lasts 10 seconds longer", "quickt", "run haste rush"),
  ("crown", "Wildfire", ad(rush_speed=1.0), "A rush is much, much faster", "rush", "rush haste dmg"),
  ("wheel", "Thinned Herd", ad(kills_less=1), "One monster fewer in every stage", "kill", "haste cheap xp"),
  ("diamond", "Featherweight", ad(haste=.9) + mu(damage=.8), "+90% attack speed, but 20% less damage", "run", "haste cheap haste"),
 ],
 "vigor": [
  ("wheel", "Blood Feast", ad(energy_max=40), "+40 energy", "gen", "en enreg enhit"),
  ("diamond", "Cold Hands", ad(tap_cost=-.25), "Taps take a quarter less energy", "click", "enhit dmg en"),
  ("crown", "Carrion Feast", ad(kill_energy=3), "+3 energy for every monster", "kill", "kill en dmg"),
  ("comet", "Hurricane", ad(storm_power=.5), "Blade Storm hits 50% harder", "storm", "storm en storm"),
  ("wheel", "Sleepwalker", ad(offline=.15), "He earns more while you are away", "autopilot", "gold xp en"),
  ("kite", "Iron Lungs", ad(energy_regen=2), "+2 energy a second", "enreg", "enreg en dmg"),
  ("crown", "Bottomless", ad(energy_max=100), "+100 energy", "gen", "en storm enhit"),
  ("diamond", "Storm Chaser", ad(storm_rate=3, storm_cost=-1), "Blade Storm strikes 3 more times a second and uses less", "stormr", "storm dmg enreg"),
  ("comet", "Overdrive", ad(storm_power=1.5, storm_cost=4), "Blade Storm hits far harder, but burns more energy", "stormc", "storm storm kill"),
 ],
 "mind": [
  ("diamond", "Frugal Sins", mu(skill_cost=.9), "Skills cost 10% less", "mana", "mana mreg xp"),
  ("crown", "Nightmare", ad(mana_regen=.6), "+0.6 mana a second", "mreg", "mreg mana cool"),
  ("wheel", "Soul Sips", ad(kill_mana=.5), "+0.5 mana for every monster", "critm", "mana xp mreg"),
  ("comet", "Fever Dream", ad(skill_free=.08), "One skill in twelve costs nothing", "critm", "cool xp mana"),
  ("crown", "Possessed", ad(xp=.6), "+60% experience", "xp", "xp xp dmg"),
  ("diamond", "Dark Pact", mu(cooldown=.88), "Skills are ready 12% sooner", "cool", "cool mreg xp"),
  ("kite", "Black Library", ad(mana_max=80), "+80 mana", "gmind", "mana xp dmg"),
  ("wheel", "Death Rattle", ad(breath_energy=60), "Second Breath gives 60 more energy", "breathe", "mreg cool dmg"),
  ("comet", "Tunnel Vision", mu(cooldown=.75, skill_cost=1.25), "Skills are ready 25% sooner, but cost 25% more", "rewind", "cool mreg mana"),
 ],
 "fist": [
  ("kite", "Calluses", ad(click=.2), "Taps hit for 20% more of a swing", "gclick", "click dmg click"),
  ("comet", "Drumroll", ad(flurry_power=.5), "Flurry hits 50% harder", "flurry", "flur click flur"),
  ("wheel", "Hammer Hands", ad(heavy_power=1.5), "Heavy Hands hits harder still", "heavyp", "click dmg cd"),
  ("crown", "Rapid Fire", ad(flurry_hits=6), "Flurry has 6 more blows", "flurry5", "flur dmg click"),
  ("diamond", "Knuckle Dusters", mu(click=1.5), "Taps hit 50% harder", "gclick", "click click boss"),
  ("comet", "Haymaker", ad(heavy_hits=6), "Heavy Hands lasts 6 more hits", "heavy4", "click cd dmg"),
  ("wheel", "Echo", ad(double_hit=.08), "One blow in twelve counts twice", "click2", "click dmg cc"),
  ("kite", "Crescendo", ad(flurry_power=1), "Flurry hits twice as hard", "flurry5", "flur click cd"),
  ("crown", "Berserk", mu(click=2) + ad(tap_cost=.5), "Taps hit twice as hard, but take half as much energy again", "heavy", "click click dmg"),
 ],
}
LEGENDS = {
 "blade": ("Giant's Bane", mu(boss_damage=2.5), "Two and a half times the damage to bosses", "titanp", "dmg boss dmg"),
 "luck": ("Wyrm's Hoard", mu(gold=3), "Three times the gold", "ggold", "gold gold cd"),
 "swift": ("Thunder Feet", ad(kills_less=1, run_speed=1), "One monster fewer in every stage, and twice the running speed", "ghaste", "haste rush haste"),
 "vigor": ("Perpetual Motion", ad(energy_hit=2, energy_regen=3), "+2 energy for every swing, +3 energy a second", "gen", "en enreg storm"),
 "mind": ("Broken Mind", ad(skill_free=.12, mana_regen=1), "One more skill in eight costs nothing, +1 mana a second", "gmind", "mreg cool xp"),
 "fist": ("Meteor Fist", ad(first_blow=3), "The first blow on a monster is three times stronger again", "gclick", "click dmg click"),
}
# The shapes, x away from the middle of the sky and y to the side. The first is
# where one comes in, "big" the one with a name; links are pairs of places.
SHAPES = {
 "wheel": dict(at=[(-2.2, 0), (-1.1, 1.9), (1.1, 1.9), (2.2, 0), (1.1, -1.9), (-1.1, -1.9), (0, 0)], big=6,
               links=[(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 0), (3, 6)]),
 "crown": dict(at=[(-2.4, 0), (-1.5, 1.6), (-1.5, -1.6), (0.2, 2.6), (0.2, -2.6), (0.1, 0.9), (0.1, -0.9), (1.9, 0)], big=7,
               links=[(0, 1), (0, 2), (1, 3), (2, 4), (1, 5), (2, 6), (5, 7), (6, 7)]),
 "diamond": dict(at=[(-2.7, 0), (-1.3, 1.3), (-1.3, -1.3), (0, 2.6), (0, -2.6), (1.3, 1.3), (1.3, -1.3), (2.7, 0), (0, 0)], big=8,
                 links=[(0, 1), (0, 2), (1, 3), (2, 4), (3, 5), (4, 6), (5, 7), (6, 7), (7, 8)]),
 "comet": dict(at=[(-2.6, -1.0), (-1.4, 0.2), (-0.1, -0.7), (1.0, 0.5), (2.4, 0), (-2.3, 1.5), (-0.6, 1.7), (-0.9, -2.2), (0.9, -2.2)], big=4,
               links=[(0, 1), (1, 2), (2, 3), (3, 4), (1, 5), (3, 6), (2, 7), (7, 8)]),
 "kite": dict(at=[(-2.6, 0), (-1.2, 1.4), (-1.2, -1.4), (0.3, 0), (0.4, 2.4), (0.4, -2.4), (2.2, 1.1), (2.2, -1.1)], big=3,
              links=[(0, 1), (0, 2), (1, 4), (2, 5), (4, 6), (5, 7), (6, 7), (6, 3), (7, 3)]),
}


def spot(ring, i):
    """Node i of `ring`, counting round from the right, on a hexagon."""
    side, along = divmod(i, ring)
    corner = lambda k: (math.cos(math.radians(60 * k - 90)), math.sin(math.radians(60 * k - 90)))
    (ax, ay), (bx, by) = corner(side), corner(side + 1)
    t, r = along / ring, ring * WIDE
    return round(r * (ax + (bx - ax) * t), 3), round(r * (ay + (by - ay) * t), 3)


nodes, by_place = [], {}
for ring in range(1, RINGS + 1):
    for arm, (aid, aname, colour, rings) in enumerate(ARMS):
        assert len(rings[ring - 1]) == ring, (aid, ring)
        for k, what in enumerate(rings[ring - 1]):
            i = arm * ring + k
            x, y = spot(ring, i)
            n = {"id": f"{aid}_{ring}{'abcdef'[k]}", "arm": aid, "ring": ring, "x": x, "y": y, "colour": colour, "links": []}
            if what in S:
                name, stat, value, op, words = S[what]
                n.update(name=name, icon=what, big=False, blurb=words, effects=[{"op": op, "stat": stat, "value": value}])
            else:
                name, effects, words = B[what]
                n.update(name=name, icon=what, big=True, blurb=words, effects=effects)
            if ring == 1:
                n["start"] = True
            nodes.append(n)
            by_place[ring, i] = n


def link(a, b):
    if b["id"] not in a["links"]:
        a["links"].append(b["id"]); b["links"].append(a["id"])


for (ring, i), n in by_place.items():
    if ring > 1:
        # The nearest of the ring inside, and the second if it is as near.
        near = sorted(((math.dist((n["x"], n["y"]), (m["x"], m["y"])), m["id"], m)
                       for (r, _), m in by_place.items() if r == ring - 1), key=lambda t: t[:2])
        link(n, near[0][2])
        if near[1][0] < near[0][0] + .02:
            link(n, near[1][2])
    if ring % 2 == 0:
        link(n, by_place[ring, (i + 1) % (6 * ring)])

def place(angle, far, x, y):
    a = math.radians(angle)
    out, side = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
    return round(out[0] * (far + x) + side[0] * y, 3), round(out[1] * (far + x) + side[1] * y, 3)


def small(aid, colour, what, belt, at, id_, ring):
    name, stat, value, op, words, icon = O[what][belt]
    n = {"id": id_, "arm": aid, "ring": ring, "x": at[0], "y": at[1], "colour": colour, "links": [],
         "name": name, "icon": icon, "big": False, "blurb": words, "effects": [{"op": op, "stat": stat, "value": value}]}
    nodes.append(n)
    return n


def big(aid, colour, at, id_, ring, name, effects, words, icon, legend=False):
    n = {"id": id_, "arm": aid, "ring": ring, "x": at[0], "y": at[1], "colour": colour, "links": [],
         "name": name, "icon": icon, "big": True, "blurb": words, "effects": effects}
    if legend:
        n["legend"] = True
    nodes.append(n)
    return n


def far_from(p, a, b):
    """How far the point p is from the line between a and b."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy)))
    return math.dist(p, (a[0] + dx * t, a[1] + dy * t))


def cross(a, b, c, d):
    side = lambda p, q, r: (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
    return side(a, b, c) * side(a, b, d) < 0 and side(c, d, a) * side(c, d, b) < 0


xy = lambda n: (n["x"], n["y"])


def path(pairs, aid, colour, whats, belt, id_, ring):
    """Small nodes along a line from one of these to the other: the first pair
    of `pairs` between which there is room for it, a little bent if need be."""
    many, names = len(whats), {n["id"]: n for n in nodes}
    lines = [(xy(n), xy(names[o]), n["id"], o) for n in nodes for o in n["links"] if n["id"] < o]
    for a, b in sorted(pairs, key=lambda t: math.dist(xy(t[0]), xy(t[1])))[:70]:
        (ax, ay), (bx, by) = xy(a), xy(b)
        long = math.dist((ax, ay), (bx, by))
        if long < (many + 1) * APART:
            continue
        for bend in (.3, -.3, .7, -.7, 1.2, -1.2, 1.8, -1.8):
            dots = []
            for k in range(many):
                t = (k + 1) / (many + 1)
                off = bend * (math.sin(math.pi * t) if abs(bend) > .3 or many == 1 else (1 if k % 2 else -1))
                dots.append((round(ax + (bx - ax) * t - (by - ay) / long * off, 3),
                             round(ay + (by - ay) * t + (bx - ax) / long * off, 3)))
            whole = [(ax, ay)] + dots + [(bx, by)]
            legs = list(zip(whole, whole[1:]))
            if any(math.dist(d, xy(n)) < APART + .05 for d in dots for n in nodes) \
                    or any(far_from(d, p, q) < .8 for d in dots for p, q, _, _ in lines) \
                    or any(far_from(xy(n), p, q) < .8 for n in nodes if n is not a and n is not b for p, q in legs) \
                    or any(cross(p, q, c, d) for p, q in legs for c, d, _, _ in lines):
                continue
            last = a
            for k, what in enumerate(whats):
                n = small(aid, colour, what, belt, dots[k], f"{id_}{'abcdef'[k]}", ring)
                link(last, n)
                last = n
            link(last, b)
            return True
    print("no room for", id_)
    return False


groups, inside, belts = [], [n for (r, _), n in by_place.items() if r == RINGS], []
for belt, (far, many) in enumerate(BELTS):
    mine, doors = [], []
    for arm, (aid, aname, colour, _) in enumerate(ARMS):
        first = sum(m for _, m in BELTS[:belt])
        for k in range(many):
            shape, name, effects, words, icon, smalls = CONSTELLATIONS[aid][first + k]
            shape, smalls = SHAPES[shape], smalls.split()
            angle = 60 * arm - 60 + (k - (many - 1) / 2) * 60 / many
            made, turn, ring = [], 0, 7 + belt * 2
            for j, (x, y) in enumerate(shape["at"]):
                at, id_ = place(angle, far, x * 1.06, y * 1.06), f"{aid}_{belt + 1}{'pqrs'[k]}{j}"
                if j == shape["big"]:
                    made.append(big(aid, colour, at, id_, ring + 1, name, effects, words, icon))
                else:
                    made.append(small(aid, colour, smalls[turn % len(smalls)], belt, at, id_, ring + 1))
                    turn += 1
            for x, y in shape["links"]:
                link(made[x], made[y])
            xs, ys = place(angle, far, 0, 0)
            groups.append({"name": name, "x": xs, "y": ys, "colour": colour, "arm": aid})
            mine += made
            doors.append((made, aid, colour, smalls, f"{aid}_{belt + 1}{'pqrs'[k]}"))
    for made, aid, colour, smalls, id_ in doors:
        path([(m, made[0]) for m in inside if not m["big"]], aid, colour, [smalls[0], smalls[-1]], belt, id_ + "_",
             7 + belt * 2)
    # Round the belt, from each to the next.
    for k, (made, aid, colour, smalls, id_) in enumerate(doors):
        other = doors[(k + 1) % len(doors)][0]
        path([(a, b) for a in made for b in other if not a["big"] and not b["big"]],
             aid, colour, [smalls[1]], belt, id_ + "_x", 8 + belt * 2)
    inside = mine
for arm, (aid, aname, colour, _) in enumerate(ARMS):
    name, effects, words, icon, smalls = LEGENDS[aid]
    angle = 60 * arm - 60
    top = big(aid, colour, place(angle, FAR, 0, 0), f"{aid}_legend", 14, name, effects, words, icon, True)
    own = [m for m in inside if m["arm"] == aid and not m["big"]]
    for k, side in enumerate((-1, 1)):
        off = lambda m: (math.degrees(math.atan2(m["y"], m["x"])) - angle + 180) % 360 - 180
        path([(m, top) for m in own if off(m) * side > 0], aid, colour, smalls.split(), 2, f"{aid}_l{'ab'[k]}_", 13)
    groups.append({"name": name, "x": top["x"], "y": top["y"], "colour": colour, "legend": True, "arm": aid})

# --------------------------------------------------------- the Automator's points
# Three small nodes to an arm, each a dead end off whatever is nearest to it:
# one before the first belt, one before the second and one before the third.
COG = 2
for arm, (aid, aname, colour, _) in enumerate(ARMS):
    for belt, out in enumerate((15.2, 24.2, 33.8)):
        names = {n["id"]: n for n in nodes}
        lines = [(xy(n), xy(names[o])) for n in nodes for o in n["links"] if n["id"] < o]
        spots = sorted(((abs(a) / 30 + abs(r) / 2.4, 60 * arm - 60 + a, out + r)
                        for a in range(-27, 28, 1) for r in (0, .4, -.4, .8, -.8, 1.2, -1.2, 1.6, -1.6, 2, -2)))
        done = False
        for _, angle, far in spots:
            at = place(angle, far, 0, 0)
            near = sorted((math.dist(at, xy(n)), n["id"]) for n in nodes)
            if near[0][0] < 1.6 or any(far_from(at, p, q) < 1.1 for p, q in lines):
                continue
            for d, id_ in near[:8]:
                to = names[id_]
                if d > 2.6 or to["arm"] != aid or to["big"] \
                        or any(far_from(xy(n), at, xy(to)) < .9 for n in nodes if n is not to) \
                        or any(cross(at, xy(to), p, q) for p, q in lines if xy(to) not in (p, q)):
                    continue
                n = {"id": f"{aid}_au{belt + 1}", "arm": aid, "ring": 7 + belt * 2, "x": at[0], "y": at[1],
                     "colour": colour, "links": [], "name": "Brass Cog", "icon": "autopilot", "big": False,
                     "blurb": f"{COG} Automator points", "effects": ad(auto_points=COG)}
                nodes.append(n)
                link(to, n)
                done = True
                break
            if done:
                break
        assert done, ("no room for a cog", aid, belt)

# ------------------------------------------------------- room for the five paths
# Every arm moves outwards and a little round, which leaves a lane as wide all the
# way out as a branch needs. Near the middle an arm begins on its very edge; further
# out it keeps clear of that one and touches the other: hence two ways of moving.
LANE = 2.5  # from the middle of a lane to whatever is nearest
NEAR, OUTER = (LANE, LANE - 1.82), (1.7, LANE + .2)  # how far from either edge, along r < 12.7 and r > 17


def apart(aid, x, y):
    arm = [a[0] for a in ARMS].index(aid)
    t = max(0, min(1, (math.hypot(x, y) - 12.7) / 4.3))
    here, there = (a + (b - a) * t for a, b in zip(NEAR, OUTER))
    # `here` off the edge it starts at, `there` off the one where the next begins.
    e = math.radians(60 * arm - 90)
    along = (there + here * math.cos(math.radians(60))) / math.sin(math.radians(60))
    return (round(x + along * math.cos(e) - here * math.sin(e), 3), round(y + along * math.sin(e) + here * math.cos(e), 3))


for n in nodes + groups:
    n["x"], n["y"] = apart(n["arm"], n["x"], n["y"])
branches = make_paths.build()
steps = [n for b in branches for n in b["nodes"]]
by_id = {n["id"]: n for n in nodes + steps}
twigs = [(by_id[n["id"]], by_id[o]) for n in steps for o in n["links"] if n["id"] < o]
cut = 0
for n in nodes:
    for o in list(n["links"]):
        m = by_id[o]
        if m["arm"] == n["arm"] or n["id"] > o:
            continue
        # From one arm to the next: only where no branch is in the way.
        if any(far_from(xy(c), xy(n), xy(m)) < APART for c in steps) or any(cross(xy(n), xy(m), xy(a), xy(b)) for a, b in twigs) \
                or any(far_from(xy(c), xy(n), xy(m)) < .8 for c in nodes if c is not n and c is not m):
            n["links"].remove(o)
            m["links"].remove(n["id"])
            cut += 1
print(cut, "links between arms gave way")
for b in branches:
    a = math.radians(b["turn"])
    for r in [x / 2 for x in range(6, int(b["tip"] * 2) + 14)]:
        near = min(math.dist((r * math.cos(a), r * math.sin(a)), xy(n)) for n in nodes)
        assert near > 1.9, ("a lane is too narrow", b["id"], r, round(near, 2))
for aid, *_ in ARMS:
    his = {n["id"] for n in nodes if n["arm"] == aid}
    got = [n["id"] for n in nodes if n["arm"] == aid and n.get("start")]
    for one in got:
        got += [o for o in by_id[one]["links"] if o in his and o not in got]
    assert len(got) == len(his), ("not all of an arm can be got to", aid)

# ------------------------------------------------------------ is it any good
everything = nodes + steps
names = {n["id"]: n for n in everything}
assert len(names) == len(everything)
for i, a in enumerate(everything):
    for b in everything[i + 1:]:
        d = math.dist((a["x"], a["y"]), (b["x"], b["y"]))
        assert d >= APART, ("too close", a["id"], b["id"], round(d, 2))
for a in everything:
    for other in a["links"]:
        b = names[other]
        if a["id"] > other:
            continue
        for c in everything:
            if c is a or c is b:
                continue
            d = far_from(xy(c), xy(a), xy(b))
            assert d >= .55, ("lies on a path", c["id"], a["id"], other, round(d, 2))
nodes.append({"id": "mastery", "arm": "", "ring": 0, "x": 0, "y": 0, "colour": "#ffffff", "links": [],
              "name": "Mastery", "icon": "mastery", "big": True, "needs": "all", "repeats": True,
              "blurb": "+6% damage, again and again. Opens when all the rest is learnt.",
              "effects": [{"op": "mult", "stat": "damage", "value": 1.06}]})
arms = []
for arm, (aid, aname, colour, _) in enumerate(ARMS):
    # Its name stands outside the straight side of the hexagon, its mist further out.
    lean = 60 * arm - 60
    name_at, mist = apart(aid, *place(lean, 12.7, 0, 0)), apart(aid, *place(lean, 9.0, 0, 0))
    arms.append({"id": aid, "name": aname, "colour": colour, "turn": lean, "x": name_at[0], "y": name_at[1],
                 "mist": list(mist)})
head = {"_comment": "Written by tools/design/make_tree.py. Change it there.",
        "arms": arms, "groups": groups, "reach": round(max(math.hypot(*xy(n)) for n in nodes) + 1.5, 1)}
with open("data/tree.json", "w", encoding="utf8", newline="\n") as f:
    f.write(json.dumps(head)[:-1] + ', "nodes": [\n' + ",\n".join(json.dumps(n) for n in nodes) + "\n]}\n")
print(len(nodes), "nodes")
print(sum(n["big"] for n in nodes), "of them big")
