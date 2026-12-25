class_name HeroMoves
extends RefCounted
## Every way he stands, swings and carries on, as numbers.
##
## A POSE is one PackedFloat32Array, COUNT long. Moving is mixing two of them,
## so anything he does can turn into anything else without a jump. HeroBody
## turns a pose into bones.
##
## Metres from the spot he stands on, +X ahead, +Y up, +Z to his right; angles
## are degrees and are never wrapped, so that a blade going from 130 to -110
## goes the long way round, through the monster.

enum {
	## Where his hips are, from where they are when he stands; which way they face.
	HX, HY, HZ, HYAW,
	## His chest: turned to his left, leaning forward, tipped to his right.
	YAW, LEAN, ROLL,
	## His head: nodding forward, turned to his left.
	NOD, LOOK,
	## Hands, from the middle of his shoulders.
	RX, RY, RZ,
	LX, LY, LZ,
	## The weapon: lifted from straight ahead (90 is up, 180 is back over him),
	## turned to his left, and rolled (0 edge down, 90 edge left, 180 edge up).
	WP, WY, WT,
	## Balls of his feet on the ground, and how far up the heel is.
	RFX, RFY, RFZ, RFP,
	LFX, LFY, LFZ, LFP,
	## 1 with both hands on the weapon.
	TWO,
	## All of him turned round, to his left, and off the ground.
	SPIN, LIFT,
	## How much larger the weapon is than it was made, and his hands.
	GROW, FISTS,
	COUNT,
}

const NAMES: Array[String] = [
	"hx", "hy", "hz", "hyaw", "yaw", "lean", "roll", "nod", "look", "rx", "ry", "rz",
	"lx", "ly", "lz", "wp", "wy", "wt", "rfx", "rfy", "rfz", "rfp", "lfx", "lfy", "lfz", "lfp",
	"two", "spin", "lift", "grow", "fists"]

## On his guard: left foot and shoulder forward, weapon up and ahead.
const STANCE := {
	"hx": 0.0, "hy": -0.07, "hz": 0.0, "hyaw": -22.0, "yaw": -26.0, "lean": 11.0, "roll": 0.0,
	"nod": 4.0, "look": 4.0, "rx": 0.16, "ry": -0.26, "rz": 0.42, "lx": 0.30, "ly": -0.25, "lz": -0.14,
	"wp": 62.0, "wy": 10.0, "wt": 0.0, "rfx": -0.20, "rfy": 0.0, "rfz": 0.19, "rfp": 12.0,
	"lfx": 0.33, "lfy": 0.0, "lfz": -0.15, "lfp": 0.0, "two": 0.0, "spin": 0.0, "lift": 0.0,
	"grow": 1.0, "fists": 1.0,
}

# Each swing is wound up, lands, and is followed through. What a key does not
# say is as in STANCE.
const CHOP := 0       ## over his head and down
const BACKHAND := 1   ## flat, from his left to his right
const SWEEP := 2      ## flat, from his right to his left
const UPPERCUT := 3
const SPIN_CUT := 4   ## all the way round
const THRUST := 5
const CUT_LEFT := 6   ## the quick ones, for taps
const CUT_RIGHT := 7
const TITAN := 8
const JAB := 9        ## and the four after it

