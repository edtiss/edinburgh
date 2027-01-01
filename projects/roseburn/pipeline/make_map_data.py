"""Makes the Roseburn Path page's diversion table, its two drawings, maps/roseburn.json and maps/roseburn-diversion.json. Run from the repository root:
    python3 projects/roseburn/pipeline/make_map_data.py          (needs networkx, pyproj, shapely)

Streets and paths: maps/powderhall-flows.json, the named OpenStreetMap network behind the Powderhall map.
Distances along the path are metres from Russell Road. The council's stops, bridges and single-track limits
(data/bridges.csv, data/sections.csv) were read off its four route maps, lined up with the path to within about 10 m.
@edtiss"""
import csv, json, math, re
import networkx as nx
from pyproj import Transformer
from shapely.geometry import LineString
from shapely.ops import substring

D = "projects/roseburn/data/"
to_m = Transformer.from_crs(4326, 27700, always_xy=True).transform
to_ll = Transformer.from_crs(27700, 4326, always_xy=True).transform
G = nx.Graph()
for l in json.load(open("maps/powderhall-flows.json"))["lines"]:
    c = list(zip(l[0][::2], l[0][1::2]))
    for a, b in zip(c, c[1:]):
        if a != b: G.add_edge(a, b, w=math.dist(to_m(*a), to_m(*b)), name=l[3])

RUSSELL, FERRY, MEET = (-3.22994, 55.94368), (-3.23917, 55.96891), (-3.24491, 55.95807)   # MEET: the Blackhall Path junction
RAVELSTON = (-3.23879, 55.95257)
is_path = lambda d: bool(re.match("Roseburn Path|Telford Path", d["name"]))
length = lambda r: sum(G[a][b]["w"] for a, b in zip(r, r[1:]))
path = nx.shortest_path(G, RUSSELL, (-3.23953, 55.96805), weight=lambda a, b, d: d["w"] * (1 if is_path(d) else 3))
line = LineString([to_m(*p) for p in path]); print("path", round(line.length), "m")

# The diversion: everything but the path itself. South of Craigleith the shortest way, which follows the railway and uses
# two short links between streets; north of it, named streets are preferred and main roads avoided.
H = G.copy()
H.remove_edges_from([(a, b) for a, b, d in G.edges(data=True) if is_path(d)])
BUSY = "Queensferry Road|Telford Road|Ferry Road$|Crewe Road"
quiet = lambda a, b, d: d["w"] * (3 if d["name"] == "" else 1.5 if re.search(BUSY, d["name"]) else 1)
def legs(r):
    out = []
    for a, b in zip(r, r[1:]):
        n = G[a][b]["name"] or "Path or link"
        if out and out[-1]["name"] == n: out[-1]["m"] += G[a][b]["w"]; out[-1]["pts"].append(b)
        else: out.append({"name": n, "m": G[a][b]["w"], "pts": [a, b]})
    return [l for l in out]
