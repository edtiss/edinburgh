"""Build projects/active-travel/timeline.html from data/schemes.csv and data/milestones.csv.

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
by_name = {s["scheme"]: s for s in schemes}
for m in rows("milestones.csv"):
    by_name[m.pop("scheme")]["steps"].append(m)

for s in schemes:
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
