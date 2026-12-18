"""Writes data/achievements.json: what there is to be proud of.

    python tools/design/make_deeds.py

Each deed is a number that reaches a mark. The numbers are Hero's counters
(kills_<kind> among them) and the ones Achievements.read_stat() works out; the
pictures are TreeIcons'. Stardust for all of them together is printed.
"""
import json

KINDS = [("fight", "Fighting"), ("road", "The Road"), ("gear", "Gear and Gold"),
         ("learn", "Learning"), ("silly", "Nobody Asked")]
DEEDS = [
 # id, name, words, kind, stat, mark, Stardust, picture
 ("first_kill", "It Started It", "Beat a monster.", "fight", "kills", 1, 1, "dmg"),
 ("kills_100", "Pest Control", "Beat 100 monsters.", "fight", "kills", 100, 2, "dmg"),
 ("kills_1000", "Quiet Neighbourhood", "Beat 1,000 monsters.", "fight", "kills", 1000, 4, "dmg2"),
 ("kills_10000", "Nobody Left to Ask", "Beat 10,000 monsters.", "fight", "kills", 10000, 6, "gdmg"),
 ("boss_1", "Bigger They Are", "Beat a boss.", "fight", "bosses", 1, 2, "boss"),
 ("boss_20", "Head Hunter", "Beat 20 bosses.", "fight", "bosses", 20, 4, "boss"),
 ("boss_100", "Management Problem", "Beat 100 bosses.", "fight", "bosses", 100, 6, "boss"),
 ("elite_10", "Pick on Someone Your Own Size", "Beat 10 big monsters.", "fight", "elites", 10, 2, "elite"),
 ("elite_250", "He Did Not Listen", "Beat 250 big monsters.", "fight", "elites", 250, 5, "elite"),
 ("crit_100", "Where It Hurts", "Land 100 critical hits.", "fight", "crits", 100, 2, "cd"),
 ("crit_5000", "Surgeon", "Land 5,000 critical hits.", "fight", "crits", 5000, 5, "cd"),
 ("tap_500", "Helping Hand", "Tap 500 times.", "fight", "clicks", 500, 2, "click"),
 ("tap_10000", "Tap Dancer", "Tap 10,000 times.", "fight", "clicks", 10000, 5, "click2"),
 ("power_6", "Strong Word", "Do a million damage a second.", "fight", "power", 1e6, 4, "heavy"),
 ("power_15", "Stronger Word", "Do 1Qa damage a second. That is fifteen noughts.", "fight", "power", 1e15, 6, "titanp"),

 ("stage_20", "Out of the Meadow", "Reach stage 20.", "road", "best_stage", 20, 2, "run"),
 ("stage_40", "Out of the Woods", "Reach stage 40.", "road", "best_stage", 40, 3, "run"),
 ("stage_60", "Good Boots", "Reach stage 60.", "road", "best_stage", 60, 4, "quickstep"),
 ("stage_80", "Colder Than It Looked", "Reach stage 80.", "road", "best_stage", 80, 5, "quickstep"),
 ("stage_100", "End of the Road", "Reach stage 100.", "road", "best_stage", 100, 6, "quickt"),
 ("crown_1", "There Is Another Road", "Finish a world.", "road", "crowns", 1, 10, "crown"),
 ("crown_2", "Making a Habit of It", "Finish 2 worlds.", "road", "crowns", 2, 10, "crown"),
 ("crown_4", "Running Out of Head", "Finish 4 worlds.", "road", "crowns", 4, 10, "crown"),
 ("crown_8", "King of Elsewhere", "Finish 8 worlds.", "road", "crowns", 8, 12, "ggold"),
 ("ascend_1", "Up, Then Back Down", "Ascend.", "road", "ascensions", 1, 10, "ember"),
 ("ascend_5", "Frequent Traveller", "Ascend 5 times.", "road", "ascensions", 5, 10, "ember"),
 ("ascend_25", "Knows the Way by Heart", "Ascend 25 times.", "road", "ascensions", 25, 12, "e_road"),
 ("spirit_10", "Good Company", "Raise guardians and elders 10 times.", "road", "spirits_raised", 10, 4, "g_fox"),
 ("spirit_500", "The Whole Forest", "Raise guardians and elders 500 times.", "road", "spirits_raised", 500, 8, "g_bear"),
 ("transcend_1", "Lighter Than Before", "Transcend.", "road", "transcensions", 1, 15, "sun"),
 ("transcend_5", "It Is Very Bright Up Here", "Transcend 5 times.", "road", "transcensions", 5, 15, "e_moon"),
 ("met_5", "Making Friends", "Beat 5 kinds of monster.", "road", "kinds_met", 5, 2, "tab_worlds"),
 ("met_20", "Well Travelled", "Beat 20 kinds of monster.", "road", "kinds_met", 20, 5, "tab_worlds"),
 ("met_41", "Knows Everybody", "Beat every kind of monster there is.", "road", "kinds_met", 41, 8, "tab_worlds"),

 ("worn_1", "Better Than Nothing", "Take the free one.", "gear", "gear_worn", 1, 1, "tab_gear"),
 ("worn_8", "Fully Dressed", "Wear something in all eight places.", "gear", "gear_worn", 8, 3, "tab_gear"),
 ("bought_25", "Regular Customer", "Buy 25 pieces of gear.", "gear", "gear_bought", 25, 3, "cheap"),
 ("bought_100", "The Shop Knows His Name", "Buy 100 pieces of gear.", "gear", "gear_bought", 100, 6, "cheap"),
 ("levels_50", "Tinkerer", "Make gear better 50 times.", "gear", "gear_levels", 50, 2, "anvil"),
 ("levels_1000", "Blacksmith's Elbow", "Make gear better 1,000 times.", "gear", "gear_levels", 1000, 5, "anvil"),
 ("top_30", "Sentimental Value", "Get one piece to level 30.", "gear", "gear_top", 30, 3, "anvil"),
 ("top_60", "It Was My Grandfather's", "Get one piece to level 60.", "gear", "gear_top", 60, 6, "anvil"),
 ("gold_6", "Heavy Trousers", "Find a million gold.", "gear", "gold", 1e6, 2, "gold"),
 ("gold_12", "Needs a Cart", "Find a trillion gold.", "gear", "gold", 1e12, 4, "gold2"),
 ("gold_18", "Needs a Bigger Cart", "Find 1Qi gold. That is eighteen noughts.", "gear", "gold", 1e18, 6, "gold2"),
 ("chest_5", "Finders Keepers", "Open 5 treasure chests.", "gear", "treasures", 5, 2, "chest"),
 ("chest_100", "It Was Looking at Me", "Open 100 treasure chests.", "gear", "treasures", 100, 5, "chestg"),

 ("level_10", "Quick Study", "Reach level 10.", "learn", "level", 10, 2, "xp"),
 ("level_40", "Old Hand", "Reach level 40.", "learn", "level", 40, 4, "xp"),
 ("level_100", "Three Figures", "Reach level 100.", "learn", "level", 100, 6, "xp"),
 ("nodes_10", "Star Gazer", "Learn 10 things in the tree.", "learn", "nodes", 10, 2, "tab_tree"),
 ("nodes_50", "Can See a Shape in It", "Learn 50 things in the tree.", "learn", "nodes", 50, 5, "tab_tree"),
 ("nodes_126", "Know-It-All", "Learn 126 things in the tree.", "learn", "nodes", 126, 8, "tab_tree"),
 ("nodes_300", "Cartographer", "Learn 300 things in the tree.", "learn", "nodes", 300, 10, "e_weaver"),
 ("nodes_600", "Runs Out of Sky", "Learn 600 things in the tree.", "learn", "nodes", 600, 12, "mastery"),
 ("mastery_10", "Practice Makes More Practice", "Learn Mastery 10 times.", "learn", "mastery", 10, 6, "mastery"),
 ("skills_4", "Full Pockets", "Know 4 skills.", "learn", "skills_known", 4, 2, "tab_skills"),
 ("skills_10", "Show-Off", "Know every skill.", "learn", "skills_known", 10, 6, "tab_skills"),
 ("used_100", "Noisy Fighter", "Use 100 skills.", "learn", "skills", 100, 2, "warcry"),
 ("used_3000", "Never a Dull Swing", "Use 3,000 skills.", "learn", "skills", 3000, 6, "storm"),

 ("escaped_1", "It Got Away", "Let a boss escape. It happens.", "silly", "bosses_escaped", 1, 1, "btime"),
 ("escaped_25", "We Meet Again", "Let 25 bosses escape.", "silly", "bosses_escaped", 25, 3, "btime"),
 ("slimes_200", "Something on His Shoe", "Beat 200 slimes.", "silly", "kills_slime", 200, 3, "kill"),
 ("penguins_50", "Formal Occasion", "Beat 50 penguin knights. They were very polite.", "silly", "kills_penguin_knight", 50, 3, "kill"),
 ("stump_5", "It Was Just Sitting There", "Beat the Old Stump 5 times.", "silly", "kills_old_stump", 5, 2, "kill"),
 ("look_1", "Vanity", "Buy something purely for its looks.", "silly", "cosmetics_owned", 1, 2, "tab_looks"),
 ("look_10", "Wardrobe Malfunction", "Own 10 looks.", "silly", "cosmetics_owned", 10, 5, "tab_looks"),
 ("saved_8", "For a Rainy Day", "Have 8 skill points and spend none of them.", "silly", "points_saved", 8, 2, "cool"),
 ("time_1", "Just a Minute", "Play for an hour.", "silly", "play_time", 3600, 2, "btime"),
 ("time_20", "What Day Is It", "Play for twenty hours.", "silly", "play_time", 72000, 6, "btime"),
 ("deeds_30", "Proud of Being Proud", "Do 30 deeds.", "silly", "achievements_earned", 30, 5, "tab_deeds"),
]
assert len({d[0] for d in DEEDS}) == len(DEEDS)
with open("data/achievements.json", "w", encoding="utf8", newline="\n") as f:
    f.write('{\n\t"_comment": "Written by tools/design/make_deeds.py. Change it there.",\n\t"categories": ')
    f.write(json.dumps([{"id": a, "name": b} for a, b in KINDS]) + ',\n\t"achievements": [\n')
    f.write(",\n".join("\t\t" + json.dumps({"id": i, "name": n, "desc": w, "category": k, "stat": s, "at": a,
                                             "icon": p, "reward": {"stardust": r}})
                       for i, n, w, k, s, a, r, p in DEEDS))
    f.write("\n\t]\n}\n")
print(len(DEEDS), "deeds,", sum(d[6] for d in DEEDS), "Stardust")
