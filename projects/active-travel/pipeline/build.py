"""Build projects/active-travel/timeline.html from the CSVs in data/.

schemes.csv         one row per scheme, with who approves it
milestones.csv      the eight steps, with a part name where a scheme is built in parts
work.csv            when each part is built, in place or paused
original_dates.csv  the finish date the council first gave
costs.csv           costs as first given, and the year of those prices
price_index.csv     the Treasury's GDP deflator (October 2026), used to put costs into 2026 prices

Run from anywhere:  python3 projects/active-travel/pipeline/build.py
"""
import csv, json
from pathlib import Path

HERE = Path(__file__).resolve().parent
DATA = HERE.parent / "data"
MONTH = "2026-12"   # of the council programme the dates come from


def rows(name):
    with open(DATA / name, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


schemes = rows("schemes.csv")
by_name = {}
for s in schemes:
    s["parts"] = {}
    by_name[s["scheme"]] = s


def lane(row):
    """The scheme itself, or one of its parts, in the order they first appear."""
    return by_name[row.pop("scheme")]["parts"].setdefault(row.pop("part"), {"steps": {}, "work": [], "original": None, "cost": None})


for m in rows("milestones.csv"):
    lane(m)["steps"][int(m.pop("step"))] = m
for w in rows("work.csv"):
    lane(w)["work"].append(w)
for o in rows("original_dates.csv"):
    lane(o)["original"] = o

index = {r["year"]: float(r["gdp_deflator_2025_100"]) for r in rows("price_index.csv")}
for c in rows("costs.csv"):
    assert c["source"], c
    where = by_name[c["scheme"]]["parts"][c["part"]]   # fails on a name that isn't in the other files
    if c["amount"]:
        c["now"] = float(c["amount"]) * index["2026"] / index[c["price_year"]]
    where["cost"] = c

for s in schemes:
    parts = s["parts"]
    for name, p in parts.items():
        where = (s["scheme"], name)
        expected = set(range(1, 9)) if len(parts) == 1 else set(range(1, 6)) if not name else {6, 7, 8}
        assert expected <= set(p["steps"]), where
        for n, m in p["steps"].items():
            assert bool(m["date"]) == (m["status"] in ("happened", "planned", "removed")), (where, n)
            assert m["status"] not in ("happened", "removed") or m["date"][:7] <= MONTH, (where, n)
            assert m["status"] != "planned" or m["date"][:7] >= MONTH, (where, n)
            assert not m["date"] or m["source"], (where, n)
        for w, after in zip(p["work"], p["work"][1:] + [None]):
            assert w["source"] and w["start"] <= (w["end"] or "9"), (where, w)
            assert after is None or w["end"] < after["start"], (where, w)
        building = [w for w in p["work"] if w["kind"] == "build"]
        if building:   # the table and the chart must agree
            assert p["steps"][6]["date"][:7] in (building[0]["start"], building[0]["start"][:4]), where
            last = building[-1]
            assert p["steps"][7]["date"][:7] in (last["end"], last["end"][:4]), where
        assert not p["original"] or p["original"]["source"], where
    s["parts"] = [{"part": name, **p} for name, p in parts.items()]

payload = json.dumps(schemes, ensure_ascii=False).replace("</", "<\\/")
page = (HERE / "template.html").read_text(encoding="utf-8").replace("/*DATA*/[]", payload)
out = HERE.parent / "timeline.html"
out.write_text(page, encoding="utf-8")
print(f"{out.name}: {len(schemes)} schemes, {sum(len(s['parts']) for s in schemes)} lanes, {len(page):,} characters")
