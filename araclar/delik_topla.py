# delik_dene.py parcalarini toplar: python -I -X utf8 araclar/delik_topla.py parca0.json parca1.json ...      (ekranda 1,5 pikselden kucuk kalanlar yalniz sayilir)
import json, sys
R = [json.load(open(f)) for f in sys.argv[1:]]; print('isin', sum(r['isin'] for r in R))
for ad in ('delik', 'ters'):
    T = [q for r in R for q in r[ad]]; H = {}
    for q in T: H.setdefault((round(q[4] / 2) * 2, round(q[5] / 2) * 2, round(q[6] / 2) * 2), []).append(q)
    H = {k: v for k, v in H.items() if max(min(q[11], q[12]) for q in v) >= 1.5}; L = sum(H.values(), [])
    print(f'{ad}: {len(T)} isin, gorunur boyda {len(L)} isin, {len(H)} yer')
    for k, v in sorted(H.items(), key=lambda e: -max(min(q[11], q[12]) for q in e[1]))[:26]: q = max(v, key=lambda q: min(q[11], q[12])); print('  ', k, len(v), '|', *sorted({w[0] for w in v}), *sorted({w[8] for w in v}), '| goz', q[1:4], 'yer', q[4:7], 'arkasi', q[7] if q[7] < 1e8 else 'gok', '| en x boy', q[9], 'x', q[10], 'cm,', q[11], 'x', q[12], 'piksel')
