"""Writes data/automator.json: what the Automator can wait for and do, and the
tree those are bought in.

    python tools/design/make_automator.py

A line of a plan is an OMEN (when) and an ORDER (what). Three are his from the
start; every other one is a node, and so are longer lists, more plans and
quicker hands. Six arms of eight nodes, all of one shape. Nothing but ARMS needs
touching to change what is where. Never change an id: saves hold them.
"""
import json, math

# id: (name, words, icon, tag). `icon` is one of tree_icons.gd, or "skill:<id>".
OMENS = {
 "always": ("Always", "Whenever nothing above it is done.", "mastery", ""),
 "every_4": ("Every 4 seconds", "Rests for 4 seconds after each time.", "cool", "4 s"),
 "every_10": ("Every 10 seconds", "Rests for 10 seconds after each time.", "cool", "10 s"),
 "every_40": ("Every 40 seconds", "Rests for 40 seconds after each time.", "cool", "40 s"),
 "every_90": ("Every 90 seconds", "Rests for 90 seconds after each time.", "cool", "90 s"),
 "every_300": ("Every 5 minutes", "Rests for 5 minutes after each time.", "cool", "5 min"),
 "foe_fresh": ("Foe over half", "The one before him has more than half its health.", "dmg", ">50%"),
 "foe_weak": ("Foe under half", "The one before him has less than half its health.", "gcrit", "<50%"),
 "energy_90": ("Energy over 90%", "He is bursting with energy.", "en", ">90%"),
 "energy_50": ("Energy over half", "More than half his energy is there.", "en", ">50%"),
 "energy_30": ("Energy under 30%", "Less than 30% of his energy is left.", "en", "<30%"),
 "energy_10": ("Energy under 10%", "Less than 10% of his energy is left.", "en", "<10%"),
 "mana_90": ("Mana over 90%", "His mana is all but full.", "mana", ">90%"),
 "mana_50": ("Mana over half", "More than half his mana is there.", "mana", ">50%"),
 "boss": ("Facing a boss", "A boss stands before him.", "boss", ""),
 "no_boss": ("No boss near", "What stands before him is no boss, or nothing does.", "run", ""),
 "boss_late": ("Boss clock under 10 s", "Less than 10 seconds are left to kill the boss.", "btime", "<10 s"),
 "escaped": ("A boss got away", "He has stopped before a boss he could not kill.", "forget", ""),
 "chest": ("A chest in front", "A cursed chest stands before him.", "chest", ""),
 "cry_off": ("War Cry is over", "War Cry is not working now.", "skill:warcry", "off"),
 "cry_on": ("War Cry is on", "War Cry is working now.", "skill:warcry", "on"),
 "storm_off": ("Storm is over", "Blade Storm is not blowing now.", "skill:storm", "off"),
 "fortune_off": ("Fortune is over", "Fortune is not working now.", "skill:fortune", "off"),
}
SKILLS = [("flurry", "Flurry"), ("heavy", "Heavy Hands"), ("storm", "Blade Storm"), ("titan", "Titan Strike"),
          ("warcry", "War Cry"), ("breath", "Second Breath"), ("quickstep", "Quickstep"), ("fortune", "Fortune"),
          ("rewind", "Rewind")]