const SWINGS: Array[Array] = [
	[ # CHOP
		{"hx": -0.06, "hy": -0.02, "yaw": -34.0, "lean": -14.0, "nod": -10.0, "look": 24.0,
			"rx": -0.10, "ry": 0.44, "rz": 0.22, "lx": 0.34, "ly": 0.06, "lz": -0.16,
			"wp": 152.0, "wy": -14.0, "wt": 0.0, "lfx": 0.30, "lfy": 0.12, "lfp": -8.0, "rfp": 4.0},
		{"hx": 0.20, "hy": -0.16, "yaw": 22.0, "lean": 34.0, "nod": 22.0, "look": -14.0,
			"rx": 0.46, "ry": -0.14, "rz": 0.06, "lx": -0.14, "ly": -0.34, "lz": -0.34,
			"wp": -6.0, "wy": 4.0, "wt": 0.0, "lfx": 0.46, "rfp": 34.0, "hyaw": 6.0},
		{"hx": 0.22, "hy": -0.21, "yaw": 34.0, "lean": 42.0, "nod": 24.0, "look": -20.0,
			"rx": 0.34, "ry": -0.38, "rz": -0.12, "lx": -0.22, "ly": -0.30, "lz": -0.36,
			"wp": -44.0, "wy": 22.0, "wt": 0.0, "lfx": 0.46, "rfp": 42.0, "hyaw": 10.0},
	],
	[ # BACKHAND
		{"hx": -0.02, "hy": -0.12, "yaw": 52.0, "lean": 14.0, "nod": 4.0, "look": -38.0, "hyaw": 24.0,
			"rx": 0.16, "ry": -0.16, "rz": -0.36, "lx": 0.10, "ly": -0.30, "lz": -0.34,
			"wp": 10.0, "wy": 132.0, "wt": -90.0},
		{"hx": 0.14, "hy": -0.13, "yaw": -12.0, "lean": 20.0, "nod": 4.0, "look": 10.0, "hyaw": -12.0,
			"rx": 0.50, "ry": -0.10, "rz": 0.14, "lx": -0.18, "ly": -0.24, "lz": -0.40,
			"wp": 2.0, "wy": 4.0, "wt": -90.0, "lfx": 0.42, "rfp": 24.0},
		{"hx": 0.08, "hy": -0.08, "yaw": -52.0, "lean": 8.0, "nod": 0.0, "look": 44.0, "hyaw": -30.0,
			"rx": 0.06, "ry": 0.06, "rz": 0.56, "lx": 0.00, "ly": -0.20, "lz": -0.46,
			"wp": 16.0, "wy": -112.0, "wt": -90.0, "lfx": 0.42, "rfp": 24.0},
	],
	[ # SWEEP
		{"hx": -0.08, "hy": -0.14, "yaw": -58.0, "lean": 10.0, "nod": 2.0, "look": 48.0, "hyaw": -34.0,
			"rx": -0.14, "ry": 0.00, "rz": 0.52, "lx": 0.34, "ly": -0.10, "lz": -0.02,
			"wp": 14.0, "wy": -138.0, "wt": 90.0},
		{"hx": 0.18, "hy": -0.15, "yaw": 18.0, "lean": 24.0, "nod": 8.0, "look": -14.0, "hyaw": 8.0,
			"rx": 0.50, "ry": -0.16, "rz": 0.00, "lx": -0.10, "ly": -0.24, "lz": -0.42,
			"wp": -2.0, "wy": 2.0, "wt": 90.0, "lfx": 0.44, "rfp": 34.0},
		{"hx": 0.14, "hy": -0.13, "yaw": 56.0, "lean": 18.0, "nod": 4.0, "look": -40.0, "hyaw": 26.0,
			"rx": 0.16, "ry": -0.14, "rz": -0.38, "lx": -0.26, "ly": -0.16, "lz": -0.34,
			"wp": 6.0, "wy": 128.0, "wt": 90.0, "lfx": 0.44, "rfp": 38.0},
	],
	[ # UPPERCUT
		{"hx": -0.04, "hy": -0.25, "yaw": -42.0, "lean": 30.0, "nod": -6.0, "look": 30.0, "hyaw": -24.0,
			"rx": -0.10, "ry": -0.40, "rz": 0.40, "lx": 0.36, "ly": -0.16, "lz": -0.10,
			"wp": -126.0, "wy": -10.0, "wt": 180.0, "rfp": 26.0},
		{"hx": 0.16, "hy": -0.05, "yaw": 8.0, "lean": 8.0, "nod": -10.0, "look": -4.0, "hyaw": 4.0,
			"rx": 0.48, "ry": 0.00, "rz": 0.16, "lx": -0.12, "ly": -0.36, "lz": -0.34,
			"wp": 8.0, "wy": 2.0, "wt": 180.0, "lfx": 0.38, "rfp": 36.0},
		{"hx": 0.14, "hy": 0.04, "yaw": 26.0, "lean": -16.0, "nod": -22.0, "look": -10.0, "hyaw": 12.0,
			"rx": 0.16, "ry": 0.46, "rz": 0.16, "lx": -0.20, "ly": -0.40, "lz": -0.34,
			"wp": 124.0, "wy": 10.0, "wt": 180.0, "lfx": 0.30, "lfp": 34.0, "rfp": 48.0, "lift": 0.14},
	],
	[ # SPIN_CUT
		{"hx": -0.04, "hy": -0.18, "yaw": -50.0, "lean": 10.0, "look": 40.0, "hyaw": -30.0,
			"rx": -0.04, "ry": -0.10, "rz": 0.52, "lx": 0.20, "ly": -0.12, "lz": -0.34,
			"wp": 6.0, "wy": -100.0, "wt": 90.0, "rfp": 20.0},
		{"hx": 0.14, "hy": -0.08, "yaw": 10.0, "lean": 12.0, "look": -8.0, "spin": 360.0,
			"rx": 0.48, "ry": -0.08, "rz": 0.16, "lx": -0.30, "ly": -0.06, "lz": -0.42,
			"wp": 0.0, "wy": 0.0, "wt": 90.0, "lfx": 0.26, "lfp": 20.0, "rfp": 34.0, "lift": 0.12},
		{"hx": 0.14, "hy": -0.16, "yaw": 44.0, "lean": 16.0, "look": -34.0, "hyaw": 20.0, "spin": 360.0,
			"rx": 0.16, "ry": -0.16, "rz": -0.36, "lx": -0.28, "ly": -0.10, "lz": -0.36,
			"wp": -4.0, "wy": 120.0, "wt": 90.0, "lfx": 0.42, "rfp": 30.0},
	],
	[ # THRUST
		{"hx": -0.14, "hy": -0.14, "yaw": -62.0, "lean": 6.0, "look": 54.0, "hyaw": -36.0,
			"rx": -0.30, "ry": -0.06, "rz": 0.34, "lx": 0.46, "ly": -0.06, "lz": 0.00,
			"wp": 4.0, "wy": 4.0, "wt": 0.0, "lfx": 0.24, "lfy": 0.06},
		{"hx": 0.32, "hy": -0.24, "yaw": 44.0, "lean": 30.0, "nod": 4.0, "look": -38.0, "hyaw": 14.0,
			"rx": 0.50, "ry": -0.04, "rz": 0.18, "lx": -0.36, "ly": -0.06, "lz": -0.32,
			"wp": 0.0, "wy": 0.0, "wt": 0.0, "lfx": 0.62, "rfp": 40.0},
		{"hx": 0.24, "hy": -0.19, "yaw": 16.0, "lean": 20.0, "look": -10.0,
			"rx": 0.32, "ry": -0.12, "rz": 0.26, "lx": -0.24, "ly": -0.14, "lz": -0.36,
			"wp": 10.0, "wy": -6.0, "wt": 0.0, "lfx": 0.56, "rfp": 32.0},
	],
	[ # CUT_LEFT
		{"yaw": -40.0, "lean": 10.0, "look": 30.0, "rx": 0.10, "ry": 0.18, "rz": 0.46,
			"wp": 48.0, "wy": -92.0, "wt": 52.0},
		{"hx": 0.10, "hy": -0.11, "yaw": 8.0, "lean": 20.0, "look": -4.0, "rx": 0.49, "ry": -0.08, "rz": 0.06,
			"lx": 0.04, "ly": -0.28, "lz": -0.36, "wp": 4.0, "wy": 0.0, "wt": 52.0, "lfx": 0.40, "rfp": 22.0},
		{"hx": 0.10, "hy": -0.12, "yaw": 38.0, "lean": 22.0, "look": -28.0, "rx": 0.24, "ry": -0.26, "rz": -0.30,
			"lx": -0.10, "ly": -0.24, "lz": -0.38, "wp": -26.0, "wy": 92.0, "wt": 52.0, "lfx": 0.40, "rfp": 26.0},
	],
	[ # CUT_RIGHT
		{"yaw": 38.0, "lean": 20.0, "look": -28.0, "rx": 0.24, "ry": -0.26, "rz": -0.30,
			"lx": -0.10, "ly": -0.24, "lz": -0.38, "wp": -26.0, "wy": 92.0, "wt": -128.0},
		{"hx": 0.10, "hy": -0.11, "yaw": -6.0, "lean": 18.0, "look": 4.0, "rx": 0.49, "ry": -0.06, "rz": 0.14,
			"lx": 0.04, "ly": -0.28, "lz": -0.36, "wp": 6.0, "wy": 0.0, "wt": -128.0, "lfx": 0.40, "rfp": 22.0},
		{"hx": 0.08, "hy": -0.09, "yaw": -36.0, "lean": 8.0, "look": 30.0, "rx": 0.14, "ry": 0.16, "rz": 0.48,
			"lx": 0.12, "ly": -0.26, "lz": -0.36, "wp": 48.0, "wy": -88.0, "wt": -128.0, "lfx": 0.38, "rfp": 20.0},
	],
	[ # TITAN: off the ground with it over his head, and down through the road
		{"hx": -0.10, "hy": 0.02, "yaw": -8.0, "lean": -26.0, "nod": -20.0, "look": 4.0, "hyaw": 0.0,
			"rx": -0.16, "ry": 0.50, "rz": 0.08, "two": 1.0, "wp": 168.0, "wy": 0.0, "wt": 0.0,
			"lfx": -0.06, "lfy": 0.18, "lfp": 50.0, "rfx": -0.34, "rfy": 0.26, "rfp": 70.0,
			"lift": 1.35, "grow": 1.75, "fists": 1.25},
		{"hx": 0.26, "hy": -0.34, "yaw": 0.0, "lean": 58.0, "nod": 8.0, "look": 0.0, "hyaw": 0.0,
			"rx": 0.40, "ry": -0.30, "rz": 0.04, "two": 1.0, "wp": -12.0, "wy": 0.0, "wt": 0.0,
			"lfx": 0.50, "lfz": -0.20, "rfx": -0.10, "rfz": 0.24, "rfp": 46.0, "grow": 1.85, "fists": 1.25},
		{"hx": 0.26, "hy": -0.38, "yaw": 0.0, "lean": 64.0, "nod": 2.0, "look": 0.0, "hyaw": 0.0,
			"rx": 0.38, "ry": -0.36, "rz": 0.04, "two": 1.0, "wp": -16.0, "wy": 0.0, "wt": 0.0,
			"lfx": 0.50, "lfz": -0.20, "rfx": -0.10, "rfz": 0.24, "rfp": 50.0, "grow": 1.60, "fists": 1.2},
	],
	[ # JAB
		{"yaw": -20.0, "lean": 18.0, "look": 14.0, "rx": 0.08, "ry": -0.14, "rz": 0.32, "wp": 4.0, "wy": 2.0},
		{"hx": 0.16, "hy": -0.14, "yaw": 22.0, "lean": 26.0, "look": -18.0, "rx": 0.52, "ry": -0.04, "rz": 0.16,
			"wp": 2.0, "wy": 2.0, "lfx": 0.46, "rfp": 34.0},
		{"hx": 0.14, "hy": -0.13, "yaw": -4.0, "lean": 22.0, "look": 4.0, "rx": 0.16, "ry": -0.12, "rz": 0.30,
			"wp": 6.0, "wy": 0.0, "lfx": 0.46, "rfp": 30.0},
	],
]

