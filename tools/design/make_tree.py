"""Writes data/tree.json: the skill tree, six arms of a hexagon.

    python tools/design/make_tree.py

Ring by ring from the middle: every node touches one or two of the ring inside
it, and every second ring can also be walked sideways. What is where is the
table ARMS; nothing else needs touching to change the tree. The last node, in
the middle, can be bought again and again once all the others are his.
"""
import json, math

RINGS = 6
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
 "gold": ("Deep Pockets", "gold", .12, "add", "+12% gold"),
 "gold2": ("Deeper Pockets", "gold", .25, "add", "+25% gold"),
 "chest": ("Nose for Gold", "treasure_chance", .005, "add", "+0.5% chance of a chest"),
 "chestg": ("Fuller Chests", "treasure_gold", .3, "add", "+30% gold from chests"),
 "elite": ("Big Game", "elite_gold", .4, "add", "+40% gold from big monsters"),
 "en": ("Stamina", "energy_max", 8, "add", "+8 energy"),
 "enhit": ("Warm Up", "energy_hit", .25, "add", "+0.25 energy for every swing"),
 "enreg": ("Quick Rest", "energy_regen", .25, "add", "+0.25 energy a second"),
 "kill": ("Bloodrush", "kill_energy", 1, "add", "+1 energy for every monster"),
 "mana": ("Clear Head", "mana_max", 8, "add", "+8 mana"),
 "mreg": ("Deep Thought", "mana_regen", .08, "add", "+0.08 mana a second"),
 "cool": ("Fast Learner", "cooldown", .97, "mult", "Skills are ready 3% sooner"),
 "xp": ("Good Student", "xp", .06, "add", "+6% experience"),
 "haste": ("Quick Hands", "haste", .04, "add", "+4% attack speed"),
 "run": ("Light Feet", "run_speed", .08, "add", "+8% running speed"),
 "cheap": ("Haggler", "gear_cost", .97, "mult", "Gear costs 3% less"),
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
 "autopilot": ("Autopilot", sk("autopilot"), "He can use skills and buy gear by himself"),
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
 "fort": ("Lucky Streak", ad(fortune_time=10), "Fortune lasts 10 seconds longer"),
 "forp": ("Midas Hands", ad(fortune_power=2), "Fortune gives 5 times the gold"),
 "breathe": ("Deep Breath", ad(breath_energy=40), "Second Breath gives 40 more energy"),
 "quickt": ("Second Wind", ad(quick_time=8), "Quickstep lasts 8 seconds longer"),
 "critm": ("Bright Ideas", ad(crit_mana=.4), "Critical hits give 0.4 mana"),
 "gcrit": ("Assassin", ad(crit_chance=.08, crit_damage=1.0), "+8% critical chance, +100% critical damage"),
 "gdmg": ("Warlord", ad(damage=1.0), "+100% damage"),
 "gclick": ("Thousand Fists", ad(click=.25), "Taps hit for 25% more of a swing"),
 "ggold": ("King's Ransom", ad(gold=1.0), "+100% gold"),
 "gen": ("Never Tired", ad(energy_max=50, energy_regen=1.0), "+50 energy, +1 energy a second"),
 "gmind": ("Sage", ad(mana_max=50, mana_regen=.4), "+50 mana, +0.4 mana a second"),
 "ghaste": ("Blur", ad(haste=.25, run_speed=.5), "+25% attack speed, +50% running speed"),
}
# For each arm, ring 1..6, as many entries as the ring has nodes in one arm.
ARMS = [
 ("blade", "Blade", "#ff8a3c", [["dmg"], ["dmg", "titan"], ["boss", "warcry", "dmg"], ["dmg", "titanp", "btime", "dmg"],
   ["dmg2", "boss", "cryt", "dmg", "btime"], ["cryp", "dmg2", "boss", "gdmg", "dmg2", "boss"]]),
 ("luck", "Luck", "#f7b92a", [["gold"], ["cc", "gold"], ["fortune", "cd", "chest"], ["cc", "gold", "chestg", "cd"],
   ["gold2", "cc", "fort", "elite", "chest"], ["cd", "gcrit", "chestg", "ggold", "gold2", "forp"]]),
 ("swift", "Swift", "#2fb8ae", [["haste"], ["run", "quickstep"], ["haste", "cheap", "run"], ["haste", "quickt", "cheap", "xp"],
   ["run", "haste", "cheap", "haste", "xp"], ["haste", "cheap", "ghaste", "haste", "run", "cheap"]]),
 ("vigor", "Vigor", "#62bb4a", [["enhit"], ["en", "enreg"], ["autopilot", "enhit", "kill"], ["en", "enreg", "enhit", "en"],
   ["kill", "en", "flurry5", "enreg", "en"], ["enhit", "en", "gen", "kill", "enreg", "en"]]),
 ("mind", "Mind", "#8f9bff", [["mana"], ["breath", "mreg"], ["mana", "cool", "xp"], ["rewind", "mreg", "breathe", "cool"],
   ["mana", "xp", "cool", "mreg", "mana"], ["cool", "critm", "xp", "gmind", "mreg", "cool"]]),
 ("fist", "Fist", "#e8463a", [["click"], ["heavy", "click"], ["click", "storm", "flurry3"], ["click", "heavy4", "click", "cc"],
   ["stormr", "click2", "click", "heavyp", "click"], ["click2", "stormc", "click", "gclick", "click2", "cc"]]),
]


def spot(ring, i):
    """Node i of `ring`, counting round from the right, on a hexagon."""
    side, along = divmod(i, ring)
    corner = lambda k: (math.cos(math.radians(60 * k - 90)), math.sin(math.radians(60 * k - 90)))
    (ax, ay), (bx, by) = corner(side), corner(side + 1)
    t = along / ring
    return round(ring * (ax + (bx - ax) * t), 3), round(ring * (ay + (by - ay) * t), 3)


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
nodes.append({"id": "mastery", "arm": "", "ring": 0, "x": 0, "y": 0, "colour": "#ffffff", "links": [],
              "name": "Mastery", "icon": "mastery", "big": True, "needs": "all", "repeats": True,
              "blurb": "+12% damage, again and again. Opens when all the rest is learnt.",
              "effects": [{"op": "mult", "stat": "damage", "value": 1.12}]})
head = {"_comment": "Written by tools/design/make_tree.py. Change it there.",
        "arms": [{"id": a, "name": n, "colour": c} for a, n, c, _ in ARMS]}
with open("data/tree.json", "w", encoding="utf8", newline="\n") as f:
    f.write(json.dumps(head)[:-1] + ', "nodes": [\n' + ",\n".join(json.dumps(n) for n in nodes) + "\n]}\n")
print(len(nodes), "nodes")
