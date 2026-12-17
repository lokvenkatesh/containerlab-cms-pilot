#!/usr/bin/env python3
"""Fixed H->4l validation cutflow for the pilot: same input -> identical output, every run.

Usage: python cutflow.py ZZTo4L.root cutflow.json
"""
import sys, json
import numpy as np
import uproot

t = uproot.open(sys.argv[1])["h4lTree"]
a = t.arrays(["mZ1", "mZ2", "m4l", "finalState"], library="np")
mZ1, mZ2, m4l, fs = a["mZ1"], a["mZ2"], a["m4l"], a["finalState"]

c = np.ones(len(m4l), bool); steps = [("All events", c)]
c = c & (mZ1 > 40) & (mZ1 < 120);  steps.append(("40 < mZ1 < 120 GeV", c))
c = c & (mZ2 > 12) & (mZ2 < 120);  steps.append(("12 < mZ2 < 120 GeV", c))
c = c & (m4l > 70);                steps.append(("m4l > 70 GeV", c))
c = c & (m4l > 118) & (m4l < 130); steps.append(("118 < m4l < 130 GeV", c))

cut = {name: int(m.sum()) for name, m in steps}
for name, n in cut.items():
    print(f"{n:>10,}  {name}")
fsc = {int(k): int(v) for k, v in zip(*np.unique(fs[c], return_counts=True))}
print("Events in 118 < m4l < 130 GeV by finalState:", fsc)
json.dump({"cutflow": cut, "finalState": fsc}, open(sys.argv[2], "w"), indent=1, sort_keys=True)
