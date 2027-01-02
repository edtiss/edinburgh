"""Makes maps/roseburn-south.json, the map of the south end. Run from the repository root:
    /usr/bin/python3 projects/roseburn/pipeline/make_south_map.py          (needs networkx, pyproj)

Today's route is OpenStreetMap (maps/powderhall-flows.json). The council's route map (file 37962) was turned into a 5,000-pixel
image and lined up with OpenStreetMap at three junctions, which agree to within about 5 m; points marked px() were read off it.
The bridge follows the council's 2015 drawing: an 80 m ramp, a 95 m span and a 95 m ramp. The artist's impression (file 37906)
is a picture, not a plan, so the two routes through the green space are approximate as far as Roseburn Terrace. Which streets and
crossings each one uses comes from the landscape report (file 37937, figure 2.7).
@edtiss"""
import json, math
import networkx as nx
from pyproj import Transformer

to_m = Transformer.from_crs(4326, 27700, always_xy=True).transform
to_ll = Transformer.from_crs(27700, 4326, always_xy=True).transform
K = 2.377                                                   # pixels to a metre, from the map's scale bar
TIES = [((55.94558, -3.23117), (2630, 2413)), ((55.94337, -3.23158), (2547, 2983)), ((55.9436, -3.23), (2797, 2927))]
off = [(to_m(lo, la)[0] - x / K, to_m(lo, la)[1] + y / K) for (la, lo), (x, y) in TIES]
OX, OY = (sum(o[i] for o in off) / len(off) for i in (0, 1))
def px(*pts):
    out = [to_ll(OX + x / K, OY - y / K) for x, y in pts]
    return [(round(b, 5), round(a, 5)) for a, b in out]
metres = lambda p: sum(math.dist(to_m(a[1], a[0]), to_m(b[1], b[0])) for a, b in zip(p, p[1:]))

G = nx.Graph()
for l in json.load(open("maps/powderhall-flows.json"))["lines"]:
    c = list(zip(l[0][1::2], l[0][::2]))
    for a, b in zip(c, c[1:]):
        if a != b: G.add_edge(a, b, w=math.dist(to_m(a[1], a[0]), to_m(b[1], b[0])), name=l[3])
def osm(*via, avoid=()):
    H = G.copy(); H.remove_edges_from(avoid); out = [via[0]]
    for a, b in zip(via, via[1:]): out += nx.shortest_path(H, a, b, weight="w")[1:]
    return out

