class_name PathMoves
extends RefCounted
## How those of the five paths stand, run, strike and carry on. The poses are the
## ones HeroMoves is made of, and are numbered on after its own.
##
## Fists and claws have no blade: what they leave in the air goes out from the hand
## that strikes ("hand": "r", "l" or "b" for both), away from the shoulder.

# --- the swings, in the order of KEYS, from HeroMoves.PATHS_FROM on
enum {
	HAY_R, HAY_L, HAMMER, UPPER_R, UPPER_L, SLASH_R, SLASH_L, CROSS, RISE_R, RISE_L, WHIRL,
	POKE_R, POKE_L, POINT, STAFF_LOW, STAFF_BACK, STAFF_OVER, REAP_L, REAP_R, REAP_OVER, REAP_ROUND,
	REAP_ALL, LEAP, FLING, COUNT,
}

## [the hand, how it is wound up, lands and is followed through]. "~" is the one
## before it, turned over.
const KEYS: Array[Array] = [
	["r", # HAY_R: all his weight behind it
		{"hx": -0.14, "hy": -0.08, "yaw": -66.0, "lean": 2.0, "nod": 4.0, "look": 54.0, "hyaw": -38.0,
			"rx": -0.30, "ry": 0.10, "rz": 0.46, "lx": 0.40, "ly": -0.12, "lz": -0.10, "lfx": 0.30},
		{"hx": 0.26, "hy": -0.16, "yaw": 38.0, "lean": 28.0, "nod": 8.0, "look": -30.0, "hyaw": 16.0,
			"rx": 0.53, "ry": -0.06, "rz": 0.10, "lx": -0.20, "ly": -0.20, "lz": -0.40, "lfx": 0.52, "rfp": 40.0},
		{"hx": 0.24, "hy": -0.18, "yaw": 70.0, "lean": 30.0, "nod": 6.0, "look": -50.0, "hyaw": 30.0,
			"rx": 0.30, "ry": -0.18, "rz": -0.32, "lx": -0.28, "ly": -0.18, "lz": -0.36, "lfx": 0.52, "rfp": 46.0}],
	["~"],
	["b", # HAMMER: both fists, down on it from above
		{"hx": -0.10, "hy": 0.02, "yaw": 0.0, "lean": -30.0, "nod": -16.0, "look": 0.0, "hyaw": 0.0,
			"rx": -0.10, "ry": 0.49, "rz": 0.11, "lx": -0.10, "ly": 0.49, "lz": -0.11, "rfp": 14.0, "lfp": 30.0, "lfy": 0.05},
		{"hx": 0.24, "hy": -0.27, "yaw": 0.0, "lean": 48.0, "nod": 10.0, "look": 0.0, "hyaw": 0.0,
			"rx": 0.42, "ry": -0.28, "rz": 0.10, "lx": 0.42, "ly": -0.28, "lz": -0.10, "lfx": 0.50, "rfp": 44.0, "fists": 1.15},
		{"hx": 0.24, "hy": -0.34, "yaw": 0.0, "lean": 56.0, "nod": 6.0, "look": 0.0, "hyaw": 0.0,
			"rx": 0.36, "ry": -0.38, "rz": 0.12, "lx": 0.36, "ly": -0.38, "lz": -0.12, "lfx": 0.50, "rfp": 50.0, "fists": 1.10}],
	["r", # UPPER_R: up from his knees
		{"hx": -0.02, "hy": -0.30, "yaw": -44.0, "lean": 30.0, "nod": -8.0, "look": 34.0, "hyaw": -26.0,
			"rx": -0.06, "ry": -0.48, "rz": 0.34, "lx": 0.32, "ly": -0.08, "lz": -0.16, "rfp": 26.0},
		{"hx": 0.18, "hy": -0.02, "yaw": 20.0, "lean": 4.0, "nod": -14.0, "look": -12.0, "hyaw": 10.0,
			"rx": 0.48, "ry": 0.10, "rz": 0.12, "lx": -0.16, "ly": -0.30, "lz": -0.38, "lfx": 0.40, "rfp": 40.0},
		{"hx": 0.14, "hy": 0.05, "yaw": 34.0, "lean": -16.0, "nod": -26.0, "look": -18.0, "hyaw": 16.0,
			"rx": 0.18, "ry": 0.49, "rz": 0.06, "lx": -0.22, "ly": -0.36, "lz": -0.34, "lfx": 0.32, "lfp": 26.0, "rfp": 50.0,
			"lift": 0.10}],
	["~"],
	["r", # SLASH_R: from over his shoulder, across and down
		{"hx": -0.06, "hy": -0.06, "yaw": -44.0, "lean": 2.0, "nod": 0.0, "look": 36.0, "hyaw": -26.0,
			"rx": -0.06, "ry": 0.38, "rz": 0.44, "lx": 0.24, "ly": -0.26, "lz": -0.24},
		{"hx": 0.20, "hy": -0.17, "yaw": 16.0, "lean": 28.0, "nod": 6.0, "look": -10.0, "hyaw": 6.0,
			"rx": 0.52, "ry": 0.00, "rz": 0.14, "lx": -0.06, "ly": -0.20, "lz": -0.44, "lfx": 0.46, "rfp": 32.0},
		{"hx": 0.20, "hy": -0.20, "yaw": 48.0, "lean": 34.0, "nod": 4.0, "look": -36.0, "hyaw": 20.0,
			"rx": 0.16, "ry": -0.38, "rz": -0.28, "lx": -0.16, "ly": 0.02, "lz": -0.46, "lfx": 0.46, "rfp": 38.0}],
	["~"],
	["b", # CROSS: both arms flung wide, and shut on it
		{"hx": -0.08, "hy": -0.04, "yaw": 0.0, "lean": -14.0, "nod": -10.0, "look": 0.0, "hyaw": 0.0,
			"rx": -0.10, "ry": 0.22, "rz": 0.56, "lx": -0.10, "ly": 0.22, "lz": -0.56},
		{"hx": 0.24, "hy": -0.20, "yaw": 0.0, "lean": 34.0, "nod": 0.0, "look": 0.0, "hyaw": 0.0,
			"rx": 0.50, "ry": -0.06, "rz": 0.12, "lx": 0.50, "ly": -0.10, "lz": -0.12, "lfx": 0.52, "rfp": 42.0},
		{"hx": 0.22, "hy": -0.22, "yaw": 0.0, "lean": 38.0, "nod": -6.0, "look": 0.0, "hyaw": 0.0,
			"rx": 0.22, "ry": -0.28, "rz": -0.26, "lx": 0.26, "ly": -0.24, "lz": 0.26, "lfx": 0.52, "rfp": 46.0}],
	["r", # RISE_R: up off the ground, nails first
		{"hx": 0.02, "hy": -0.32, "yaw": -40.0, "lean": 40.0, "nod": -16.0, "look": 30.0, "hyaw": -22.0,
			"rx": 0.00, "ry": -0.50, "rz": 0.30, "lx": 0.10, "ly": -0.10, "lz": -0.44, "rfp": 34.0},
		{"hx": 0.20, "hy": -0.06, "yaw": 6.0, "lean": 14.0, "nod": -10.0, "look": 0.0, "hyaw": 0.0,
			"rx": 0.51, "ry": 0.02, "rz": 0.22, "lx": -0.12, "ly": -0.24, "lz": -0.44, "lfx": 0.42, "rfp": 40.0},
		{"hx": 0.16, "hy": 0.02, "yaw": 26.0, "lean": -14.0, "nod": -24.0, "look": -10.0, "hyaw": 12.0, "spin": 0.0,
			"rx": 0.10, "ry": 0.48, "rz": 0.36, "lx": -0.24, "ly": -0.30, "lz": -0.40, "lfx": 0.28, "lfp": 40.0, "rfp": 56.0,
			"lift": 0.26}],
	["~"],
	["b", # WHIRL: all the way round with his arms out
		{"hx": -0.02, "hy": -0.18, "yaw": -50.0, "lean": 10.0, "look": 40.0, "hyaw": -30.0,
			"rx": -0.16, "ry": 0.02, "rz": 0.52, "lx": 0.18, "ly": 0.00, "lz": -0.46, "rfp": 20.0},
		{"hx": 0.16, "hy": -0.06, "yaw": 6.0, "lean": 12.0, "look": -4.0, "spin": 360.0,
			"rx": 0.44, "ry": 0.00, "rz": 0.36, "lx": -0.44, "ly": 0.04, "lz": -0.36, "lfx": 0.20, "lfp": 30.0, "rfp": 40.0,
			"lift": 0.18},
		{"hx": 0.16, "hy": -0.16, "yaw": 44.0, "lean": 18.0, "look": -34.0, "hyaw": 20.0, "spin": 360.0,
			"rx": 0.30, "ry": -0.10, "rz": -0.22, "lx": -0.38, "ly": 0.06, "lz": -0.34, "lfx": 0.42, "rfp": 30.0}],
	["r", # POKE_R: the quick ones of a flurry
		{"hx": 0.06, "yaw": -26.0, "lean": 20.0, "look": 20.0, "rx": 0.06, "ry": -0.10, "rz": 0.34, "lx": 0.34, "ly": -0.10, "lz": -0.14},
		{"hx": 0.18, "hy": -0.13, "yaw": 26.0, "lean": 26.0, "look": -20.0, "rx": 0.53, "ry": 0.00, "rz": 0.12,
			"lx": 0.02, "ly": -0.10, "lz": -0.34, "lfx": 0.46, "rfp": 34.0},
		{"hx": 0.16, "hy": -0.13, "yaw": 6.0, "lean": 24.0, "look": -4.0, "rx": 0.24, "ry": -0.10, "rz": 0.28,
			"lx": 0.12, "ly": -0.10, "lz": -0.32, "lfx": 0.46, "rfp": 32.0}],
	["~"],
	["s", # POINT: the head of the staff, held out at it
		{"hx": -0.08, "hy": -0.02, "yaw": -30.0, "lean": -8.0, "nod": -6.0, "look": 26.0, "hyaw": -18.0,
			"rx": 0.00, "ry": 0.10, "rz": 0.40, "lx": 0.26, "ly": 0.02, "lz": -0.30, "wp": 118.0, "wy": -8.0},
		{"hx": 0.20, "hy": -0.13, "yaw": 22.0, "lean": 20.0, "nod": 2.0, "look": -16.0, "hyaw": 8.0,
			"rx": 0.50, "ry": -0.02, "rz": 0.18, "lx": -0.18, "ly": 0.04, "lz": -0.46, "wp": 30.0, "wy": 0.0, "lfx": 0.46, "rfp": 30.0},
		{"hx": 0.18, "hy": -0.13, "yaw": 14.0, "lean": 14.0, "nod": -2.0, "look": -8.0, "hyaw": 4.0,
			"rx": 0.44, "ry": 0.00, "rz": 0.24, "lx": -0.12, "ly": -0.02, "lz": -0.46, "wp": 46.0, "wy": -2.0, "lfx": 0.46, "rfp": 24.0}],
	["s", # STAFF_LOW: flat, from his right
		{"hx": -0.06, "hy": -0.10, "yaw": -54.0, "lean": 8.0, "look": 46.0, "hyaw": -30.0,
			"rx": -0.10, "ry": 0.02, "rz": 0.50, "lx": 0.30, "ly": -0.10, "lz": -0.06, "wp": 34.0, "wy": -110.0, "wt": 90.0},
		{"hx": 0.16, "hy": -0.14, "yaw": 14.0, "lean": 22.0, "nod": 6.0, "look": -10.0, "hyaw": 6.0,
			"rx": 0.50, "ry": -0.12, "rz": 0.06, "lx": -0.12, "ly": -0.16, "lz": -0.42, "wp": 14.0, "wy": 2.0, "wt": 90.0,
			"lfx": 0.44, "rfp": 30.0},
		{"hx": 0.12, "hy": -0.12, "yaw": 46.0, "lean": 14.0, "look": -34.0, "hyaw": 20.0,
			"rx": 0.22, "ry": -0.08, "rz": -0.30, "lx": -0.24, "ly": -0.10, "lz": -0.38, "wp": 30.0, "wy": 92.0, "wt": 90.0,
			"lfx": 0.44, "rfp": 34.0}],
	["s", # STAFF_BACK: and back again
		{"hx": -0.02, "hy": -0.12, "yaw": 46.0, "lean": 14.0, "look": -34.0, "hyaw": 20.0,
			"rx": 0.20, "ry": -0.10, "rz": -0.32, "lx": 0.06, "ly": -0.24, "lz": -0.38, "wp": 24.0, "wy": 104.0, "wt": -90.0},
		{"hx": 0.14, "hy": -0.13, "yaw": -8.0, "lean": 20.0, "look": 8.0, "hyaw": -8.0,
			"rx": 0.50, "ry": -0.06, "rz": 0.16, "lx": -0.16, "ly": -0.20, "lz": -0.42, "wp": 14.0, "wy": 0.0, "wt": -90.0,
			"lfx": 0.42, "rfp": 24.0},
		{"hx": 0.08, "hy": -0.06, "yaw": -44.0, "lean": 4.0, "look": 38.0, "hyaw": -26.0,
			"rx": 0.10, "ry": 0.10, "rz": 0.52, "lx": 0.06, "ly": -0.16, "lz": -0.44, "wp": 44.0, "wy": -80.0, "wt": -90.0,
			"lfx": 0.42, "rfp": 20.0}],
	["s", # STAFF_OVER: with both hands, down on it
		{"hx": -0.08, "hy": 0.02, "yaw": -12.0, "lean": -18.0, "nod": -14.0, "look": 8.0, "hyaw": -6.0,
			"rx": 0.00, "ry": 0.46, "rz": 0.12, "two": 1.0, "wp": 138.0, "wy": -6.0, "lfp": 24.0},
		{"hx": 0.22, "hy": -0.18, "yaw": 8.0, "lean": 36.0, "nod": 12.0, "look": -6.0, "hyaw": 4.0,
			"rx": 0.46, "ry": -0.10, "rz": 0.08, "two": 1.0, "wp": 6.0, "wy": 0.0, "lfx": 0.48, "rfp": 36.0},
		{"hx": 0.22, "hy": -0.22, "yaw": 10.0, "lean": 42.0, "nod": 12.0, "look": -6.0, "hyaw": 4.0,
			"rx": 0.40, "ry": -0.26, "rz": 0.06, "two": 1.0, "wp": -14.0, "wy": 2.0, "lfx": 0.48, "rfp": 42.0}],
	["s", # REAP_L: a mower's stroke, from his right to his left
		{"hx": -0.08, "hy": -0.12, "yaw": -64.0, "lean": 12.0, "nod": 0.0, "look": 54.0, "hyaw": -36.0,
			"rx": -0.10, "ry": -0.10, "rz": 0.48, "two": 1.0, "wp": 10.0, "wy": -132.0, "wt": 78.0},
		{"hx": 0.16, "hy": -0.18, "yaw": 14.0, "lean": 24.0, "nod": 6.0, "look": -10.0, "hyaw": 6.0,
			"rx": 0.46, "ry": -0.16, "rz": 0.08, "two": 1.0, "wp": 0.0, "wy": -8.0, "wt": 78.0, "lfx": 0.48, "rfp": 34.0},
		{"hx": 0.14, "hy": -0.16, "yaw": 62.0, "lean": 18.0, "nod": 4.0, "look": -46.0, "hyaw": 30.0,
			"rx": 0.10, "ry": -0.10, "rz": -0.38, "two": 1.0, "wp": 12.0, "wy": 118.0, "wt": 78.0, "lfx": 0.48, "rfp": 40.0}],
	["s", # REAP_R: turned over, and back
		{"hx": -0.02, "hy": -0.14, "yaw": 60.0, "lean": 16.0, "nod": 4.0, "look": -46.0, "hyaw": 28.0,
			"rx": 0.10, "ry": -0.12, "rz": -0.38, "two": 1.0, "wp": 8.0, "wy": 124.0, "wt": -78.0},
		{"hx": 0.16, "hy": -0.16, "yaw": -10.0, "lean": 22.0, "nod": 4.0, "look": 8.0, "hyaw": -8.0,
			"rx": 0.48, "ry": -0.10, "rz": 0.16, "two": 1.0, "wp": 2.0, "wy": 8.0, "wt": -78.0, "lfx": 0.46, "rfp": 28.0},
		{"hx": 0.08, "hy": -0.10, "yaw": -62.0, "lean": 8.0, "nod": 0.0, "look": 52.0, "hyaw": -36.0,
			"rx": -0.02, "ry": 0.06, "rz": 0.50, "two": 1.0, "wp": 24.0, "wy": -116.0, "wt": -78.0, "lfx": 0.46, "rfp": 24.0}],
	["s", # REAP_OVER: the point of it, down from above
		{"hx": -0.08, "hy": 0.04, "yaw": -14.0, "lean": -24.0, "nod": -16.0, "look": 10.0, "hyaw": -8.0,
			"rx": -0.10, "ry": 0.48, "rz": 0.12, "two": 1.0, "wp": 160.0, "wy": -4.0, "wt": 0.0, "lfp": 30.0, "lfy": 0.06},
		{"hx": 0.22, "hy": -0.22, "yaw": 6.0, "lean": 40.0, "nod": 14.0, "look": -4.0, "hyaw": 4.0,
			"rx": 0.40, "ry": -0.12, "rz": 0.06, "two": 1.0, "wp": 14.0, "wy": 0.0, "wt": 0.0, "lfx": 0.50, "rfp": 40.0},
		{"hx": 0.18, "hy": -0.24, "yaw": 4.0, "lean": 44.0, "nod": 10.0, "look": -2.0, "hyaw": 4.0,
			"rx": 0.22, "ry": -0.28, "rz": 0.08, "two": 1.0, "wp": -8.0, "wy": 0.0, "wt": 0.0, "lfx": 0.50, "rfp": 44.0}],
	["s", # REAP_ROUND: the whole circle
		{"hx": -0.02, "hy": -0.16, "yaw": -54.0, "lean": 10.0, "look": 44.0, "hyaw": -32.0,
			"rx": -0.06, "ry": -0.06, "rz": 0.50, "two": 1.0, "wp": 4.0, "wy": -110.0, "wt": 80.0, "rfp": 20.0},
		{"hx": 0.14, "hy": -0.08, "yaw": 10.0, "lean": 12.0, "look": -8.0, "spin": 360.0,
			"rx": 0.46, "ry": -0.08, "rz": 0.12, "two": 1.0, "wp": 0.0, "wy": 0.0, "wt": 80.0, "lfx": 0.26, "lfp": 24.0, "rfp": 36.0,
			"lift": 0.16},
		{"hx": 0.14, "hy": -0.16, "yaw": 52.0, "lean": 16.0, "look": -40.0, "hyaw": 24.0, "spin": 360.0,
			"rx": 0.12, "ry": -0.10, "rz": -0.36, "two": 1.0, "wp": 6.0, "wy": 112.0, "wt": 80.0, "lfx": 0.42, "rfp": 30.0}],
	["s", # REAP_ALL: the harvest, with a blade half as large again
		{"hx": -0.12, "hy": -0.22, "yaw": -74.0, "lean": 14.0, "nod": 0.0, "look": 62.0, "hyaw": -44.0,
			"rx": -0.18, "ry": 0.04, "rz": 0.46, "two": 1.0, "wp": 26.0, "wy": -170.0, "wt": 76.0, "grow": 1.35},
		{"hx": 0.24, "hy": -0.26, "yaw": 20.0, "lean": 32.0, "nod": 6.0, "look": -14.0, "hyaw": 10.0,
			"rx": 0.48, "ry": -0.12, "rz": 0.06, "two": 1.0, "wp": -2.0, "wy": 0.0, "wt": 76.0, "lfx": 0.58, "rfp": 44.0, "grow": 1.55},
		{"hx": 0.20, "hy": -0.22, "yaw": 74.0, "lean": 20.0, "nod": 0.0, "look": -56.0, "hyaw": 38.0,
			"rx": 0.00, "ry": 0.06, "rz": -0.40, "two": 1.0, "wp": 34.0, "wy": 150.0, "wt": 76.0, "lfx": 0.58, "rfp": 50.0, "grow": 1.45}],
	["b", # LEAP: through the air at it, and on top of it
		{"hx": 0.10, "hy": 0.02, "yaw": 0.0, "lean": 40.0, "nod": -34.0, "look": 0.0, "hyaw": 0.0,
			"rx": 0.30, "ry": 0.34, "rz": 0.34, "lx": 0.30, "ly": 0.34, "lz": -0.34, "lift": 0.9,
			"lfx": -0.30, "lfy": 0.30, "lfp": 80.0, "rfx": -0.42, "rfy": 0.24, "rfp": 90.0},
		{"hx": 0.30, "hy": -0.32, "yaw": 0.0, "lean": 62.0, "nod": -30.0, "look": 0.0, "hyaw": 0.0,
			"rx": 0.40, "ry": -0.30, "rz": 0.22, "lx": 0.40, "ly": -0.30, "lz": -0.22, "lfx": 0.46, "rfx": 0.00, "rfp": 50.0},
		{"hx": 0.24, "hy": -0.34, "yaw": 0.0, "lean": 58.0, "nod": -34.0, "look": 0.0, "hyaw": 0.0,
			"rx": 0.28, "ry": -0.40, "rz": 0.30, "lx": 0.28, "ly": -0.40, "lz": -0.30, "lfx": 0.46, "rfx": 0.00, "rfp": 50.0}],
	["l", # FLING: his empty hand sends them on
		{"yaw": 30.0, "lean": 0.0, "look": -20.0, "rx": 0.10, "ry": -0.10, "rz": 0.44, "wp": 84.0, "wy": -10.0,
			"lx": -0.24, "ly": 0.20, "lz": -0.40},
		{"hx": 0.16, "hy": -0.12, "yaw": -32.0, "lean": 22.0, "look": 26.0, "hyaw": -16.0, "rx": -0.06, "ry": -0.06, "rz": 0.48,
			"wp": 96.0, "wy": -20.0, "lx": 0.52, "ly": 0.06, "lz": -0.06, "lfx": 0.46, "rfp": 26.0},
		{"hx": 0.14, "hy": -0.11, "yaw": -24.0, "lean": 16.0, "look": 20.0, "hyaw": -12.0, "rx": 0.00, "ry": -0.08, "rz": 0.48,
			"wp": 92.0, "wy": -18.0, "lx": 0.46, "ly": 0.12, "lz": -0.14, "lfx": 0.44, "rfp": 22.0}],
]