## What follows what when he swings by himself: each starts about where the one
## before it ends.
const CHAIN: Array[int] = [CHOP, BACKHAND, SWEEP, UPPERCUT, CHOP, BACKHAND, SPIN_CUT, THRUST]

## Where each jab of a flurry is aimed: up, and to the left.
const JABS: Array[Vector2] = [
	Vector2(3.0, 2.0), Vector2(17.0, 15.0), Vector2(-13.0, -14.0), Vector2(10.0, -19.0),
	Vector2(-11.0, 17.0)]

# Things he does apart from hitting, as (seconds, key) in turn.
const SHOUT: Array[Array] = [
	[0.00, {}],
	[0.16, {"hy": -0.18, "lean": 30.0, "nod": 30.0, "rx": 0.22, "ry": -0.30, "rz": 0.22, "lx": 0.22,
		"ly": -0.30, "lz": -0.22, "wp": 40.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0}],
	[0.28, {"hy": 0.03, "hx": 0.04, "lean": -22.0, "nod": -42.0, "rx": -0.12, "ry": 0.16, "rz": 0.58, "lx": -0.12,
		"ly": 0.14, "lz": -0.58, "wp": 76.0, "wy": -40.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "rfp": 0.0}],
	[0.62, {"hy": 0.02, "hx": 0.04, "lean": -25.0, "nod": -46.0, "rx": -0.14, "ry": 0.20, "rz": 0.58, "lx": -0.14,
		"ly": 0.18, "lz": -0.58, "wp": 80.0, "wy": -44.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "rfp": 0.0}],
	[0.82, {}],
]
const BREATHE: Array[Array] = [
	[0.00, {}],
	[0.22, {"hy": -0.14, "lean": 34.0, "nod": 26.0, "rx": 0.14, "ry": -0.44, "rz": 0.26, "lx": 0.14, "ly": -0.44,
		"lz": -0.26, "wp": 30.0, "wy": -20.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0}],
	[0.58, {"hy": 0.05, "lean": -16.0, "nod": -30.0, "rx": -0.10, "ry": -0.02, "rz": 0.56, "lx": -0.10, "ly": -0.02,
		"lz": -0.56, "wp": 48.0, "wy": -70.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "rfp": 28.0, "lfp": 28.0}],
	[0.78, {"hy": -0.04, "lean": 14.0, "nod": 10.0, "rx": 0.20, "ry": -0.40, "rz": 0.36, "lx": 0.20, "ly": -0.40,
		"lz": -0.36, "wp": 30.0, "wy": -20.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0}],
	[0.95, {}],
]
## His left hand winds the last skill back.
const FLICK: Array[Array] = [
	[0.00, {}],
	[0.10, {"yaw": -34.0, "lx": 0.34, "ly": 0.16, "lz": 0.10, "look": 20.0}],
	[0.22, {"yaw": -10.0, "lx": 0.40, "ly": 0.34, "lz": -0.20, "look": 14.0}],
	[0.34, {"yaw": 10.0, "lx": 0.22, "ly": 0.14, "lz": -0.46, "look": 20.0}],
	[0.52, {}],
]
const CHEER: Array[Array] = [
	[0.00, {}],
	[0.12, {"hy": -0.22, "lean": 26.0, "nod": 10.0, "rx": 0.10, "ry": -0.36, "rz": 0.34, "lx": 0.10, "ly": -0.36,
		"lz": -0.34, "wp": 20.0, "wy": -30.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0}],
	[0.34, {"hy": 0.04, "lean": -14.0, "nod": -28.0, "rx": 0.06, "ry": 0.50, "rz": 0.24, "lx": 0.02, "ly": 0.46,
		"lz": -0.30, "wp": 88.0, "wy": 0.0, "wt": -60.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lift": 0.62,
		"lfx": 0.18, "lfy": 0.22, "lfp": 40.0, "rfx": -0.22, "rfy": 0.16, "rfp": 60.0}],
	[0.58, {"hy": -0.14, "lean": 4.0, "nod": -12.0, "rx": 0.06, "ry": 0.50, "rz": 0.24, "lx": 0.16, "ly": 0.10,
		"lz": -0.40, "wp": 92.0, "wy": 0.0, "wt": 30.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0}],
	[0.86, {"hy": -0.02, "lean": -6.0, "nod": -14.0, "rx": 0.06, "ry": 0.50, "rz": 0.24, "lx": 0.16, "ly": 0.04,
		"lz": -0.42, "wp": 90.0, "wy": 0.0, "wt": 30.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0}],
	[1.05, {}],
]
## It got away: thrown back, down on one knee with his head hanging, and up.
const SLUMP: Array[Array] = [
	[0.00, {}],
	[0.14, {"hx": -0.24, "hy": -0.10, "lean": -34.0, "nod": -20.0, "rx": 0.30, "ry": 0.30, "rz": 0.50, "lx": 0.34,
		"ly": 0.26, "lz": -0.46, "wp": 120.0, "wy": -40.0, "yaw": -16.0, "lfx": 0.40, "lfy": 0.14, "lfp": -30.0}],
	[0.34, {"hx": -0.20, "hy": -0.20, "lean": -10.0, "nod": 4.0, "rx": 0.26, "ry": -0.10, "rz": 0.46, "lx": 0.20,
		"ly": -0.10, "lz": -0.46, "wp": 30.0, "wy": -30.0, "yaw": 0.0, "rfx": -0.42}],
	[0.56, {"hx": -0.04, "hy": -0.40, "lean": 40.0, "nod": 52.0, "rx": 0.36, "ry": -0.18, "rz": 0.26, "lx": 0.14,
		"ly": -0.46, "lz": -0.22, "wp": -78.0, "wy": 0.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "rfx": -0.40,
		"rfp": 62.0, "lfx": 0.28}],
	[1.10, {"hx": -0.04, "hy": -0.42, "lean": 44.0, "nod": 60.0, "rx": 0.36, "ry": -0.16, "rz": 0.26, "lx": 0.14,
		"ly": -0.46, "lz": -0.22, "wp": -80.0, "wy": 0.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "rfx": -0.40,
		"rfp": 62.0, "lfx": 0.28}],
	[1.42, {"hy": -0.12, "lean": 16.0, "nod": 2.0}],
	[1.60, {}],
]

