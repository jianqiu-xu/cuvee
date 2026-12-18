"""python3 Tools/build_catalog.py /path/to/open-wine-atlas/web/data
Rebuild the read-only LWIN snapshot. Refresh Atlas-Licenses.txt with the source.
"""
import json
from collections import Counter
import re
import sqlite3
import sys
import unicodedata
from pathlib import Path

source = Path(sys.argv[1])
def load(name):
    return json.loads((source / (name + ".json")).read_text(encoding="utf-8"))

producers, wines = load("producers"), load("wines")
assert producers["date"] == wines["date"] and len(wines["w"]) > 100000
counts = Counter(w[1] for w in wines["w"])
assert [p[3] for p in producers["p"]] == [counts[i] for i in range(len(producers["p"]))]
places = {r[1]: r for r in load("search")}
tree = load("tree")
nodes = tree["nodes"]
parents = {child: key for key, node in nodes.items() for child in node[3]}
parents.update(tree["main"])

def location(key):
    region, appellation = "", ""
    seen = set()
    while key and key not in seen:
        seen.add(key)
        if key in places:
            name, _, _, level = places[key][:4]
            if level in ("appellation", "subzone") and not appellation:
                appellation = name
            if level == "region":
                region = name
        if key in nodes and nodes[key][1] in ("region", "state"):
            region = nodes[key][0]
            break
        key = parents.get(key)
    return region, "" if region == appellation else appellation

def tokens(name):
    folded = unicodedata.normalize("NFD", name.lower().replace("œ", "oe").replace("æ", "ae").replace("ß", "ss"))
    return set(re.findall(r"[a-z0-9]+", "".join(c for c in folded if not unicodedata.combining(c))))

dest = Path(__file__).resolve().parents[1] / "Cuvee/Resources/LWIN.sqlite"
temporary = dest.with_suffix(".building")
temporary.unlink(missing_ok=True)
db = sqlite3.connect(temporary)
db.executescript("""
CREATE TABLE place(id INTEGER PRIMARY KEY, region TEXT, appellation TEXT);
CREATE TABLE producer(id INTEGER PRIMARY KEY, name TEXT);
CREATE TABLE token(word TEXT, producer INTEGER, PRIMARY KEY(word, producer)) WITHOUT ROWID;
CREATE TABLE wine(lwin INTEGER PRIMARY KEY, name TEXT, producer INTEGER, place INTEGER, kind TEXT NOT NULL);
""")
db.executemany("INSERT INTO place VALUES(?,?,?)", ((i, *location(k)) for i,k in enumerate(producers["places"])))
for i, (name, *_) in enumerate(producers["p"]):
    db.execute("INSERT INTO producer VALUES(?,?)", (i, name))
    db.executemany("INSERT INTO token VALUES(?,?)", ((word,i) for word in sorted(tokens(name)) if len(word) >= 3))
db.executemany("INSERT INTO wine VALUES(?,?,?,?,?)", ((int(code),name,p,loc,kind) for name,p,loc,kind,code in wines["w"]))
db.execute("CREATE INDEX byProducer ON wine(producer)")
db.commit()
db.execute("VACUUM")
db.close()
temporary.replace(dest)
print(producers["date"], len(producers["p"]), len(wines["w"]))
