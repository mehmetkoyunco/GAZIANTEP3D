# Deneme: butun mal kaliplari tek tek (yalniz 'sergi' istenirse kurulur; oyuna girmez)
def sergi():
    from han_esya import kalip_yap; R0 = kalip_yap()
    SIL.extend([83379, 83380, 83381, 83390]); L = sorted(KAL); y = yk((303, 474)) + .9; c0 = dz(303, 474); n = dz(0, 1); d = dz(1, 0); K = 13
    kutu((303, y - .05, 471.4), d, (15, .1, 4), (.62, .60, .56), DUZ); kutu((303, y + 2.4, 469.6), d, (15, 5, .1), (.60, .58, .54), DUZ)
    for i, ad in enumerate(L):
        P = R0[ad][0][0]; lo, hi = P.min(0), P.max(0); b = max(hi[0] - lo[0], (hi[1] - lo[1]), .05); s = .82 / b; r, k = divmod(i, K); x = c0[0] - 6.6 + k * 1.1; yy = y + .06 + (4 - r) * .98; koy(ad, (x - (lo[0] + hi[0]) / 2 * s, yy - lo[1] * s, 470.2 - hi[2] * s * 0 + .1), n, s, BK[i % 4] if ad in ('ibrik', 'gugum', 'cezve', 'sahan', 'tas', 'semaver', 'kazan', 'vazo', 'caytakim', 'tepsi', 'tepsi2') else (.62, .10, .08))
        kutu((x, yy - .02, 470.1), d, (1.06, .03, .7), (.75, .72, .66), DUZ)
    kutu((303, y - .4, 470), d, (.1, .1, .1), (.5, .5, .5), DUZ, G.Y); kirma([dz(290, 460), dz(290, 462), dz(292, 462), dz(292, 460)], 3.)
    print('sergi:', ' '.join(f'{i // K}.{i % K}={a}' for i, a in enumerate(L)))
if SEC and 'sergi' in SEC: HEP['sergi'] = sergi