## What each of them does, and in what order. "" is he himself.
const STYLES: Dictionary = {
	"frankenstein": {"chain": [HAY_R, HAY_L, UPPER_R, HAY_L, HAY_R, UPPER_L], "quick": [HAY_L, HAY_R], "jabs": [POKE_R, POKE_L],
		"titan": HAMMER, "bare": true, "bands": 1},
	"vampire": {"chain": [SLASH_R, SLASH_L, RISE_R, SLASH_L, CROSS, SLASH_R, WHIRL, RISE_L], "quick": [SLASH_R, SLASH_L],
		"jabs": [POKE_R, POKE_L], "titan": CROSS, "bare": true, "bands": 4},
	"werewolf": {"chain": [SLASH_R, SLASH_L, HAMMER, RISE_R, SLASH_L, CROSS], "quick": [SLASH_R, SLASH_L], "jabs": [POKE_R, POKE_L],
		"titan": HAMMER, "bare": true, "bands": 3},
	"necromancer": {"chain": [STAFF_OVER, POINT, STAFF_LOW, STAFF_BACK, POINT], "quick": [STAFF_LOW, STAFF_BACK], "jabs": [POINT, FLING],
		"titan": STAFF_OVER, "bare": false, "bands": 1},
	"reaper": {"chain": [REAP_L, REAP_R, REAP_OVER, REAP_L, REAP_R, REAP_ROUND], "quick": [REAP_L, REAP_R], "jabs": [REAP_L, REAP_R],
		"titan": REAP_OVER, "bare": false, "bands": 1},
}

