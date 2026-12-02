import json
import sys
from collections import defaultdict
from pathlib import Path

DATA = Path.home() / 'Code/ai-generated/files/review-eval'
reviewer, split = sys.argv[1], sys.argv[2]

cases = {c['pr']: c for c in json.loads((DATA / 'cases.json').read_text())}
runs = sorted(p for p in (DATA / 'runs').glob(f'*-{reviewer}-{split}') if any(p.glob('*.score.json')))

caught = defaultdict(list)
totals = []
for run in runs:
    hit = set()
    for score in run.glob('*.score.json'):
        hit |= {m['expected_id'] for m in json.loads(score.read_text())['matched']}
    ids = {e['id'] for pr in map(int, (p.name.split('.')[0] for p in run.glob('*.score.json'))) for e in cases[pr]['expected']}
    for i in ids:
        caught[i].append(i in hit)
    totals.append(len(hit & ids) / len(ids) * 100)

print(f'{len(runs)} runs, recall % per run: {[round(t) for t in totals]}')
if totals:
    print(f'mean {sum(totals) / len(totals):.1f}, spread {max(totals) - min(totals):.1f}')

themes = {e['id']: (pr, e['theme']) for pr, c in cases.items() for e in c['expected']}
for label, pick in (('never caught', lambda r: not any(r)), ('flaky', lambda r: any(r) and not all(r)), ('always caught', lambda r: all(r))):
    ids = [i for i, r in caught.items() if pick(r)]
    print(f'\n{label} ({len(ids)})')
    for i in sorted(ids):
        print(f'  {i}  {themes[i][1]}')