## Where PathMoves' swings begin, after his own and the five jabs.
const PATHS_FROM := 14

static var _made: Array[Array] = []
static var _stance := PackedFloat32Array()


static func blank() -> PackedFloat32Array:
	var pose := PackedFloat32Array()
	pose.resize(COUNT)
	return pose


## STANCE with `over` laid on top.
static func key(over: Dictionary) -> PackedFloat32Array:
	var pose := blank()
	for i in COUNT:
		pose[i] = float(over.get(NAMES[i], STANCE[NAMES[i]]))
	return pose


static func stance() -> PackedFloat32Array:
	if _stance.is_empty():
		_stance = key({})
	return _stance


## `which` swing's key: 0 wound up, 1 landing, 2 followed through.
static func swing(which: int, part: int) -> PackedFloat32Array:
	if _made.is_empty():
		for one: Array in SWINGS:
			_made.append([key(one[0]), key(one[1]), key(one[2])])
		for aim: Vector2 in JABS.slice(1):
			var jab: Array = [key(SWINGS[JAB][0]), key(SWINGS[JAB][1]), key(SWINGS[JAB][2])]
			for i in 3:
				var pose: PackedFloat32Array = jab[i]
				pose[WP] = float(SWINGS[JAB][i]["wp"]) + aim.x
				pose[WY] = float(SWINGS[JAB][i]["wy"]) + aim.y
				pose[RY] += aim.x * 0.008
				pose[RZ] -= aim.y * 0.006
				jab[i] = pose
			_made.append(jab)
		_made.append_array(PathMoves.made())
	return _made[which][part]