## The blows that are a path's own (PathArts.KINDS), and what they look like.
const BLOWS: Dictionary = {
	"quake": [HAMMER], "slam": [HAMMER], "claws": [SLASH_R, SLASH_L, SLASH_R, SLASH_L, CROSS], "bats": [CROSS],
	"rend": [SLASH_R, SLASH_L, HAMMER], "pounce": [LEAP], "spear": [POINT], "burst": [FLING], "reap": [REAP_ALL],
}

## How each stands on his guard, over HeroMoves.STANCE.
const STANCES: Dictionary = {
	"frankenstein": {"hy": -0.07, "hyaw": -10.0, "yaw": -12.0, "lean": 17.0, "nod": 2.0, "look": 6.0, "rx": 0.24, "ry": -0.36, "rz": 0.40,
		"lx": 0.28, "ly": -0.32, "lz": -0.36, "rfx": -0.16, "rfz": 0.23, "lfx": 0.28, "lfz": -0.21},
	"vampire": {"hy": -0.03, "hyaw": -26.0, "yaw": -30.0, "lean": 4.0, "nod": 2.0, "look": 14.0, "rx": 0.18, "ry": -0.30, "rz": 0.36,
		"lx": 0.36, "ly": -0.14, "lz": -0.18, "rfx": -0.14, "rfz": 0.13, "lfx": 0.24, "lfz": -0.09},
	"werewolf": {"hy": -0.13, "hyaw": -20.0, "yaw": -22.0, "lean": 26.0, "nod": -12.0, "look": 10.0, "rx": 0.26, "ry": -0.28, "rz": 0.40,
		"lx": 0.36, "ly": -0.24, "lz": -0.28, "rfx": -0.24, "rfz": 0.20, "rfp": 24.0, "lfx": 0.32, "lfz": -0.18},
	"werewolf_beast": {"hy": -0.20, "hyaw": -14.0, "yaw": -14.0, "lean": 42.0, "nod": -34.0, "look": 6.0, "rx": 0.30, "ry": -0.30, "rz": 0.42,
		"lx": 0.40, "ly": -0.24, "lz": -0.36, "rfx": -0.26, "rfz": 0.23, "rfp": 34.0, "lfx": 0.34, "lfz": -0.21, "lfp": 12.0},
	"necromancer": {"hy": -0.04, "hyaw": -16.0, "yaw": -20.0, "lean": 9.0, "nod": 6.0, "look": 8.0, "rx": 0.24, "ry": -0.14, "rz": 0.40,
		"lx": 0.22, "ly": -0.24, "lz": -0.20, "wp": 86.0, "wy": 0.0, "wt": 20.0, "rfx": -0.12, "rfz": 0.14, "lfx": 0.22, "lfz": -0.11},
	"reaper": {"hy": -0.02, "hyaw": -24.0, "yaw": -28.0, "lean": 9.0, "nod": 8.0, "look": 14.0, "rx": 0.20, "ry": -0.16, "rz": 0.34,
		"two": 0.0, "lx": 0.14, "ly": -0.30, "lz": -0.24, "wp": 78.0, "wy": 20.0, "wt": 30.0, "rfx": -0.12, "rfz": 0.12, "rfp": 30.0,
		"lfx": 0.16, "lfz": -0.10, "lfp": 14.0, "lift": 0.10},
}

