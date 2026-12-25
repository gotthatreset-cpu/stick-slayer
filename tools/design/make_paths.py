"""Write data/paths.json: the five paths, five branches of the skill tree.

    python tools/design/make_paths.py && python tools/design/make_tree.py

A branch begins at a gate, beside the middle of the tree: whoever learns that has
taken the path. Behind it lie four skills, one after the other, each with four
steps round it and one of the path's gift between it and the next, and the great
one at the tip. All five have the same shape, so that one is as long as another;
what differs is what the steps do. How strong each comes out is held level with
tools/playthrough.gd path=ID, by "even" below. make_tree.py keeps the room free.
"""

import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "data", "paths.json")

# Which way each of them grows from the middle, in degrees: the sixth way, straight
# down, is left to the trunk.
TURN = {"frankenstein": -90, "reaper": -30, "vampire": 30, "necromancer": 150, "werewolf": 210}
GATE, FIRST, SECTION = 3.3, 5.3, 6.2  # how far out: the gate, the first skill, and from one skill to the next
ASIDE = 1.2  # how far to the side the steps of a skill lie


# What a small step of a skill has written on its foot, by the number it changes.
TAGS = dict(power="Power", hits="More", most="More", cool="Sooner", seconds="Longer", rage="Rage", back="Back", finish="Finish")


def add(stat, value):
    return {"op": "add", "stat": stat, "value": value}


def mult(stat, value):
    return {"op": "mult", "stat": stat, "value": value}


def skill(id_, name, kind, colour, blurb, **more):
    return dict(id=id_, name=name, kind=kind, colour=colour, blurb=blurb, **more)