## `share` of the way from `a` to `b`, into `into`.
static func mix(
	a: PackedFloat32Array, b: PackedFloat32Array, share: float, into: PackedFloat32Array
) -> void:
	for i in COUNT:
		into[i] = a[i] + (b[i] - a[i]) * share


## Where he is, `since` seconds into one of the gestures above.
static func gesture(keys: Array[Array], since: float, into: PackedFloat32Array) -> void:
	var row := 0
	while row < keys.size() - 2 and since >= float(keys[row + 1][0]):
		row += 1
	var share := smoothstep(float(keys[row][0]), float(keys[row + 1][0]), since)
	var a: Dictionary = keys[row][1]
	var b: Dictionary = keys[row + 1][1]
	for i in COUNT:
		var called := NAMES[i]
		var plain: float = STANCE[called]
		into[i] = lerpf(float(a.get(called, plain)), float(b.get(called, plain)), share)


static func length(keys: Array[Array]) -> float:
	return float(keys.back()[0])


# ------------------------------------------------------------------- running

## Metres of road his foot passes over while it is down, and how long a whole
## stride (both feet) is at a speed. Faster is longer, not just quicker.
const SWEEP_LONG := 0.62


static func stride(speed: float) -> float:
	return clampf(1.25 + speed * 0.185, 1.5, 5.6)