# Things done apart from hitting. The same shape as HeroMoves.SHOUT.
## Arms up to the sky, and it answers.
const CALL: Array[Array] = [
	[0.00, {}],
	[0.16, {"hy": -0.20, "lean": 30.0, "nod": 20.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "rx": 0.20, "ry": -0.42, "rz": 0.24, "lx": 0.20,
		"ly": -0.42, "lz": -0.24}],
	[0.34, {"hy": 0.03, "lean": -20.0, "nod": -34.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "rx": -0.02, "ry": 0.48, "rz": 0.38, "lx": -0.02,
		"ly": 0.48, "lz": -0.38, "wp": 90.0, "fists": 1.25}],
	[0.70, {"hy": 0.02, "lean": -22.0, "nod": -36.0, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "rx": -0.02, "ry": 0.49, "rz": 0.34, "lx": -0.02,
		"ly": 0.49, "lz": -0.34, "wp": 92.0, "fists": 1.30}],
	[0.92, {}],
]
## Two great hands, clapped before him.
const CLAP: Array[Array] = [
	[0.00, {}],
	[0.14, {"yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lean": -8.0, "rx": 0.10, "ry": 0.06, "rz": 0.54, "lx": 0.10, "ly": 0.06, "lz": -0.54}],
	[0.24, {"hx": 0.16, "hy": -0.12, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lean": 26.0, "rx": 0.48, "ry": -0.04, "rz": 0.09, "lx": 0.48,
		"ly": -0.04, "lz": -0.09, "fists": 1.2, "lfx": 0.46, "rfp": 26.0}],
	[0.44, {"hx": 0.16, "hy": -0.12, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lean": 24.0, "rx": 0.47, "ry": -0.04, "rz": 0.10, "lx": 0.47,
		"ly": -0.04, "lz": -0.10, "fists": 1.2, "lfx": 0.46, "rfp": 26.0}],
	[0.62, {}],
]
## Both fists on his chest, until what is in it starts again.
const POUND: Array[Array] = [
	[0.00, {}],
	[0.12, {"yaw": 10.0, "look": 0.0, "hyaw": 0.0, "lean": -6.0, "nod": -10.0, "rx": 0.10, "ry": 0.02, "rz": 0.50, "lx": 0.20, "ly": -0.20, "lz": -0.06}],
	[0.24, {"yaw": -10.0, "look": 0.0, "hyaw": 0.0, "lean": 4.0, "rx": 0.20, "ry": -0.20, "rz": 0.06, "lx": 0.10, "ly": 0.02, "lz": -0.50}],
	[0.36, {"yaw": 10.0, "look": 0.0, "hyaw": 0.0, "lean": 0.0, "nod": -10.0, "rx": 0.10, "ry": 0.02, "rz": 0.50, "lx": 0.20, "ly": -0.20, "lz": -0.06}],
	[0.48, {"yaw": -10.0, "look": 0.0, "hyaw": 0.0, "lean": 4.0, "rx": 0.20, "ry": -0.20, "rz": 0.06, "lx": 0.10, "ly": 0.02, "lz": -0.50}],
	[0.66, {"hy": 0.02, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lean": -20.0, "nod": -34.0, "rx": -0.08, "ry": 0.16, "rz": 0.56, "lx": -0.08,
		"ly": 0.16, "lz": -0.56, "fists": 1.2}],
	[0.88, {}],
]
## Arms wide, head back: all of it for him.
const DRINK: Array[Array] = [
	[0.00, {}],
	[0.16, {"hy": -0.10, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lean": 26.0, "nod": 24.0, "rx": 0.28, "ry": -0.24, "rz": -0.06, "lx": 0.28,
		"ly": -0.28, "lz": 0.06}],
	[0.36, {"hy": 0.05, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lean": -18.0, "nod": -40.0, "rx": 0.02, "ry": 0.04, "rz": 0.57, "lx": 0.02,
		"ly": 0.04, "lz": -0.57, "rfp": 30.0, "lfp": 30.0, "lift": 0.10}],
	[0.66, {"hy": 0.05, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lean": -20.0, "nod": -42.0, "rx": 0.02, "ry": 0.10, "rz": 0.57, "lx": 0.02,
		"ly": 0.10, "lz": -0.57, "rfp": 34.0, "lfp": 34.0, "lift": 0.22}],
	[0.90, {}],
]
## His cloak round him once, and he is quicker than it.
const CLOAK: Array[Array] = [
	[0.00, {}],
	[0.12, {"hy": -0.12, "lean": 22.0, "nod": 18.0, "yaw": 20.0, "rx": 0.26, "ry": -0.04, "rz": -0.10, "lx": 0.24, "ly": -0.16, "lz": 0.10}],
	[0.42, {"hy": -0.04, "lean": 10.0, "yaw": 0.0, "spin": 360.0, "rx": 0.30, "ry": 0.02, "rz": 0.10, "lx": 0.10, "ly": 0.04, "lz": -0.50, "lift": 0.16}],
	[0.60, {"spin": 360.0}],
]
const HOWL: Array[Array] = [
	[0.00, {}],
	[0.20, {"hy": -0.28, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lean": 48.0, "nod": 26.0, "rx": 0.22, "ry": -0.44, "rz": 0.28, "lx": 0.22,
		"ly": -0.44, "lz": -0.28}],
	[0.42, {"hy": 0.00, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lean": -24.0, "nod": -62.0, "rx": -0.26, "ry": -0.12, "rz": 0.50, "lx": -0.26,
		"ly": -0.12, "lz": -0.50, "rfp": 16.0}],
	[1.00, {"hy": 0.00, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lean": -28.0, "nod": -66.0, "rx": -0.30, "ry": -0.06, "rz": 0.50, "lx": -0.30,
		"ly": -0.06, "lz": -0.50, "rfp": 20.0}],
	[1.22, {}],
]
## Up, he says, with the staff; and up they come.
const RAISE: Array[Array] = [
	[0.00, {}],
	[0.20, {"hy": -0.24, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lean": 38.0, "nod": 20.0, "rx": 0.34, "ry": -0.30, "rz": 0.24, "wp": 60.0, "wy": -6.0,
		"lx": 0.34, "ly": -0.42, "lz": -0.24}],
	[0.55, {"hy": 0.03, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lean": -16.0, "nod": -26.0, "rx": 0.20, "ry": 0.38, "rz": 0.36, "wp": 92.0, "wy": 0.0,
		"lx": 0.20, "ly": 0.40, "lz": -0.36}],
	[0.85, {"hy": 0.03, "yaw": 0.0, "look": 0.0, "hyaw": 0.0, "lean": -18.0, "nod": -28.0, "rx": 0.20, "ry": 0.42, "rz": 0.38, "wp": 92.0, "wy": 0.0,
		"lx": 0.20, "ly": 0.46, "lz": -0.38}],
	[1.08, {}],
]
## The foot of it on the ground, twice, and everyone is listening.
const STAMP: Array[Array] = [
	[0.00, {}],
	[0.12, {"yaw": -8.0, "look": 6.0, "lean": 0.0, "rx": 0.32, "ry": 0.18, "rz": 0.30, "wp": 90.0, "wy": 0.0}],
	[0.22, {"yaw": -4.0, "look": 2.0, "hy": -0.10, "lean": 12.0, "rx": 0.36, "ry": -0.18, "rz": 0.30, "wp": 90.0, "wy": 0.0}],
	[0.36, {"yaw": -8.0, "look": 6.0, "lean": -2.0, "rx": 0.32, "ry": 0.20, "rz": 0.30, "wp": 90.0, "wy": 0.0}],
	[0.48, {"yaw": -4.0, "look": 2.0, "hy": -0.12, "lean": 14.0, "rx": 0.36, "ry": -0.20, "rz": 0.30, "wp": 90.0, "wy": 0.0, "lx": 0.10, "ly": 0.20, "lz": -0.50}],
	[0.80, {"yaw": -4.0, "look": 2.0, "hy": -0.04, "lean": 2.0, "nod": -8.0, "rx": 0.36, "ry": -0.16, "rz": 0.30, "wp": 90.0, "wy": 0.0, "lx": 0.10, "ly": 0.24, "lz": -0.50}],
	[1.00, {}],
]
## Two fingers along the edge, from one end to the other.
const WHET: Array[Array] = [
	[0.00, {}],
	[0.16, {"yaw": -16.0, "look": 10.0, "nod": 10.0, "rx": 0.24, "ry": -0.14, "rz": 0.20, "wp": 28.0, "wy": 40.0, "wt": 90.0, "lx": 0.34, "ly": 0.02, "lz": 0.00}],
	[0.52, {"yaw": 14.0, "look": 4.0, "nod": 8.0, "rx": 0.24, "ry": -0.12, "rz": 0.24, "wp": 36.0, "wy": 44.0, "wt": 90.0, "lx": 0.40, "ly": 0.28, "lz": -0.30}],
	[0.74, {}],
]

