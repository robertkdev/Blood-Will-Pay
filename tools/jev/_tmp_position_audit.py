"""Where does the rig put non-frontline roles? Front rank is row 0 of an 8-wide board."""

import collections
import glob
import json
import os
import re

ROOT = r"E:\CodexStorage\task-artifacts\gamble-battle-jev-run-20260923\runs"
MIN_SEED = 21021
BOARD_COLUMNS = 8

roles = {}
for path in glob.glob("data/units/*.tres"):
    text = open(path, encoding="utf-8", errors="ignore").read()
    unit_id = re.search(r'^id = "([^"]+)"', text, re.M)
    role_list = re.search(r"^roles = (?:Array\[String\]\()?\[([^\]]*)\]", text, re.M)
    if unit_id and role_list:
        found = re.findall(r'"([^"]+)"', role_list.group(1))
        roles[unit_id.group(1)] = found[0] if found else "?"

print("unit roles loaded:", len(roles))
placed = collections.Counter()
in_front = collections.Counter()
rows_seen = collections.Counter()
for run_dir in sorted(glob.glob(os.path.join(ROOT, "jev-*"))):
    name = os.path.basename(run_dir)
    try:
        seed = int(name.split("-seed")[1].split("-")[0])
    except Exception:
        continue
    if seed < MIN_SEED:
        continue
    events = os.path.join(run_dir, "run_events.jsonl")
    if not os.path.exists(events):
        continue
    for line in open(events, encoding="utf-8"):
        line = line.strip()
        if not line:
            continue
        event = json.loads(line)
        if event.get("kind") != "fight_start":
            continue
        units = (event.get("payload") or {}).get("player_units") or []
        if len(units) < 6:
            continue
        for unit in units:
            role = roles.get(str(unit.get("id")), "?")
            row = int(unit.get("tile") or 0) // BOARD_COLUMNS
            placed[role] += 1
            rows_seen[row] += 1
            if row == 0:
                in_front[role] += 1

print()
print("%-12s %7s %9s %7s" % ("role", "placed", "in front", "share"))
for role, count in placed.most_common():
    if count < 40:
        continue
    share = 100.0 * in_front[role] / count
    print("%-12s %7d %9d %6.0f%%" % (role, count, in_front[role], share))
print()
print("bodies by row (0 meets the enemy):", dict(sorted(rows_seen.items())))