## Running. `phase` is how far round his stride he is, 0 to 1; it goes by the
## road he has covered, so that a foot that is down stays where it was put.
static func run(phase: float, speed: float, into: PackedFloat32Array) -> void:
	var fast := smoothstep(4.0, 20.0, speed)
	var down := clampf(SWEEP_LONG / stride(speed), 0.10, 0.5)
	for side in 2:
		var at := fposmod(phase + 0.5 * side, 1.0)
		var x := 0.0
		var up := 0.0
		var heel := 0.0
		if at < down:
			var s := at / down
			x = 0.30 - SWEEP_LONG * s
			heel = lerpf(-12.0, 0.0, smoothstep(0.0, 0.2, s)) + 58.0 * smoothstep(0.45, 1.0, s)
		else:
			# The heel kicks up behind him, the knee comes through, the foot reaches.
			var s := (at - down) / (1.0 - down)
			var out := 0.30 - SWEEP_LONG
			if s < 0.35:
				var k := s / 0.35
				x = out - 0.16 * sin(k * PI * 0.5)
				up = (0.40 + 0.10 * fast) * sin(k * PI * 0.5)
				heel = 58.0 + 46.0 * k
			elif s < 0.72:
				var k := smoothstep(0.0, 1.0, (s - 0.35) / 0.37)
				x = lerpf(out - 0.16, 0.40, k)
				up = lerpf(0.40 + 0.10 * fast, 0.26, k)
				heel = lerpf(104.0, 14.0, k)
			else:
				var k := (s - 0.72) / 0.28
				x = lerpf(0.40, 0.30, k) + 0.10 * sin(k * PI)
				up = 0.26 * (1.0 - k) * (1.0 - k * 0.4)
				heel = lerpf(14.0, -12.0, k)
		var foot := RFX if side == 0 else LFX
		into[foot] = x
		into[foot + 1] = up
		into[foot + 2] = 0.095 if side == 0 else -0.095
		into[foot + 3] = heel
	# Lowest with his weight on a foot, highest between the two.
	var step := fposmod(phase * 2.0, 1.0)
	var lowest := down
	var bob := cos((step - lowest) * TAU)
	var swing := sin(phase * TAU + 0.5)
	into[HX] = 0.02
	into[HY] = -0.055 - bob * lerpf(0.035, 0.050, fast)
	into[HZ] = 0.018 * swing
	into[HYAW] = 12.0 * swing
	into[YAW] = -20.0 * swing - 6.0
	into[LEAN] = lerpf(15.0, 30.0, fast) + bob * 2.5
	into[ROLL] = 4.0 * swing
	into[NOD] = lerpf(2.0, 6.0, fast) - bob * 3.0
	into[LOOK] = 12.0 * swing + 4.0
	# The weapon rides low behind him; the other arm pumps.
	into[RX] = -0.16 + 0.12 * swing
	into[RY] = -0.40 + 0.03 * bob
	into[RZ] = 0.40
	into[LX] = 0.10 - 0.30 * -swing
	into[LY] = -0.30 + 0.10 * maxf(swing, 0.0)
	into[LZ] = -0.30 + 0.08 * maxf(swing, 0.0)
	into[WP] = 164.0 + 5.0 * bob + 8.0 * fast
	into[WY] = 18.0 + 7.0 * swing
	into[WT] = 0.0
	into[TWO] = 0.0
	into[SPIN] = 0.0
	into[LIFT] = maxf(-bob, 0.0) * lerpf(0.05, 0.11, fast)
	into[GROW] = 1.0
	into[FISTS] = 1.0


