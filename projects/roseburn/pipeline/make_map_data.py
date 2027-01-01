"""Makes the Roseburn Path page's diversion table and maps/roseburn.json. Run from the repository root:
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

ll = lambda g: [[round(v, 5) for v in reversed(to_ll(*p))] for p in g.coords]
sections = [dict(r, pts=ll(substring(line, float(r["from_m"]), float(r["to_m"])))) for r in csv.DictReader(open(D + "sections.csv"))]
for s in sections:
    for k in ("from_m", "to_m", "tracks"): s[k] = int(s[k])
    s["path_m"] = float(s["path_m"])
bridges = []
for r in csv.DictReader(open(D + "bridges.csv")):
    p = line.interpolate(float(r["along_m"])); lon, lat = to_ll(p.x, p.y)
    bridges.append(dict(name=r["name"], at=[round(lat, 5), round(lon, 5)], existing=float(r["existing_m"]), works=r["council_works"],
                        council=[int(r["council_tracks"]), float(r["council_path_m"])], alternative=[int(r["alt_tracks"]), float(r["alt_path_m"])]))
stops = []
for n, m in (("Roseburn", 400), ("Craigleith", 2000), ("Telford Drive", 2750)):
    p = line.interpolate(m); lon, lat = to_ll(p.x, p.y); stops.append([n, round(lat, 5), round(lon, 5)])
detour = [dict(name=l["name"], m=round(l["m"]), pts=[[p[1], p[0]] for p in l["pts"]]) for r in (south, north) for l in legs(r)]
json.dump(dict(sections=sections, bridges=bridges, stops=stops, detour=detour), open("maps/roseburn.json", "w"), separators=(",", ":"), ensure_ascii=False)

# The picture of Telford Road bridge on the page: the same slice twice, to scale (40 units to a metre)
def slice_svg(rows, full, k=40, ml=14):
    W, out, y0 = full * k + 2 * ml, [], 0
    for head, path_w, tracks, colour in rows:
        y = y0 + 26 + 3.6 * k
        R = lambda x, yy, w, h, f, o="": out.append(f'<rect x="{x:.1f}" y="{yy:.1f}" width="{w:.1f}" height="{h:.1f}" fill="{f}"{o}/>')
        T = lambda x, yy, s, a="middle", w=600: out.append(f'<text x="{x:.1f}" y="{yy:.1f}" text-anchor="{a}" font-size="15" font-weight="{w}" fill="currentColor">{s}</text>')
        T(ml, y0 + 15, head, "start"); R(ml - 6, y0 + 26, 6, 3.6 * k + 8, "var(--ed-other)"); R(ml + full * k, y0 + 26, 6, 3.6 * k + 8, "var(--ed-other)"); R(ml, y, full * k, 8, "var(--ed-other)")
        R(ml, y - 3, path_w * k, 11, colour)
        for f, tall in ((.3, 1.75), (.7, 1.65)):
            cx = ml + path_w * k * f; out.append(f'<circle cx="{cx:.1f}" cy="{y - 3 - tall * k + 6:.1f}" r="6" fill="currentColor"/>'); R(cx - 7, y - 3 - tall * k + 14, 14, tall * k - 14, "currentColor", ' rx="6"')
        R(ml + path_w * k, y - 1.2 * k, 3, 1.2 * k, "currentColor")
        x = ml + full * k - (tracks * 2.95 + (tracks - 1) * .155) * k - 4
        for i in range(tracks):
            R(x + i * 3.105 * k + 4, y - 3.4 * k, 2.95 * k - 8, 3.25 * k, "var(--ed-blue-grey)", ' rx="14"'); R(x + i * 3.105 * k + 16, y - 2.9 * k, 2.95 * k - 32, 1.3 * k, "var(--ed-page)", ' rx="6" opacity=".7"')
        T(ml + path_w * k / 2, y + 26, f"{path_w:.1f} m path"); T(ml + full * k - (tracks * 2.95 * k) / 2, y + 26, "two tracks" if tracks == 2 else "one track")
        y0 = y + 48
    return f'<svg viewBox="0 0 {W:.0f} {y0 - 12:.0f}" xmlns="http://www.w3.org/2000/svg" style="display:block;width:100%;max-width:520px;height:auto;margin:0 auto;font-family:inherit" aria-hidden="true">' + "".join(out) + "</svg>"
tb = next(b for b in bridges if b["name"].startswith("Telford"))
open(D + "telford.svg", "w").write(slice_svg([("The council's design", tb["council"][1], 2, "var(--ed-harm)"), ("With one track", tb["alternative"][1], 1, "var(--ed-s1)")], tb["existing"]) + "\n")