static var _index: Dictionary = {}  # gesture of a skill
static var _stances: Dictionary = {}


## What he does when he uses one of them, apart from the blow itself. Empty for none.
static func gesture_of(id: String) -> Array[Array]:
	if _index.is_empty():
		_index = {"bolt": CALL, "jolt": CLAP, "heart": POUND, "feast": DRINK, "mist": CLOAK, "howl": HOWL, "moon": HOWL,
			"raise": RAISE, "rally": STAMP, "souls": WHET, "door": STAMP, "toll": CALL}
	var none: Array[Array] = []
	return _index.get(id, none)


## The same thing done with his other side.
static func turned(key: Dictionary) -> Dictionary:
	var full := HeroMoves.STANCE.duplicate()
	full.merge(key, true)
	var out := full.duplicate()
	for one: String in ["hz", "hyaw", "yaw", "roll", "look"]:
		out[one] = -float(full[one])
	for pair: Array in [["rx", "lx"], ["ry", "ly"], ["rz", "lz"], ["rfy", "lfy"], ["rfp", "lfp"]]:
		out[pair[0]] = full[pair[1]]
		out[pair[1]] = full[pair[0]]
	out["rz"] = -float(full["lz"])
	out["lz"] = -float(full["rz"])
	# His feet change places, but the left one stays the one in front: only the reach does.
	out["rfp"] = full["rfp"]
	out["lfp"] = full["lfp"]
	out["rfy"] = full["rfy"]
	out["lfy"] = full["lfy"]
	return out


