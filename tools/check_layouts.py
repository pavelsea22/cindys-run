#!/usr/bin/env python3
"""Checks level layouts (tools/levels/level_0N.txt) against the jump rules we design to.

Kirby-feel tuning gives a full jump of about 2.5 blocks up and 4 across, and the game is
for a 7-year-old, so the main route (the lowest walkable surface) must keep to:
  - steps up of at most 2 blocks
  - gaps of at most 3 blocks, and a 3-block gap only onto the same height or lower
  - a 2-block (or shorter) gap at most 1 block up
  - after stepping down, at least 5 blocks of ground before the next gap (players, and the
    test autopilot, tend to jump off the higher step and overshoot short landings)
a snake (z) needs 4 blocks of flat ground on each side to jump from and land on
a monkey (m) is at least 10 blocks (sideways) from every spawn and checkpoint
plus one spawn per player, at least one checkpoint and exactly one exit.

    python3 tools/check_layouts.py            # all layouts; exit code 1 on problems

The real proof is the autopilot test (tests/levels/test_levels.gd), which plays every
level with the actual physics; this catches design mistakes before building a scene.
"""
import glob
import os
import sys


def problems_in(rows):
    h, w = len(rows), len(rows[0])
    surf = []
    for c in range(1, w - 1):
        s = None
        for r in range(h - 1, -1, -1):  # lowest walkable surface, walking up from the bottom
            if rows[r][c] in '#=' and (r == 0 or rows[r - 1][c] not in '#='):
                s = r
                break
        surf.append(s)
    out, prev, gap = [], None, 0
    safe = [c for row in rows for c, ch in enumerate(row) if ch in 'C12']
    for row in rows:
        for c, ch in enumerate(row):
            if ch == 'm' and any(abs(c - s) < 10 for s in safe):
                out.append(f"block {c + 1}: monkey within 10 blocks of a spawn or checkpoint")
    for r, row in enumerate(rows):
        for c, ch in enumerate(row):
            if ch != 'z':
                continue
            flat = all(0 <= x < w and rows[r + 1][x] in '#=' and rows[r][x] not in '#=' for x in range(c - 4, c + 5))
            if not flat:
                out.append(f"block {c + 1}: snake without 4 blocks of flat ground each side")
    for i, s in enumerate(surf):
        if s is None:
            gap += 1
            continue
        if prev is not None:
            up = prev - s
            if gap == 0 and up > 2:
                out.append(f"block {i + 1}: step up of {up}")
            if gap > 3:
                out.append(f"block {i + 1}: gap of {gap}")
            if gap == 3 and up > 0:
                out.append(f"block {i + 1}: 3-block gap with a step up of {up}")
            if 0 < gap <= 2 and up > 1:
                out.append(f"block {i + 1}: {gap}-block gap with a step up of {up}")
        prev, gap = s, 0
    for i in range(1, len(surf)):
        if surf[i] is not None and surf[i - 1] is not None and surf[i] > surf[i - 1]:
            run = 0
            while i + run < len(surf) and surf[i + run] is not None:
                run += 1
            if i + run < len(surf) and run < 5:
                out.append(f"block {i + 1}: only {run} blocks after a step down before a gap")
    text = ''.join(rows)
    for ch, want in (('1', 1), ('2', 1), ('E', 1)):
        if text.count(ch) != want:
            out.append(f"expected exactly {want} '{ch}', found {text.count(ch)}")
    if text.count('C') < 1:
        out.append("no checkpoint 'C'")
    return out


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    bad = False
    for path in sorted(glob.glob(os.path.join(root, 'tools', 'levels', 'level_*.txt'))):
        rows = [l.rstrip('\n') for l in open(path) if l.strip('\n')]
        probs = problems_in(rows)
        print(f"{os.path.basename(path)}: {len(rows[0])} x {len(rows)} blocks, "
              f"{''.join(rows).count('C')} checkpoints, {''.join(rows).count('c')} carrots: "
              f"{'OK' if not probs else '; '.join(probs)}")
        bad = bad or bool(probs)
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