ORDERS = {
 "tap": ("Tap", "One tap, as if it were yours. He leaves you a fifth of the energy.", "click"),
 **{i: (n, "Uses " + n + (", unless it would be wasted." if i != "rewind" else ", if the last skill has 10 seconds to wait."),
        "skill:" + i) for i, n in SKILLS},
 "buy_new": ("Take new gear", "Buys the best of the three on offer.", "tab_gear"),
 "level_cheap": ("Cheapest level", "Levels the gear that costs least, with half his gold at most.", "cheap"),
 "level_new": ("Newest gear up", "Levels his newest piece, with half his gold at most.", "anvil"),
 "push": ("On to the boss", "Goes on again, half a minute after he has stopped.", "skill:quickstep"),
 "world": ("On to the next world", "Leaves a finished world for the next. Gold and gear stay behind.", "tab_worlds"),
 "plan": ("Next plan", "Goes over to the next plan that has lines in it.", "tab_deeds"),
}
FREE = {"omens": ["always", "every_10"], "orders": ["tap"], "lines": 4, "plans": 1, "hands": 4}
MORE = {
 "line": ("Longer Memory", "One more line in every plan", "gmind", {"stat": "lines", "value": 1}),
 "plan2": ("Second Plan", "A second plan beside the first", "tab_deeds", {"stat": "plans", "value": 1}),
 "plan3": ("Third Plan", "A third plan beside the others", "tab_deeds", {"stat": "plans", "value": 1}),
 "hand": ("Restless Fingers", "The order to tap: one more tap a second", "click2", {"stat": "hands", "value": 1}),
}
# Eight nodes each, from the middle out. "+" before an order, "?" before an omen.
ARMS = [
 ("hands", "Hands", "#d0602c", ["+flurry", "+heavy", "hand", "+titan", "+storm", "+quickstep", "hand", "+rewind"]),
 ("spirit", "Spirit", "#c9952e", ["+warcry", "?cry_off", "+breath", "?cry_on", "line", "?storm_off", "+fortune", "?fortune_off"]),
 ("blood", "Blood", "#bc3430", ["?energy_50", "?energy_30", "?mana_50", "?energy_90", "line", "?mana_90", "?energy_10", "line"]),
 ("hours", "Hours", "#8478c4", ["?every_4", "?every_40", "line", "?every_90", "?boss_late", "line", "?every_300", "+plan"]),
 ("eyes", "Eyes", "#3a9088", ["?foe_fresh", "?boss", "?foe_weak", "line", "?no_boss", "?chest", "?escaped", "line"]),
 ("road", "Road", "#64903e", ["+buy_new", "+level_cheap", "line", "+level_new", "plan2", "+push", "plan3", "+world"]),
]
AT = [(2.3, 0), (4.4, -1.15), (4.4, 1.15), (6.5, -2.2), (6.5, 0), (6.5, 2.2), (8.6, -1.15), (8.6, 1.15)]
LINKS = [(0, 1), (0, 2), (1, 3), (1, 4), (2, 4), (2, 5), (3, 6), (4, 6), (4, 7), (5, 7)]

nodes, seen = [], {}
for arm, (aid, name, colour, what) in enumerate(ARMS):
    a = math.radians(60 * arm - 60)
    mine = []
    for k, w in enumerate(what):
        x, y = AT[k]
        n = {"id": f"au_{aid}_{k}", "arm": aid, "x": round(math.cos(a) * x - math.sin(a) * y, 3),
             "y": round(math.sin(a) * x + math.cos(a) * y, 3), "colour": colour, "links": []}
        if w[0] in "?+":
            name_, words, icon = (OMENS if w[0] == "?" else ORDERS)[w[1:]][:3]
            n |= {"name": name_, "icon": icon, "big": w[0] == "+", "blurb": words,
                  "effects": [{"op": "omen" if w[0] == "?" else "order", "stat": w[1:]}]}
            if w[0] == "?" and OMENS[w[1:]][3]:
                n["tag"] = OMENS[w[1:]][3]
            assert w not in seen, w
            seen[w] = n["id"]
        else:
            name_, words, icon, effect = MORE[w]
            n |= {"name": name_, "icon": icon, "big": w.startswith("plan"), "blurb": words, "effects": [{"op": "add", **effect}],
                  "tag": {"line": "+1", "hand": "+1", "plan2": "2", "plan3": "3"}[w]}
        if k == 0:
            n["start"] = True
        mine.append(n)
    for p, q in LINKS:
        mine[p]["links"].append(mine[q]["id"])
        mine[q]["links"].append(mine[p]["id"])
    nodes.append(mine)
for k in range(6):  # Round the ring, from each arm to the next.
    p, q = nodes[k][5], nodes[(k + 1) % 6][3]
    p["links"].append(q["id"])
    q["links"].append(p["id"])
nodes = [n for arm in nodes for n in arm]

for w in ["?" + o for o in OMENS if o not in FREE["omens"]] + ["+" + o for o in ORDERS if o not in FREE["orders"]]:
    assert w in seen, ("nowhere to be had", w)
for i, a in enumerate(nodes):
    for b in nodes[i + 1:]:
        assert math.dist((a["x"], a["y"]), (b["x"], b["y"])) > 1.7, (a["id"], b["id"])
one = lambda d: ",\n".join("  " + json.dumps({"id": i, "name": v[0], "words": v[1], "icon": v[2],
                                              **({"tag": v[3]} if len(v) > 3 and v[3] else {})}) for i, v in d.items())
with open("data/automator.json", "w", encoding="utf8", newline="\n") as f:
    f.write('{"_comment": "Written by tools/design/make_automator.py. Change it there.",\n"free": %s,\n"reach": 11.5,\n'
            '"arms": %s,\n"omens": [\n%s\n],\n"orders": [\n%s\n],\n"nodes": [\n%s\n]}\n' % (
                json.dumps(FREE), json.dumps([{"id": a, "name": n, "colour": c} for a, n, c, _ in ARMS]),
                one(OMENS), one(ORDERS), ",\n".join("  " + json.dumps(n) for n in nodes)))
print(len(OMENS), "omens,", len(ORDERS), "orders,", len(nodes), "nodes")