## All of them, as HeroMoves wants them: three poses each.
static func made() -> Array[Array]:
	var all: Array[Array] = []
	for i in KEYS.size():
		var from: Array = KEYS[i] if KEYS[i].size() > 1 else KEYS[i - 1]
		var row: Array = []
		for part in 3:
			row.append(HeroMoves.key(from[part + 1] if KEYS[i].size() > 1 else turned(from[part + 1])))
		all.append(row)
	return all


static func hand_of(which: int) -> String:
	if KEYS[which].size() > 1:
		return KEYS[which][0]
	return "l"


# ------------------------------------------------------- standing and running

static func guard(form: String, clock: float, into: PackedFloat32Array) -> void:
	if not _stances.has(form):
		_stances[form] = HeroMoves.key(STANCES[form])
	var base: PackedFloat32Array = _stances[form]
	for i in HeroMoves.COUNT:
		into[i] = base[i]
	var slow := {"frankenstein": 1.9, "vampire": 2.6, "werewolf": 4.4, "werewolf_beast": 5.6, "necromancer": 2.1, "reaper": 1.7}[form] as float
	var breath := sin(clock * slow)
	var deep := 1.9 if form in ["werewolf_beast", "frankenstein"] else 1.0
	into[HeroMoves.HY] += breath * 0.012 * deep
	into[HeroMoves.LEAN] += breath * 1.4 * deep
	into[HeroMoves.RY] += breath * 0.014 * deep
	into[HeroMoves.LY] += sin(clock * slow - 0.5) * 0.016 * deep
	into[HeroMoves.HX] += sin(clock * slow * 0.5) * 0.02
	match form:
		"reaper":  # He does not quite touch the ground.
			into[HeroMoves.LIFT] += 0.05 * sin(clock * 1.7)
			into[HeroMoves.WP] += 2.0 * breath
		"vampire":  # Fingers that cannot keep still.
			into[HeroMoves.RX] += 0.02 * sin(clock * 5.0)
			into[HeroMoves.LZ] += 0.02 * sin(clock * 4.1)
		"necromancer":
			into[HeroMoves.LZ] += 0.05 * sin(clock * 1.6)
			into[HeroMoves.LX] += 0.05 * cos(clock * 1.6)