START, A8 = (55.94695, -3.23299), (55.94555, -3.232)        # on the path south of Coltbridge; the bridge over Roseburn Terrace
RAMP_TOP, RUSSELL = (55.94361, -3.22938), (55.94368, -3.22994)
SAUCHIE, JOIN = (55.94271, -3.22881), (55.94154, -3.22672)  # foot of the long ramp; where it meets the bridge over the Mid Calder line
PATH_A8 = (55.94562, -3.23207)
stairs = [(55.94192, -3.22841), (55.94195, -3.22821), (55.94199, -3.22797), (55.94202, -3.22787), (55.9421, -3.22772)]
STEPS = list(zip(stairs, stairs[1:]))                       # the stairs that cut across the long ramp
over = osm(START, PATH_A8)
under = osm(RUSSELL, SAUCHIE)
longramp = osm(SAUCHIE, JOIN, avoid=STEPS)
free, street = "free", "street"
s = lambda kind, text, pts, new=False: dict(kind=kind, text=text, pts=pts, m=round(metres(pts)), new=new)
CORNER = (55.94522, -3.23366)                               # Russell Road at Roseburn Terrace
green = px((2325, 2100), (2338, 2200), (2322, 2300), (2292, 2385))
balb = [(x, y) for x, y in px((2640, 2497), (2667, 2563), (2787, 2717), (2833, 2770), (2911, 2851))]
west = lambda x, y: (2050 + 0.75 * x, 1950 + 0.75 * y)     # read off another enlargement
ccwel = px((2322, 2300), (2345, 2397), west(590, 594), west(752, 594))
n_ab, s_ab = (2868, 2953), (2976, 3151)
routes = [
    dict(key="today", name="Today", steps=[
        s(free, "Over Roseburn Terrace on the old railway bridge, and along the embankment", over + osm(PATH_A8, RAMP_TOP)[1:]),
        s(free, "Down a zigzag ramp to Russell Road", osm(RAMP_TOP, RUSSELL)),
        s(street, "Along Russell Road, under the tram and railway lines", under),
        s(free, "Up the long ramp to the Roseburn link", longramp)]),
    dict(key="ground", name="Council: street level", steps=[
        s(free, "Off the path and down through a new green space", [START] + green[:3], True),
        s(street, "Along Roseburn Terrace on the CCWEL cycle route", ccwel),
        s(street, "Across Roseburn Terrace, the A8", [ccwel[-1]] + px(west(770, 628))),
        s(street, "Along Balbirnie Place", px(west(770, 628)) + balb),
        s(free, "Back through a new underpass beneath the tram", px((2911, 2851), (2820, 2930)), True),
        s(street, "Along Russell Road, under the tram and railway lines", px((2820, 2930)) + under[3:]),
        s(free, "Up the long ramp to the Roseburn link", longramp)]),
    dict(key="art", name="Council: Russell Road", steps=[
        s(free, "Off the path and down through a new green space", [START] + green, True),
        s(street, "Across Roseburn Terrace, the A8, at street level", [green[-1], CORNER]),
        s(street, "Along Russell Road, under the tram and railway lines", osm(CORNER, (55.9436, -3.23), SAUCHIE)),
        s(free, "Up the long ramp to the Roseburn link", longramp)]),
    dict(key="map", name="Council: over the bridge", steps=[
        s(street, "Across the tram tracks at the Roseburn stop", px((2472, 2377), (2503, 2361)), True),
        s(free, "Over Roseburn Terrace on the rebuilt bridge", px((2503, 2361), (2553, 2457), (2608, 2563)), True),
        s(free, "Down a hairpin ramp from the embankment", px((2608, 2563), (2621, 2543), (2627, 2500), (2640, 2497)), True),
        s(street, "Along Balbirnie Place", balb),
        s(free, "Back through a new underpass beneath the tram", px((2911, 2851), (2820, 2930)), True),
        s(street, "Along Russell Road, under the tram and railway lines", px((2820, 2930)) + under[3:]),
        s(free, "Up the long ramp to the Roseburn link", longramp)]),
    dict(key="bridge", name="With a bridge", steps=[
        s(free, "Over Roseburn Terrace on the rebuilt bridge, and along a wider embankment", over + px((2545, 2510), (2575, 2590), (2640, 2675), (2700, 2742), (2756, 2800)), True),
        s(free, "Up a gentle ramp", px((2756, 2800), (2834, 2890), n_ab), True),
        s(free, "Over the tram and railway lines on a new bridge", px(n_ab, s_ab), True),
        s(free, "Down to the Roseburn link", px(s_ab, (3042, 3250), (3111, 3332)) + [JOIN], True)])]
next(r for r in routes if r["key"] == "map")["steps"].insert(0, s(free, "Along the path, beside the tram", [START] + px((2375, 2150), (2400, 2223), (2472, 2377))))
for r in routes:
    r["m"] = sum(x["m"] for x in r["steps"]); r["street"] = sum(x["m"] for x in r["steps"] if x["kind"] == street)
    print(r["key"], r["m"], "m, on streets", r["street"], [x["m"] for x in r["steps"]])
crop = lambda *p: px(*[(2200 + x / 1.5, 2150 + y / 1.5) for x, y in p])       # read off an enlargement of the same image
newtram = crop((215, -220), (290, 0), (325, 90), (440, 320), (540, 520), (600, 625), (700, 760), (810, 885), (950, 1010), (1050, 1110), (1130, 1170), (1210, 1195), (1270, 1197), (1350, 1180))
oldtram = crop((-600, 1390), (0, 1428), (100, 1430), (200, 1422), (290, 1395), (420, 1350), (560, 1300), (650, 1270), (750, 1258), (900, 1263), (1050, 1262), (1120, 1250), (1210, 1222), (1350, 1180), (1650, 1080), (2100, 930))
rail = [crop((300, 1440), (450, 1385), (600, 1330), (750, 1300), (950, 1303), (1080, 1293), (1200, 1250), (1480, 1180), (2100, 975)),
        crop((-600, 1880), (0, 1700), (400, 1575), (700, 1450), (950, 1370), (1200, 1280), (1480, 1200), (2100, 1000)),
        crop((-600, 1960), (0, 1770), (400, 1635), (700, 1520), (1000, 1410), (1300, 1300), (1480, 1235), (2100, 1025)),
        crop((-600, 2010), (0, 1800), (500, 1620), (900, 1475), (1200, 1365), (1480, 1255), (2100, 1050)),
        px((3500, 2980), (3300, 3143), (3240, 3223), (3180, 3343), (3160, 3420), (3130, 3530))]
json.dump(dict(routes=routes, newtram=newtram, oldtram=oldtram, rail=rail, stop=crop((420, 265))[0]), open("maps/roseburn-south.json", "w"), separators=(",", ":"), ensure_ascii=False)
