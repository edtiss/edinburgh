"""Build projects/active-travel/timeline.html from data/schemes.csv, data/milestones.csv
and data/work.csv.

Run from anywhere:  python3 projects/active-travel/pipeline/build.py
"""
import csv, json
from pathlib import Path

HERE = Path(__file__).resolve().parent
DATA = HERE.parent / "data"


def rows(name):
    with open(DATA / name, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


schemes = rows("schemes.csv")
for s in schemes:
    s["steps"] = []
    s["work"] = []
by_name = {s["scheme"]: s for s in schemes}
for m in rows("milestones.csv"):
    by_name[m.pop("scheme")]["steps"].append(m)
for w in rows("work.csv"):
    by_name[w.pop("scheme")]["work"].append(w)

for s in schemes:
    for w, after in zip(s["work"], s["work"][1:] + [None]):
        assert w["source"] and w["start"] <= (w["end"] or "9"), (s["scheme"], w)
        assert after is None or w["end"] < after["start"], (s["scheme"], w)
    building = [w for w in s["work"] if w["kind"] == "build"]
    if building:   # the table and the chart must agree
        assert s["steps"][5]["date"][:7] in (building[0]["start"], building[0]["start"][:4]), s["scheme"]
        assert s["steps"][6]["date"][:7] in (building[-1]["end"], building[-1]["end"][:4]), s["scheme"]
    assert [int(m["step"]) for m in s["steps"]] == list(range(1, 9)), s["scheme"]
    for m in s["steps"]:
        assert bool(m["date"]) == (m["status"] in ("happened", "planned", "removed")), (s["scheme"], m)
        assert m["status"] not in ("happened", "removed") or m["date"][:7] <= "2026-12", (s["scheme"], m)
        assert m["status"] != "planned" or m["date"][:7] >= "2026-12", (s["scheme"], m)
        assert not m["date"] or m["source"], (s["scheme"], m)

payload = json.dumps(schemes, ensure_ascii=False).replace("</", "<\\/")
page = (HERE / "template.html").read_text(encoding="utf-8").replace("/*DATA*/[]", payload)
out = HERE.parent / "timeline.html"
out.write_text(page, encoding="utf-8")
print(f"{out} written: {len(schemes)} schemes, {len(page):,} characters")
