"""Cost tiers the enemy and the player field at boss stages, current era."""

import collections
import glob
import json
import os
import re

ROOT = r"E:\CodexStorage\task-artifacts\gamble-battle-jev-run-20260923\runs"
MIN_SEED = 21021

cost = {}
for path in glob.glob("data/units/*.tres"):
    text = open(path, encoding="utf-8", errors="ignore").read()
    unit_id = re.search(r'^id = "([^"]+)"', text, re.M)
    unit_cost = re.search(r"^cost = (\d+)", text, re.M)
    if unit_id and unit_cost:
        cost[unit_id.group(1)] = int(unit_cost.group(1))

enemy = collections.Counter()
player = collections.Counter()
gap = collections.Counter()
fights = 0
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
        payload = event.get("payload") or {}
        if str(payload.get("encounter_kind")) != "BOSS":
            continue
        enemy_costs = [cost.get(str(u.get("id")), 1) for u in (payload.get("enemy_units") or [])]
        player_costs = [cost.get(str(u.get("id")), 1) for u in (payload.get("player_units") or [])]
        if not enemy_costs or not player_costs:
            continue
        fights += 1
        for value in enemy_costs:
            enemy[value] += 1
        for value in player_costs:
            player[value] += 1
        gap[max(enemy_costs) - max(player_costs)] += 1

print("BOSS fights in the current era:", fights)
print("  %-6s %8s %8s" % ("cost", "enemy", "player"))
for tier in sorted(set(list(enemy) + list(player))):
    print("  %-6d %8d %8d" % (tier, enemy.get(tier, 0), player.get(tier, 0)))
enemy_total = sum(enemy.values())
player_total = sum(player.values())
print()
print("  enemy units at cost 4+ : %d of %d (%.0f%%)" % (
    sum(v for k, v in enemy.items() if k >= 4), enemy_total,
    100.0 * sum(v for k, v in enemy.items() if k >= 4) / max(1, enemy_total)))
print("  player units at cost 4+: %d of %d (%.0f%%)" % (
    sum(v for k, v in player.items() if k >= 4), player_total,
    100.0 * sum(v for k, v in player.items() if k >= 4) / max(1, player_total)))
print("  enemy top cost minus player top cost:", dict(sorted(gap.items())))
