# Writes docs/API.md from the /// comments of the library's scripts. Run it after changing them:
#   python tools/make_api_docs.py
import os, re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
S = os.path.join(ROOT, "source", "GMWater_gml", "scripts")
FILES = ["GMWater", "GMWater_draw", "GMWater_river", "GMWater_2d"]
TITLES = {"GMWater": "The water", "GMWater_draw": "Drawing", "GMWater_river": "Rivers", "GMWater_2d": "Water from the side (2D)"}

out = ["# GMWater API", "",
       "Written by `tools/make_api_docs.py` from the comments in the scripts; edit those, not this file. [The guide](GUIDE.md) shows how they work together.", "",
       "Parameters in [brackets] can be left out. Wrong input never stops the game: the function does nothing, or returns 0, false or undefined.", ""]
count = 0
for name in FILES:
    lines = open(os.path.join(S, name, name + ".gml"), encoding="utf-8").read().splitlines()
    out += ["## " + TITLES[name], ""]
    doc = []
    for line in lines:
        t = line.strip()
        sec = re.match(r"// ---- (.+?) -+$", t)
        if sec:
            out += ["## " + sec.group(1)[0].upper() + sec.group(1)[1:], ""]
            continue
        if t.startswith("///"):
            doc.append(t[3:].strip())
            continue
        if t.startswith("function ") and doc and doc[0].startswith("@func"):
            call = doc[0][5:].strip()
            desc, ret = [], ""
            for d in doc[1:]:
                if d.startswith("@desc"):
                    desc.append(d[5:].strip())
                elif d.startswith("@returns"):
                    m = re.match(r"@returns \{(.+?)\}\s*(.*)", d)
                    if m:
                        ret = ("`" + m.group(1) + "` " + m.group(2)).strip()
                else:
                    desc.append(d)
            out += ["### " + call.split("(")[0], "", "`" + call + "`", ""]
            if desc:
                out += [" ".join(desc), ""]
            if ret:
                out += ["Returns " + ret, ""]
            count += 1
        doc = []
text = re.sub(r"## [^\n]*\n\n(?=## )", "", "\n".join(out))
open(os.path.join(ROOT, "docs", "API.md"), "w", encoding="utf-8", newline="\n").write(text.rstrip() + "\n")
print("docs/API.md:", count, "functions")
