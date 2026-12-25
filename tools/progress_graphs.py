"""Draws what tools/playthrough.gd wrote with log=FILE as one page of graphs.

    python tools/progress_graphs.py OUT.html tapping=A.csv idle=B.csv long=C.csv [paths=D.txt]

D is one line for every path: its name and the minutes its first and second world
took, tapping, and its first without, as `Vampire 63 196 172`.

Needs nothing but Python. A file cut off in the middle of a line is fine.
"""
import csv, html, json, sys

out, *rest = sys.argv[1:]
files = dict(one.split("=", 1) for one in rest)


def read(path):
    rows = []
    for row in csv.DictReader(open(path, encoding="utf8")):
        if None in row.values():
            break
        try:
            rows.append({key: float(value) for key, value in row.items()})
        except ValueError:
            break
    return rows


tap, idle, far = read(files["tapping"]), read(files["idle"]), read(files["long"])
W, H, L, R, T, B = 760, 300, 52, 96, 14, 38


def frame(xs, ys, x_to, y_to, x_name, y_name, x_max, y_max):
    """Grid, ticks and names; gives back the two scales as well."""
    x = lambda v: L + (W - L - R) * v / x_max
    y = lambda v: H - B - (H - T - B) * v / y_max
    parts = []
    for v in ys:
        parts.append(f'<line class="grid" x1="{L}" x2="{W - R}" y1="{y(v):.1f}" y2="{y(v):.1f}"/>'
                     f'<text class="tick" x="{L - 8}" y="{y(v) + 4:.1f}" text-anchor="end">{y_to(v)}</text>')
    for v in xs:
        parts.append(f'<text class="tick" x="{x(v):.1f}" y="{H - B + 18}" text-anchor="middle">{x_to(v)}</text>')
    parts.append(f'<text class="axis" x="{(L + W - R) / 2:.0f}" y="{H - 4}" text-anchor="middle">{x_name}</text>')
    return x, y, "".join(parts)