south, north = nx.shortest_path(H, RUSSELL, MEET, weight="w"), nx.shortest_path(H, MEET, FERRY, weight=quiet)
alongpath = lambda a, b: length(nx.shortest_path(G, a, b, weight=lambda x, y, d: d["w"] * (1 if is_path(d) else 4)))
stages = [("Russell Road to Ravelston Dykes", RUSSELL, RAVELSTON, "w"), ("Ravelston Dykes to Craigleith", RAVELSTON, MEET, "w"), ("Craigleith to Ferry Road", MEET, FERRY, quiet)]
rows = [(n, alongpath(a, b), length(nx.shortest_path(H, a, b, weight=w))) for n, a, b, w in stages]
rows.append(("Whole path", alongpath(RUSSELL, FERRY), length(south) + length(north)))
with open(D + "diversion.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["stage", "path_m", "diversion_m"]); w.writerows([(n, round(a), round(b)) for n, a, b in rows])
for r in rows: print(r)
for r in (south, north): print([(l["name"], round(l["m"])) for l in legs(r)])

# Usable width: Cycling by Design 2026, table 3.9, asks for 0.5 m clear of anything over 0.6 m high. A bridge has the tram
# barrier on one side and a parapet or wall on the other; elsewhere only the barrier is counted.
CLEAR = 0.5
VIEWS = ("council", "small")
sections = [dict(view=r["view"], a=int(r["from_m"]), b=int(r["to_m"]), tracks=int(r["tracks"]), path=float(r["path_m"]), usable=round(float(r["path_m"]) - CLEAR * int(r["barrier"]), 3), name=r["name"])
            for r in csv.DictReader(open(D + "sections.csv"))]
ONE_TRACK = 3.6                                                                     # what one track takes up on the council's drawing of Craigleith Drive bridge
places = []
for r in csv.DictReader(open(D + "bridges.csv")):
    lost = CLEAR * int(r["edges"]); split = r["small_separate"] == "1"
    places.append(dict(name=r["name"], short=r["short"], at=int(r["along_m"]), existing=float(r["existing_m"]), edges=int(r["edges"]), works=r["council_works"], change=r["small_note"], split=split,
                       total={v: float(r[v + "_total_m"]) for v in VIEWS},
                       **{v: [int(r[v + "_tracks"]), float(r[v + "_path_m"]), round(float(r[v + "_path_m"]) - lost, 3)] for v in VIEWS}))
    for v in VIEWS:                                                                # the trams and the path must fit in the width
        t = int(r[v + "_tracks"]); need = float(r[v + "_path_m"]) + (ONE_TRACK if t == 1 else 2 * 2.95 + 0.155 + 0.3)
        assert (split and v == "small") or need <= float(r[v + "_total_m"]) + 0.005, (v, r["name"], need)
tracks = lambda v: [(s["a"], s["b"], s["tracks"]) for s in sections if s["view"] == v and s["tracks"]]
assert tracks("council") == tracks("small")                                        # the small changes leave the tracks exactly as they are
stops = [["Telford Drive", 2750], ["Craigleith", 2000], ["Roseburn", 408]]
json.dump(dict(sections=sections, places=places, stops=stops), open("maps/roseburn.json", "w"), separators=(",", ":"), ensure_ascii=False)
ll = lambda g: [[round(v, 5) for v in reversed(to_ll(*p))] for p in g.coords]
detour = [dict(name=l["name"], m=round(l["m"]), pts=[[p[1], p[0]] for p in l["pts"]]) for r in (south, north) for l in legs(r)]
json.dump(dict(path=ll(line), detour=detour), open("maps/roseburn-diversion.json", "w"), separators=(",", ":"), ensure_ascii=False)
geo = [dict(tracks=s["tracks"], usable=s["usable"], pts=ll(substring(line, s["a"], s["b"]))) for s in sections if s["view"] == "council"]
tb = next(p for p in places if p["name"].startswith("Telford"))
geo.append(dict(tracks=2, usable=tb["council"][2], pts=ll(substring(line, 2340, 2400))))
json.dump(geo, open(D + "council-line.json", "w"), separators=(",", ":"))      # for thumbnail.R

# The slice on the page: the embankment in the council's design above, widened below, to scale (40 units to a metre)
def slice_svg(rows, k=40, ml=14):
    W, out, y0 = max(r[1] for r in rows) * k + 2 * ml, [], 0
    R = lambda x, yy, w, h, f, o="": out.append(f'<rect x="{x:.1f}" y="{yy:.1f}" width="{w:.1f}" height="{h:.1f}" fill="{f}"{o}/>')
    T = lambda x, yy, s, a="middle", w=600: out.append(f'<text x="{x:.1f}" y="{yy:.1f}" text-anchor="{a}" font-size="15" font-weight="{w}" fill="currentColor">{s}</text>')
    full = max(r[1] for r in rows)
    for head, total, path_w, usable, colour, wall in rows:
        y, x1 = y0 + 26 + 3.6 * k, ml + (full - total) * k
        T(ml, y0 + 15, head, "start"); R(x1, y, total * k, 8, "var(--ed-other)")
        if wall: R(x1, y, 9, 44, "var(--ed-other)")
        R(x1, y - 3, path_w * k, 11, "var(--ed-highlight)"); R(x1, y - 3, usable * k, 11, colour)
        for f, tall in ((.28, 1.75), (.72, 1.65)):
            cx = x1 + usable * k * f; out.append(f'<circle cx="{cx:.1f}" cy="{y - 3 - tall * k + 6:.1f}" r="6" fill="currentColor"/>'); R(cx - 7, y - 3 - tall * k + 14, 14, tall * k - 14, "currentColor", ' rx="6"')
        R(x1 + path_w * k, y - 1.5 * k, 3, 1.5 * k, "currentColor")
        x = ml + full * k - (2 * 2.95 + .155) * k - 4
        for i in range(2):
            R(x + i * 3.105 * k + 4, y - 3.4 * k, 2.95 * k - 8, 3.25 * k, "var(--ed-blue-grey)", ' rx="14"'); R(x + i * 3.105 * k + 16, y - 2.9 * k, 2.95 * k - 32, 1.3 * k, "var(--ed-page)", ' rx="6" opacity=".7"')
        T(x1 + (16 if wall else 0), y + 26, f"{usable:.1f} m usable of {path_w:.1f} m", "start"); T(ml + full * k - 2.95 * k, y + 26, "two tracks")
        y0 = y + 56
    return f'<svg viewBox="0 0 {W:.0f} {y0 - 8:.0f}" xmlns="http://www.w3.org/2000/svg" style="display:block;width:100%;max-width:560px;height:auto;margin:0 auto;font-family:inherit" aria-hidden="true">' + "".join(out) + "</svg>"
eb = next(p for p in places if p["name"].startswith("Embankment"))
open(D + "embankment.svg", "w").write(slice_svg([("The council's design", eb["total"]["council"], eb["council"][1], eb["council"][2], "var(--ed-harm)", False),
                                                 ("With a wider embankment", eb["total"]["small"], eb["small"][1], eb["small"][2], "var(--ed-s1)", True)]) + "\n")

# The way from the path to the Union Canal route, seen from the side. Heights only are in proportion: the council gives about 8 m
# down and up again (Mobility Plan, 2024); its 2015 drawing has an 80 m ramp at 5%, a 95 m bridge and a 90 m ramp at 5%.
def profile_svg(m=9):
    o, top = [], 66
    T = lambda x, y, s, a="middle", w=400: o.append(f'<text x="{x}" y="{y}" text-anchor="{a}" font-size="14" font-weight="{w}" fill="currentColor">{s}</text>')
    for head, bridge in (("Today, and in the council's tram design", False), ("With a bridge", True)):
        T(2, top - 50, head, "start", 600); g = top + 8 * m
        o.append(f'<path d="M0 {top}H84L134 {g}H286L336 {top}H420V{g + 24}H0Z" fill="var(--ed-panel)"/>')
        for x in (152, 168, 218, 234, 250): o.append(f'<rect x="{x}" y="{g + 5}" width="11" height="4" fill="currentColor"/>')
        T(165, g + 21, "Tram"); T(239, g + 21, "Railway")
        if bridge:
            for x, h in ((118, 9), (302, 9)): o.append(f'<rect x="{x - 3}" y="{top - 4 * m}" width="6" height="{h * m}" fill="var(--ed-other)"/>')
        d = f"M0 {top}H58L118 {top - 4 * m}H302L362 {top}H420" if bridge else f"M0 {top}H84L134 {g}H286L336 {top}H420"
        o.append(f'<path d="{d}" fill="none" stroke="{"var(--ed-s1)" if bridge else "var(--ed-harm)"}" stroke-width="5" stroke-linejoin="round"/>')
        T(2, top + 20, "Roseburn", "start"); T(2, top + 36, "Path", "start"); T(418, top + 20, "Canal", "end"); T(418, top + 36, "route", "end")
        if bridge: T(210, top - 4 * m + 19, "4 m up, then down")
        else: T(210, top + 20, "8 m down, then"); T(210, top + 37, "back up")
        top = g + 100
    return f'<svg viewBox="0 0 420 {top - 74}" xmlns="http://www.w3.org/2000/svg" style="display:block;width:100%;max-width:560px;height:auto;margin:0 auto;font-family:inherit" aria-hidden="true">' + "".join(o) + "</svg>"
open(D + "canal-bridge.svg", "w").write(profile_svg() + "\n")