## Breathing, on his guard.
static func guard(clock: float, into: PackedFloat32Array) -> void:
	var base := stance()
	for i in COUNT:
		into[i] = base[i]
	var breath := sin(clock * 3.4)
	into[HY] += breath * 0.014
	into[HX] += sin(clock * 1.7) * 0.02
	into[RY] += breath * 0.012
	into[LY] += breath * 0.016
	into[WP] += sin(clock * 3.4 - 0.9) * 4.0
	into[LEAN] += breath * 1.4


## For the Looks page: weight on one leg, weapon on his shoulder, chin up.
static func proud(clock: float, into: PackedFloat32Array) -> void:
	var breath := sin(clock * 2.1)
	for i in COUNT:
		into[i] = 0.0
	into[HY] = -0.015 + breath * 0.004
	into[HZ] = 0.03
	into[LEAN] = -4.0 - breath * 1.2
	into[ROLL] = -2.0
	into[NOD] = -6.0 + breath * 1.5
	into[LOOK] = 10.0 * sin(clock * 0.6)
	into[RX] = 0.20
	into[RY] = -0.20 + breath * 0.010
	into[RZ] = 0.46
	into[LX] = 0.10
	into[LY] = -0.40
	into[LZ] = -0.36
	into[WP] = 71.0 + breath
	into[WY] = -70.0
	into[WT] = 10.0
	into[RFX] = 0.10
	into[RFZ] = 0.18
	into[LFX] = 0.18
	into[LFZ] = -0.18
	into[GROW] = 1.0
	into[FISTS] = 1.0