PATHS = [
    dict(
        id="frankenstein", name="Frankenstein", title="The Stitched One", art="strength",
        colour="#6fb3a8", weapon="fists",
        words="Slow, and every blow is an earthquake.",
        gift="Weight",
        gift_words="He swings slower and much harder. Every fourth swing is a slam that runs on to the next monster.",
        base=[mult("haste", 0.62), mult("damage", 1.30), mult("click", 0.80)],
        skills=[
            skill("slam", "Ground Slam", "instant", "#6fb3a8", "One huge blow. Half of it runs down the road to the next two.",
                  energy=14, cooldown=8, power=7, hits=2, share=0.5),
            skill("bolt", "Living Lightning", "timed", "#7fd4ff", "His blows throw lightning, and some of it leaps on to the next one.",
                  mana=30, cooldown=40, seconds=15, power=0.45, share=0.5),
            skill("jolt", "Jolt", "timed", "#ffe06a", "The monster is stunned: a boss's clock stands still, and it takes more.",
                  energy=16, cooldown=25, seconds=5, power=1.5),
            skill("heart", "Second Heart", "timed", "#d8645a", "Taps cost nothing, and everything he does lands harder.",
                  mana=34, cooldown=50, seconds=10, power=1.6),
        ],
        steps=[
            [("Thick neck", "+8% damage", [add("damage", .08)]), ("Bigger fists", "Slams are 40% stronger", [add("gift_power", .4)]),
             ("Iron staples", "+10% boss damage", [add("boss_damage", .10)]), ("Heavier still", "Slams are 60% stronger", [add("gift_power", .6)])],
            [("Broad hands", "+2 power for Ground Slam", [add("slam_power", 2)]), ("Long crack", "Ground Slam reaches one more", [add("slam_hits", 1)]),
             ("Both arms", "+3 power for Ground Slam", [add("slam_power", 3)]), ("Up again", "Ground Slam is back 30% sooner", [add("slam_cool", -.3)])],
            [("More sparks", "+20% lightning", [add("bolt_power", .20)]), ("Copper veins", "+5 seconds of lightning", [add("bolt_seconds", 5)]),
             ("Storm in him", "+30% lightning", [add("bolt_power", .30)]), ("Never quite out", "Living Lightning is back 25% sooner", [add("bolt_cool", -.25)])],
            [("Rattled", "It takes 25% more from Jolt", [add("jolt_power", .25)]), ("Numb", "+2 seconds of Jolt", [add("jolt_seconds", 2)]),
             ("Knocked silly", "It takes 25% more from Jolt", [add("jolt_power", .25)]), ("Quick charge", "Jolt is back 25% sooner", [add("jolt_cool", -.25)])],
            [("Loud beat", "Second Heart is 20% stronger", [add("heart_power", .2)]), ("Long beat", "+4 seconds of Second Heart", [add("heart_seconds", 4)]),
             ("Two at once", "Second Heart is 30% stronger", [add("heart_power", .3)]), ("Hard to stop", "Second Heart is back 25% sooner", [add("heart_cool", -.25)])],
            [("It is alive", "Every third swing is a slam, and slams run on in full", [add("gift_often", 1), add("gift_share", .5)])],
        ]),
    dict(
        id="vampire", name="Vampire", title="The Night Guest", art="speed",
        colour="#c23a55", weapon="claws",
        words="Faster than anything that bleeds.",
        gift="Thirst",
        gift_words="He runs and swings faster, and every blow gives back energy.",
        base=[mult("haste", 1.55), mult("run_speed", 1.25), mult("damage", 0.80), mult("click", 0.58), add("gift_energy", 0.20)],
        skills=[
            skill("bats", "Bat Dash", "instant", "#8a5cc2", "A swarm of bats: he is at the next one at once and strikes. If it falls, on to the one after.",
                  energy=12, cooldown=8, power=5, hits=3),
            skill("claws", "Red Claws", "instant", "#d8425a", "Six slashes, and a wound that goes on hurting.",
                  energy=14, cooldown=12, hits=6, seconds=6, power=0.8),
            skill("feast", "Blood Feast", "timed", "#c23a55", "Every blow gives back more energy, and all of them land harder.",
                  mana=32, cooldown=40, seconds=12, power=1.5, gain=1.0),
            skill("mist", "Night Flight", "timed", "#7a86c8", "He runs like mist and swings even faster.",
                  mana=30, cooldown=45, seconds=10, power=1.6),
        ],
        steps=[
            [("Light feet", "+6% attack speed", [add("haste", .06)]), ("Thirsty", "+0.15 energy a blow", [add("gift_energy", .15)]),
             ("Long nights", "+8% damage", [add("damage", .08)]), ("Thirstier", "+0.2 energy a blow", [add("gift_energy", .2)])],
            [("More bats", "+2 power for Bat Dash", [add("bats_power", 2)]), ("Whole colony", "Bat Dash goes on to one more", [add("bats_hits", 1)]),
             ("Sharp wings", "+3 power for Bat Dash", [add("bats_power", 3)]), ("Out again", "Bat Dash is back 30% sooner", [add("bats_cool", -.3)])],
            [("Two more", "+2 slashes", [add("claws_hits", 2)]), ("Deep", "The wound hurts 40% more", [add("claws_power", .4)]),
             ("Three more", "+3 slashes", [add("claws_hits", 3)]), ("Always sharp", "Red Claws is back 25% sooner", [add("claws_cool", -.25)])],
            [("Full table", "Blood Feast is 15% stronger", [add("feast_power", .15)]), ("Second course", "+4 seconds of Blood Feast", [add("feast_seconds", 4)]),
             ("No manners", "Blood Feast is 25% stronger", [add("feast_power", .25)]), ("Hungry again", "Blood Feast is back 25% sooner", [add("feast_cool", -.25)])],
            [("Thin air", "Night Flight is 20% faster", [add("mist_power", .2)]), ("Long night", "+4 seconds of Night Flight", [add("mist_seconds", 4)]),
             ("Nothing but wind", "Night Flight is 30% faster", [add("mist_power", .3)]), ("New moon", "Night Flight is back 25% sooner", [add("mist_cool", -.25)])],
            [("Lord of the night", "One blow in five strikes twice", [add("double_hit", .20)])],
        ]),
    dict(
        id="werewolf", name="Werewolf", title="The One Who Changes", art="rage",
        colour="#c98a4a", weapon="paws",
        words="The longer the fight, the worse for them.",
        gift="Rage",
        gift_words="Every blow makes him angrier and stronger. When he is full of it he changes shape.",
        base=[mult("damage", 0.76), mult("click", 0.75), add("rage_hit", 1.5), add("rage_power", 0.30), add("beast_seconds", 10), add("beast_power", 1.3)],
        skills=[
            skill("rend", "Rend", "instant", "#d8763c", "Three tearing blows. Each makes him angrier.",
                  energy=14, cooldown=8, hits=3, power=2.5, rage=4),
            skill("pounce", "Pounce", "instant", "#c98a4a", "A leap at the next one from wherever he is, and all his weight in it.",
                  energy=12, cooldown=11, power=6, rage=8),
            skill("howl", "Howl", "timed", "#cfc6b4", "Rage comes three times as fast and does not sink, and he hits harder.",
                  mana=30, cooldown=40, seconds=12, power=1.35, gain=3),
            skill("moon", "Full Moon", "instant", "#e8e2c0", "He changes at once.",
                  mana=42, cooldown=60, seconds=12),
        ],
        steps=[
            [("Short temper", "+0.5 rage a blow", [add("rage_hit", .5)]), ("Old grudge", "Full rage is worth 15% more", [add("rage_power", .15)]),
             ("Thick fur", "+8% damage", [add("damage", .08)]), ("Seeing red", "Full rage is worth another 15%", [add("rage_power", .15)])],
            [("Long claws", "+0.8 power for Rend", [add("rend_power", .8)]), ("Once more", "Rend tears once more", [add("rend_hits", 1)]),
             ("Longer claws", "+1 power for Rend", [add("rend_power", 1)]), ("Not done yet", "Rend is back 30% sooner", [add("rend_cool", -.3)])],
            [("Strong legs", "+3 power for Pounce", [add("pounce_power", 3)]), ("Blood up", "Pounce brings 8 more rage", [add("pounce_rage", 8)]),
             ("Full weight", "+4 power for Pounce", [add("pounce_power", 4)]), ("Spring", "Pounce is back 25% sooner", [add("pounce_cool", -.25)])],
            [("Deep chest", "Howl is 15% stronger", [add("howl_power", .15)]), ("Echo", "+4 seconds of Howl", [add("howl_seconds", 4)]),
             ("The hills answer", "Howl is 20% stronger", [add("howl_power", .2)]), ("Hoarse", "Howl is back 25% sooner", [add("howl_cool", -.25)])],
            [("Bright night", "+3 seconds in his other shape", [add("beast_seconds", 3)]), ("All teeth", "His other shape is 15% stronger", [add("beast_power", .15)]),
             ("Harvest moon", "+3 seconds in his other shape", [add("beast_seconds", 3)]), ("It never sets", "Full Moon is back 25% sooner", [add("moon_cool", -.25)])],
            [("More wolf than man", "He keeps half his rage when he turns back", [add("rage_kept", 50)])],
        ]),
    dict(
        id="necromancer", name="Necromancer", title="The Gravecaller", art="summoning",
        colour="#8fc46a", weapon="staff",
        words="What he kills works for him.",
        gift="Followers",
        gift_words="A slain monster may rise again and fight at his side for a while.",
        base=[mult("damage", 1.10), mult("click", 0.96), add("dead_chance", 0.30), add("dead_most", 3), add("dead_seconds", 14), add("dead_power", 0.24)],
        skills=[
            skill("raise", "Raise the Dead", "instant", "#8fc46a", "Three followers rise at once, more than he could otherwise lead.",
                  mana=28, cooldown=24, hits=3),
            skill("spear", "Bone Spear", "instant", "#e6dcc0", "Goes through the first and on into the next two.",
                  energy=14, cooldown=8, power=6, hits=2, share=0.6),
            skill("rally", "Grave Dance", "timed", "#a8e08a", "His followers strike two and a half times as often.",
                  mana=32, cooldown=40, seconds=12, power=2.5),
            skill("burst", "Last Service", "instant", "#6fd0b0", "Every follower throws himself at the monster and is gone. The first always comes for free.",
                  energy=16, cooldown=16, power=3.4),
        ],
        steps=[
            [("Shallow graves", "10% more of them rise", [add("dead_chance", .10)]), ("Better bones", "Followers are 20% stronger", [add("dead_power", .05)]),
             ("Longer service", "+4 seconds for followers", [add("dead_seconds", 4)]), ("Old soldiers", "Followers are 25% stronger", [add("dead_power", .06)])],
            [("One more", "Raise the Dead brings one more", [add("raise_hits", 1)]), ("Wide circle", "He can lead one more", [add("dead_most", 1)]),
             ("And another", "Raise the Dead brings one more", [add("raise_hits", 1)]), ("Restless", "Raise the Dead is back 30% sooner", [add("raise_cool", -.3)])],
            [("Sharpened", "+2 power for Bone Spear", [add("spear_power", 2)]), ("Straight through", "Bone Spear goes on into one more", [add("spear_hits", 1)]),
             ("Barbed", "+3 power for Bone Spear", [add("spear_power", 3)]), ("Plenty of bones", "Bone Spear is back 30% sooner", [add("spear_cool", -.3)])],
            [("Quicker tune", "Grave Dance is 20% faster", [add("rally_power", .5)]), ("One more verse", "+4 seconds of Grave Dance", [add("rally_seconds", 4)]),
             ("Everybody up", "Grave Dance is 25% faster", [add("rally_power", .6)]), ("Encore", "Grave Dance is back 25% sooner", [add("rally_cool", -.25)])],
            [("Willing", "+1 power for Last Service", [add("burst_power", 1)]), ("Not wasted", "Half of them get up again", [add("burst_back", .5)]),
             ("Eager", "+1.4 power for Last Service", [add("burst_power", 1.4)]), ("Next in line", "Last Service is back 25% sooner", [add("burst_cool", -.25)])],
            [("King of nothing", "He can lead two more, and one never leaves him", [add("dead_most", 2), add("dead_stays", 1)])],
        ]),
    dict(
        id="reaper", name="Reaper", title="The Last Visitor", art="critical hits",
        colour="#9a8fd0", weapon="scythe",
        words="He only ever needs one good swing.",
        gift="The end",
        gift_words="He hits critically more often, and what is nearly dead falls at once.",
        base=[mult("haste", 0.85), mult("damage", 1.02), mult("click", 0.92), add("crit_chance", 0.12), add("finish", 0.06)],
        skills=[
            skill("reap", "Harvest", "instant", "#9a8fd0", "One swing that is always critical. If it is the last, half the energy comes back.",
                  energy=14, cooldown=8, power=4),
            skill("souls", "Soul Edge", "hits", "#8fd8e0", "The next six hits are all critical, and stronger.",
                  energy=16, cooldown=14, hits=6, power=1.3),
            skill("door", "Death's Door", "timed", "#c8485a", "Whoever has less than a fifth of his health left falls. He hits harder too.",
                  mana=32, cooldown=40, seconds=12, power=1.35, finish=0.14),
            skill("toll", "The Toll", "timed", "#d0b46a", "Six seconds long he counts. Then half of all the damage falls once more.",
                  mana=30, cooldown=35, seconds=6, power=0.5),
        ],
        steps=[
            [("Whetted", "+3% critical chance", [add("crit_chance", .03)]), ("Nearly there", "They fall at 2% more health", [add("finish", .02)]),
             ("Long reach", "+20% critical damage", [add("crit_damage", .2)]), ("Closer", "They fall at 3% more health", [add("finish", .03)])],
            [("Full swing", "+1 power for Harvest", [add("reap_power", 1)]), ("Good year", "All of the energy comes back", [add("reap_back", .5)]),
             ("Wide swing", "+1.5 power for Harvest", [add("reap_power", 1.5)]), ("Next field", "Harvest is back 30% sooner", [add("reap_cool", -.3)])],
            [("Two more souls", "+2 hits with Soul Edge", [add("souls_hits", 2)]), ("Cold light", "Soul Edge is 20% stronger", [add("souls_power", .2)]),
             ("Three more souls", "+3 hits with Soul Edge", [add("souls_hits", 3)]), ("Never dull", "Soul Edge is back 25% sooner", [add("souls_cool", -.25)])],
            [("Ajar", "Death's Door is 15% stronger", [add("door_power", .15)]), ("Draught", "+4 seconds of Death's Door", [add("door_seconds", 4)]),
             ("Wide open", "They fall at 5% more health while it lasts", [add("door_finish", .05)]), ("No lock", "Death's Door is back 25% sooner", [add("door_cool", -.25)])],
            [("Louder", "10% more falls once more", [add("toll_power", .1)]), ("Long count", "+2 seconds of The Toll", [add("toll_seconds", 2)]),
             ("Louder still", "15% more falls once more", [add("toll_power", .15)]), ("Every hour", "The Toll is back 25% sooner", [add("toll_cool", -.25)])],
            [("Nobody waits", "+60% critical damage", [add("crit_damage", .6)])],
        ]),
]


