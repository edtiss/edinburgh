# Fewest crossings on foot between the pavements of each street at Picardy Place, read from the crossings in
# OpenStreetMap (projects/picardy/data/picardy_streets.json). One crossing = one separate stretch of road, or one
# tram line between islands. Cycle tracks and side streets are not counted.
import heapq
LINKS = {  # two places people can stand, and the crossings between them
    ("cathedral", "triangle"): 2,   # two carriageways, York Place end of Leith Street
    ("cathedral", "omni"): 2,       # both sides of Leith Street
    ("triangle", "omni"): 1,        # one carriageway
    ("triangle", "tram stop"): 1,   # tram track
    ("tram stop", "north"): 2,      # tram track and road, west end of the stop
    ("north", "north-west"): 1,     # Broughton Street, at the lights (no crossing is mapped here)
    ("north-west", "cathedral"): 3, # road, tram track, road on York Place
    ("north", "omni"): 3,           # road, tram tracks, road at the foot of Leith Walk
}
SIDES = {"Leith Walk": ("north", "omni"), "York Place": ("north-west", "cathedral"),
         "Leith Street": ("cathedral", "omni"), "Broughton Street": ("north", "north-west"), "Tram stop": ("tram stop",)}
def fewest(a, b):
    q, seen = [(0, a)], set()
    while q:
        d, n = heapq.heappop(q)
        if n == b: return d
        if n in seen: continue
        seen.add(n)
        for (x, y), c in LINKS.items():
            if n in (x, y): heapq.heappush(q, (d + c, y if n == x else x))
for s in list(SIDES)[:4]:
    print(s, {t: sorted((fewest(a, b), a, b) for a in SIDES[s] for b in SIDES[t]) for t in SIDES if t != s})