def line(points, x, y, cls, most=400):
    step = max(1, len(points) // most)
    kept = points[::step] + points[-1:]
    return f'<polyline class="{cls}" points="' + " ".join(f"{x(a):.1f},{y(b):.1f}" for a, b in kept) + '"/>'


def chart(title, words, svg, series, legend=(), unit=""):
    keys = "".join(f'<span><i class="{cls}"></i>{name}</span>' for cls, name in legend)
    data = html.escape(json.dumps({"series": series, "unit": unit}), quote=True)
    return (f'<section><h2>{title}</h2><p>{words}</p>' + (f'<div class="legend">{keys}</div>' if keys else "")
            + f'<div class="plot" data-of="{data}"><svg viewBox="0 0 {W} {H}" role="img" aria-label="{html.escape(title)}">{svg}</svg><div class="tip"></div></div></section>')


def words_of(hours):
    minutes = round(hours * 60)
    return f"{minutes // 60} h {minutes % 60:02d} min" if minutes >= 60 else f"{minutes} min"


# --- 1: stages over hours, tapping and not
def deep(rows):
    return [(r["seconds"] / 3600, (r["world"] - 1) * 100 + r["best"]) for r in rows]


def ends(rows):
    """Hours at which each world was done."""
    found, last = [], 1
    for r in rows:
        if r["world"] > last:
            found.append(r["seconds"] / 3600)
            last = r["world"]
    return found + [rows[-1]["seconds"] / 3600]


a, b = deep(tap), deep(idle)
longest = max(a[-1][0], b[-1][0])
x, y, svg = frame(range(0, int(longest) + 2, 1), (0, 100, 200, 300), lambda v: v, lambda v: v, "hours played", "stage", int(longest) + 1, 300)
svg += line(a, x, y, "s1") + line(b, x, y, "s2")
svg += f'<text class="name" x="{x(a[-1][0]) + 8:.0f}" y="{y(a[-1][1]) + 4:.0f}">tapping</text><text class="name" x="{x(b[-1][0]) + 8:.0f}" y="{y(b[-1][1]) + 4:.0f}">not tapping</text>'
thin = lambda pts: [[round(p, 3), q] for p, q in pts[::max(1, len(pts) // 240)]]
one = chart("How far he comes in the first hours", "Stage 100 is the end of the first world, 200 of the second, 300 of the third.", svg,
            [["tapping", "s1", thin(a)], ["not tapping", "s2", thin(b)]], (("s1", "tapping four times a second, with skills"), ("s2", "never touching it")), "stage")

# --- 2: minutes for every ten stages
bins, start, at = [], 0.0, 0
for hours, depth in a:
    while depth > (at + 1) * 10 and at < 29:
        bins.append((hours - start) * 60)
        start, at = hours, at + 1
bins.append((a[-1][0] - start) * 60)
top = (int(max(bins)) // 20 + 1) * 20
x, y, svg = frame((), range(0, top + 1, 20), None, lambda v: v, "", "minutes", 30, top)
wide = (W - L - R) / 30
for i, took in enumerate(bins):
    left, up = x(i) + 1, y(took)
    svg += (f'<path class="bar" d="M{left:.1f} {H - B}V{min(up + 3, H - B):.1f}Q{left:.1f} {up:.1f} {left + 3:.1f} {up:.1f}H{left + wide - 5:.1f}Q{left + wide - 2:.1f} {up:.1f} {left + wide - 2:.1f} {min(up + 3, H - B):.1f}V{H - B}Z">'
            f'<title>World {i // 10 + 1}, stages {i % 10 * 10 + 1}-{i % 10 * 10 + 10}: {took:.0f} minutes</title></path>')
    if i % 10 == 9:
        svg += f'<text class="value" x="{left + wide / 2:.1f}" y="{up - 6:.1f}" text-anchor="middle">{took:.0f}</text>'
for w in range(3):
    svg += f'<text class="tick" x="{x(w * 10 + 5):.0f}" y="{H - B + 18}" text-anchor="middle">World {w + 1}, stages 1 to 100</text>'
two = chart("Where it gets hard", "Minutes for every ten stages, while tapping. The last ten of a world always take longest; then a new world starts easy.", svg, [])

# --- 3: damage, on a scale of powers
pa = [(r["seconds"] / 3600, r["log10_dps"]) for r in tap]
pb = [(r["seconds"] / 3600, r["log10_dps"]) for r in idle]
short = {0: "1", 3: "1 K", 6: "1 M", 9: "1 B", 12: "1 T", 15: "1 Qa"}
high = 15
x, y, svg = frame(range(0, int(longest) + 2, 1), range(0, high + 1, 3), lambda v: v, lambda v: short[v], "hours played", "", int(longest) + 1, high)
svg += line(pa, x, y, "s1") + line(pb, x, y, "s2")
svg += f'<text class="name" x="{x(pa[-1][0]) + 8:.0f}" y="{y(pa[-1][1]) + 4:.0f}">tapping</text><text class="name" x="{x(pb[-1][0]) + 8:.0f}" y="{y(pb[-1][1]) + 4:.0f}">not tapping</text>'
three = chart("How strong he gets", "Damage a second. Every line up is a thousand times more. The drops are new worlds, where he starts with new gear.", svg,
              [["tapping", "s1", [[p, round(q, 2)] for p, q in thin(pa)]], ["not tapping", "s2", [[p, round(q, 2)] for p, q in thin(pb)]]],
              (("s1", "tapping four times a second, with skills"), ("s2", "never touching it")), "power")

# --- 4: days of ascending
now, most, hi, over = [], [], 0.0, []
last = 0
for r in far:
    hours = r["seconds"] / 3600
    hi = max(hi, r["depth"])
    now.append((hours, r["depth"]))
    most.append((hours, hi))
    if r["transcensions"] > last:
        over.append(hours)
        last = r["transcensions"]
last_hour = int(far[-1]["seconds"] / 3600)
top = (int(hi) // 500 + 1) * 500
x, y, svg = frame(range(0, last_hour + 1, 5), range(0, top + 1, 500), lambda v: v, lambda v: f"{v:,}", "hours played", "stage", last_hour, top)
svg += line(now, x, y, "faint", 1400) + line(most, x, y, "s1")
for hours in over:
    svg += f'<line class="mark" x1="{x(hours):.1f}" x2="{x(hours):.1f}" y1="{T}" y2="{H - B}"/>'
svg += f'<text class="name" x="{x(most[-1][0]) + 8:.0f}" y="{y(hi) + 4:.0f}">furthest</text>'
four = chart("The long game", f"He ascends when fifteen minutes bring nothing new: {int(far[-1]['ascensions'])} times in {last_hour} hours, and he transcended {len(over)} times.", svg,
             [["furthest ever", "s1", thin(most)]], (("s1", "furthest he has ever been"), ("faint", "this run"), ("mark", "he transcends")), "stage")

ta, ib = ends(tap), ends(idle)
rows = "".join(f"<tr><td>World {i + 1}</td><td>{words_of(ta[i] - (ta[i - 1] if i else 0))}</td><td>{words_of(ib[i] - (ib[i - 1] if i else 0)) if i < len(ib) else 'not measured'}</td></tr>" for i in range(len(ta)))
marks = [h for h in (1, 2, 5, 10, 20, 30, 40, 50) if h <= last_hour]
later = "".join(f"<tr><td>{h} hour{'s' if h > 1 else ''}</td><td>stage {max(d for t, d in most if t <= h):,.0f}</td></tr>" for h in marks)
table = (f'<section><h2>The numbers</h2><table><tr><th></th><th>Tapping</th><th>Not tapping</th></tr>{rows}</table>'
         f'<table><tr><th>After</th><th>Furthest, with ascending</th></tr>{later}</table></section>')

# --- 5: the five paths next to each other
five = ""
if "paths" in files:
    ways = [(one.rsplit(None, 3)[0], [int(v) for v in one.rsplit(None, 3)[1:]]) for one in open(files["paths"], encoding="utf8") if one.strip()]
    tall, room = 30, 130
    panels = (("World 1, tapping", 0), ("World 2, tapping", 1), ("World 1, not tapping", 2))
    each = (W - room - 20) / 3
    most_ = max(max(v) for _, v in ways)
    parts = []
    for p, (called, k) in enumerate(panels):
        left = room + p * each
        parts.append(f'<text class="tick" x="{left:.0f}" y="16">{called}</text>')
        for i, (name, took) in enumerate(ways):
            top_, long_ = 28 + i * tall, (each - 52) * took[k] / most_
            if p == 0:
                parts.append(f'<text class="name" x="{room - 12}" y="{top_ + 15}" text-anchor="end">{name}</text>')
            parts.append(f'<path class="bar" d="M{left:.1f} {top_}H{left + long_ - 4:.1f}Q{left + long_:.1f} {top_} {left + long_:.1f} {top_ + 4}V{top_ + 16}Q{left + long_:.1f} {top_ + 20} {left + long_ - 4:.1f} {top_ + 20}H{left:.1f}Z"><title>{name}, {called}: {took[k]} minutes</title></path>'
                         f'<text class="value" x="{left + long_ + 6:.1f}" y="{top_ + 15}">{took[k]}</text>')
    low = 28 + len(ways) * tall
    five = ('<section><h2>The five paths</h2><p>Minutes each world takes on every path. They are meant to be equally quick, each in its own way.</p>'
            f'<svg viewBox="0 0 {W} {low}" role="img" aria-label="Minutes for each world on every path">{"".join(parts)}</svg></section>')

open(out, "w", encoding="utf8", newline="\n").write("""<!DOCTYPE html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Stick Slayer: how it progresses</title><style>
:root{color-scheme:dark;--bg:#111;--card:#191919;--ink:#efefef;--dim:#9c9c9c;--grid:#2c2c2c;--s1:#338ced;--s2:#e76624}
body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.45 system-ui,"Segoe UI",sans-serif}main{max-width:820px;margin:auto;padding:24px 16px}
h1{font-size:26px;margin:0 0 4px}h2{font-size:18px;margin:0 0 2px}p{color:var(--dim);margin:0 0 10px;font-size:15px}
section{background:var(--card);border-radius:12px;padding:18px;margin:16px 0}svg{width:100%;height:auto;display:block}
.grid{stroke:var(--grid)}text{font-size:13px;fill:var(--dim)}.name,.value{fill:var(--ink)}
polyline{fill:none;stroke-width:2;stroke-linejoin:round}.s1{stroke:var(--s1)}.s2{stroke:var(--s2)}.faint{stroke:#5a5a5a;stroke-width:1}.mark{stroke:#9c9c9c;stroke-dasharray:3 4}.bar{fill:var(--s1)}.bar:hover{fill:#84b9f3}
.legend{display:flex;flex-wrap:wrap;gap:4px 18px;font-size:14px;color:var(--dim);margin-bottom:8px}.legend i{display:inline-block;width:16px;height:3px;margin-right:7px;vertical-align:middle;background:var(--s1)}.legend i.s2{background:var(--s2)}.legend i.faint{background:#5a5a5a}.legend i.mark{background:repeating-linear-gradient(90deg,#9c9c9c 0 3px,transparent 3px 6px)}
.plot{position:relative}.tip{position:absolute;top:0;display:none;background:#262626;border-radius:8px;padding:6px 10px;font-size:13px;pointer-events:none;white-space:nowrap}
table{border-collapse:collapse;margin-top:10px;width:100%;font-variant-numeric:tabular-nums}td,th{text-align:left;padding:6px 8px;border-bottom:1px solid var(--grid);font-size:15px}th{color:var(--dim);font-weight:500}
</style><main><h1>How the game progresses</h1><p>Measured by letting a program play Stick Slayer, not by guessing. It never sleeps and wastes no gold, so a person takes a little longer.</p>
""" + one + five + two + three + four + table + """</main><script>
const L=%d,R=%d,W=%d;const power=v=>{const n=['','K','M','B','T','Qa'];const i=Math.max(0,Math.floor(v/3));return (10**(v-i*3)).toFixed(1)+' '+(n[i]??'e'+i*3)};
document.querySelectorAll('.plot').forEach(p=>{const d=JSON.parse(p.dataset.of);if(!d.series.length)return;const tip=p.querySelector('.tip');
const all=d.series.flatMap(s=>s[2].map(q=>q[0]));const most=%s;
const move=e=>{const b=p.getBoundingClientRect(),px=(e.clientX-b.left)/b.width*W,full=p.parentElement.querySelector('h2').textContent==='The long game'?most[1]:most[0];
const h=(px-L)/(W-L-R)*full;if(h<0||h>full){tip.style.display='none';return}
const text=d.series.filter(s=>h<=s[2][s[2].length-1][0]+.05).map(s=>{let q=s[2][0];for(const o of s[2])if(o[0]<=h)q=o;return s[0]+': '+(d.unit==='power'?power(q[1])+' damage a second':'stage '+q[1])});
tip.innerHTML='<b>'+h.toFixed(1)+' hours</b><br>'+text.join('<br>');tip.style.display=text.length?'block':'none';const x=e.clientX-b.left;tip.style.left=(x>b.width/2?x-tip.offsetWidth-12:x+12)+'px'};
p.addEventListener('pointermove',move);p.addEventListener('pointerdown',move);p.addEventListener('pointerleave',()=>tip.style.display='none')});
</script></html>""" % (L, R, W, json.dumps([int(longest) + 1, last_hour])))
print("tapping", [words_of(h) for h in ta], "idle", [words_of(h) for h in ib], "furthest", hi, "after", last_hour, "h")