def spot(id_, out, side):
    a = math.radians(TURN[id_])
    return dict(x=round(out * math.cos(a) - side * math.sin(a), 3), y=round(out * math.sin(a) + side * math.cos(a), 3))


def build():
    done = []
    for path in PATHS:
        path = dict(path)
        steps, id_ = path.pop("steps"), path["id"]
        nodes = []
        pre = "pa_%s_" % id_[:4]

        def node(name_, out, side, name, blurb, effects, icon, big=False, **more):
            nodes.append(dict(id=pre + name_, path=id_, arm="", **spot(id_, out, side), name=name, blurb=blurb, effects=effects,
                              big=big, colour=path["colour"], icon=icon, links=[], **more))

        def link(a, b):
            one, other = (next(n for n in nodes if n["id"] == pre + c) for c in (a, b))
            one["links"].append(other["id"])
            other["links"].append(one["id"])

        node("gate", GATE, 0, path["name"], path["gift_words"], [], "path_" + id_, True, start=True, gate=True)
        before = "gate"
        for k in range(4):
            one, here, out, c = path["skills"][k], steps[k + 1], FIRST + SECTION * k, str(k + 1)
            icon = "skill:" + one["id"]
            node(c + "0", out, 0, one["name"], one["blurb"], [{"op": "skill", "stat": one["id"]}], icon, True)
            # The weaker of each pair first: one and three left of it, two and four right.
            for j, (row, far, side) in enumerate(((1, 1.5, -1), (2, 1.5, 1), (3, 3.1, -1), (4, 3.1, 1))):
                name, blurb, effects = here[j]
                node(c + str(row), out + far, side * ASIDE, name, blurb, effects, icon, tag=TAGS[effects[0]["stat"].rsplit("_", 1)[1]])
            name, blurb, effects = steps[0][k]
            node("0" + c, out + 4.6, 0, name, blurb, effects, "gift_" + id_)
            for a, b in ((before, c + "0"), (c + "0", c + "1"), (c + "0", c + "2"), (c + "1", c + "3"), (c + "2", c + "4"),
                         (c + "3", "0" + c), (c + "4", "0" + c)):
                link(a, b)
            before = "0" + c
        name, blurb, effects = steps[5][0]
        node("end", FIRST + SECTION * 4, 0, name, blurb, effects, "path_" + id_, True)
        link(before, "end")
        path["turn"] = TURN[id_]
        path["tip"] = FIRST + SECTION * 4
        path["nodes"] = nodes
        assert len(nodes) == 26, len(nodes)
        done.append(path)
    plans = {json.dumps([(n["id"][8:], n["big"], [o[8:] for o in n["links"]]) for n in p["nodes"]]) for p in done}
    assert len(plans) == 1, "all five have one plan"
    return done


if __name__ == "__main__":
    data = {"_comment": ["From tools/design/make_paths.py: change it there. battle.gd's PathArts says what each skill does."],
            "opens_at": 10, "levels_a_point": 3, "paths": build()}
    with open(OUT, "w", encoding="utf8", newline="\n") as f:
        json.dump(data, f, indent="\t", ensure_ascii=False)
        f.write("\n")
    print("paths", [p["id"] for p in data["paths"]], "steps", [len(p["nodes"]) for p in data["paths"]])
