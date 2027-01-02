"""Makes the Roseburn Path page's diversion table, maps/roseburn.json, maps/roseburn-widths.json and
maps/roseburn-diversion.json. Run from the repository root:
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
LINK = (-3.22881, 55.94271)                                                         # the foot of the ramp up to the Roseburn link, on Russell Road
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
south, north = nx.shortest_path(H, LINK, MEET, weight="w"), nx.shortest_path(H, MEET, FERRY, weight=quiet)
alongpath = lambda a, b: length(nx.shortest_path(G, a, b, weight=lambda x, y, d: d["w"] * (1 if is_path(d) else 4)))
stages = [("Roseburn link to Ravelston Dykes", LINK, RAVELSTON, "w"), ("Ravelston Dykes to Craigleith", RAVELSTON, MEET, "w"), ("Craigleith to Ferry Road", MEET, FERRY, quiet)]
rows = [(n, alongpath(a, b), length(nx.shortest_path(H, a, b, weight=w))) for n, a, b, w in stages]
while south[-2] == north[1]: south, north = south[:-1], north[1:]                   # the whole diversion passes the Craigleith entrance without turning in to it
whole = south + north[1:]
rows.append(("Whole path", alongpath(LINK, FERRY), length(whole)))
with open(D + "diversion.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["stage", "path_m", "diversion_m"]); w.writerows([(n, round(a), round(b)) for n, a, b in rows])
for r in rows: print(r)
for r in (whole,): print([(l["name"], round(l["m"])) for l in legs(r)])

# Usable width: Cycling by Design 2026, table 3.9, asks for 0.5 m clear of anything over 0.6 m high. A bridge has the tram
# barrier on one side and a parapet or wall on the other; elsewhere only the barrier is counted.
CLEAR = 0.5
VIEWS = ("council", "changed")
sections = [dict(view=r["view"], a=int(r["from_m"]), b=int(r["to_m"]), tracks=int(r["tracks"]), path=float(r["path_m"]), usable=round(float(r["path_m"]) - CLEAR * int(r["barrier"]), 3), name=r["name"])
            for r in csv.DictReader(open(D + "sections.csv"))]
ONE_TRACK = 3.6                                                                     # what one track takes up on the council's drawing of Craigleith Drive bridge
places = []
for r in csv.DictReader(open(D + "bridges.csv")):
    lost = CLEAR * int(r["edges"]); split = r["changed_separate"] == "1"
    places.append(dict(name=r["name"], short=r["short"], at=int(r["along_m"]), existing=float(r["existing_m"]), edges=int(r["edges"]), works=r["council_works"], change=r["changed_note"], split=split,
                       total={v: float(r[v + "_total_m"]) for v in VIEWS},
                       **{v: [int(r[v + "_tracks"]), float(r[v + "_path_m"]), round(float(r[v + "_path_m"]) - lost, 3)] for v in VIEWS}))
    for v in VIEWS:                                                                # the trams and the path must fit in the width
        t = int(r[v + "_tracks"]); need = float(r[v + "_path_m"]) + (ONE_TRACK if t == 1 else 2 * 2.95 + 0.155 + 0.3)
        assert (split and v == "changed") or need <= float(r[v + "_total_m"]) + 0.005, (v, r["name"], need)
tracks = lambda v: [(s["a"], s["b"], s["tracks"]) for s in sections if s["view"] == v and s["tracks"]]
assert tracks("council") == tracks("changed")                                        # the changes leave the tracks exactly as they are
stops = [["Telford Drive", 2750], ["Craigleith", 2000], ["Roseburn", 408]]
json.dump(dict(sections=sections, places=places, stops=stops), open("maps/roseburn.json", "w"), separators=(",", ":"), ensure_ascii=False)
ll = lambda g: [[round(v, 5) for v in reversed(to_ll(*p))] for p in g.coords]
detour = [dict(name=l["name"], m=round(l["m"]), pts=[[p[1], p[0]] for p in l["pts"]]) for l in legs(whole)]
json.dump(dict(path=ll(line), detour=detour), open("maps/roseburn-diversion.json", "w"), separators=(",", ":"), ensure_ascii=False)
geo = [dict(tracks=s["tracks"], usable=s["usable"], pts=ll(substring(line, s["a"], s["b"]))) for s in sections if s["view"] == "council"]
tb = next(p for p in places if p["name"].startswith("Telford"))
geo.append(dict(tracks=2, usable=tb["council"][2], pts=ll(substring(line, 2340, 2400))))
json.dump(geo, open(D + "council-line.json", "w"), separators=(",", ":"))      # for thumbnail.R

# The before and after map: every bridge, and the stretches between them at their narrowest. index.qmd checks these against its own figures.
bridges = sorted((p for p in places if p["short"] != "Embankment"), key=lambda p: -p["at"])
ends = [("Ferry Road", 3195)] + [(p["short"], p["at"]) for p in bridges] + [("Russell Road", 100)]
narrow = lambda v, a, b: min(s["usable"] for s in sections if s["view"] == v and s["tracks"] and min(s["b"], a) - max(s["a"], b) > 20)
assert line.length > 3150
spans = [dict(name=f"{m} to {n}", pts=ll(substring(line, b, min(a, line.length))), **{v: narrow(v, a, b) for v in VIEWS}) for (m, a), (n, b) in zip(ends, ends[1:])]
json.dump(dict(spans=spans, bridges=[dict(name=p["short"], at=ll(substring(line, p["at"], p["at"] + 1))[0], **{v: p[v][2] for v in VIEWS}) for p in bridges]),
          open("maps/roseburn-widths.json", "w"), separators=(",", ":"), ensure_ascii=False)