## Over HeroMoves.run(), whose legs most of them keep.
static func run(form: String, phase: float, speed: float, clock: float, into: PackedFloat32Array) -> void:
	var swing := sin(phase * TAU + 0.5)
	var fast := smoothstep(4.0, 20.0, speed)
	match form:
		"frankenstein":  # A door falling over, again and again, and never landing.
			into[HeroMoves.LEAN] = lerpf(16.0, 28.0, fast)
			into[HeroMoves.ROLL] = 9.0 * swing
			into[HeroMoves.HY] -= 0.02
			_pump(into, swing, 0.34, 0.44, -0.30)
		"vampire":  # Arms behind him, like something folded.
			into[HeroMoves.LEAN] = lerpf(26.0, 44.0, fast)
			into[HeroMoves.NOD] = -16.0
			into[HeroMoves.YAW] *= 0.3
			_place(into, -0.36, -0.10, 0.34, -0.36, -0.10, -0.34)
		"werewolf":
			into[HeroMoves.LEAN] = lerpf(28.0, 44.0, fast)
			into[HeroMoves.NOD] = -20.0
			into[HeroMoves.HY] -= 0.05
			_pump(into, swing, 0.36, 0.36, -0.30)
		"werewolf_beast":
			_gallop(phase, into)
		"necromancer":
			into[HeroMoves.LEAN] = lerpf(14.0, 24.0, fast)
			_place(into, 0.24, -0.12 + 0.05 * absf(swing), 0.38, -0.10 + 0.20 * swing, -0.32, -0.32)
			into[HeroMoves.WP] = 82.0 - 8.0 * swing
			into[HeroMoves.WY] = 0.0
			into[HeroMoves.WT] = 20.0
		"reaper":
			# He does not run. The road goes by under him.
			var sway := sin(clock * 3.1)
			into[HeroMoves.HX] = 0.0
			into[HeroMoves.HY] = -0.04
			into[HeroMoves.HYAW] = -10.0
			into[HeroMoves.YAW] = -14.0
			into[HeroMoves.ROLL] = 3.0 * sway
			into[HeroMoves.LEAN] = lerpf(24.0, 42.0, fast)
			into[HeroMoves.NOD] = -12.0
			into[HeroMoves.LOOK] = 8.0
			into[HeroMoves.LIFT] = 0.24 + 0.05 * sway
			into[HeroMoves.RFX] = -0.34 - 0.04 * sway
			into[HeroMoves.RFY] = 0.08
			into[HeroMoves.RFP] = 74.0
			into[HeroMoves.LFX] = -0.20 + 0.04 * sway
			into[HeroMoves.LFY] = 0.06
			into[HeroMoves.LFP] = 62.0
			_place(into, -0.04, -0.20, 0.42, 0.24, -0.20, -0.30)
			into[HeroMoves.WP] = 146.0 + 3.0 * sway
			into[HeroMoves.WY] = 14.0
			into[HeroMoves.WT] = 0.0


static func _place(into: PackedFloat32Array, rx: float, ry: float, rz: float, lx: float, ly: float, lz: float) -> void:
	into[HeroMoves.RX] = rx
	into[HeroMoves.RY] = ry
	into[HeroMoves.RZ] = rz
	into[HeroMoves.LX] = lx
	into[HeroMoves.LY] = ly
	into[HeroMoves.LZ] = lz


## Both arms, each against the leg on its own side.
static func _pump(into: PackedFloat32Array, swing: float, far: float, out: float, low: float) -> void:
	_place(into, 0.08 - far * swing, low + 0.12 * maxf(-swing, 0.0), out, 0.08 + far * swing, low + 0.12 * maxf(swing, 0.0), -out)


## On all fours: his hands come down together, and his feet after them.
static func _gallop(phase: float, into: PackedFloat32Array) -> void:
	var a := phase * TAU
	var stretch := sin(a)
	into[HeroMoves.HX] = -0.12
	into[HeroMoves.HY] = -0.24 + 0.06 * sin(a + 0.8)
	into[HeroMoves.HYAW] = 0.0
	into[HeroMoves.YAW] = 6.0 * sin(a + 1.0)
	into[HeroMoves.ROLL] = 0.0
	into[HeroMoves.LEAN] = 72.0 - 12.0 * stretch
	into[HeroMoves.NOD] = -46.0 + 8.0 * stretch
	into[HeroMoves.LOOK] = 0.0
	into[HeroMoves.LIFT] = 0.10 * maxf(stretch, 0.0)
	for side in 2:
		var b := a - 0.35 * side
		var hand := HeroMoves.RX if side == 0 else HeroMoves.LX
		into[hand] = 0.12 + 0.38 * sin(b)
		into[hand + 1] = -0.44 + 0.24 * maxf(cos(b), 0.0)
		into[hand + 2] = 0.20 if side == 0 else -0.20
		var foot := HeroMoves.RFX if side == 0 else HeroMoves.LFX
		var c := b + PI * 0.9
		into[foot] = -0.14 + 0.44 * sin(c)
		into[foot + 1] = 0.26 * maxf(cos(c), 0.0)
		into[foot + 2] = 0.13 if side == 0 else -0.13
		into[foot + 3] = 34.0 - 40.0 * sin(c)


## For the Path page and the Looks page: as he would like to be seen.
static func proud(form: String, clock: float, into: PackedFloat32Array) -> void:
	guard(form, clock, into)
	into[HeroMoves.LEAN] *= 0.45
	into[HeroMoves.NOD] *= 0.4
	into[HeroMoves.HYAW] *= 0.5
	into[HeroMoves.YAW] *= 0.5
	into[HeroMoves.HY] = -0.02
