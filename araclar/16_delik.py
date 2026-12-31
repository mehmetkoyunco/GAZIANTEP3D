"""Alt gecit cukurlarinda topragin kesildigi ama hicbir yuzeyin ortmedigi yerleri bulur (oradan gokyuzu gorunur).
   python -I -X utf8 araclar/16_delik.py veri oyun/veri [k/n]"""
import sys, os, glob, numpy as np, cv2, subprocess, json
V, O = sys.argv[1:3]; kn = [int(v) for v in (sys.argv[3] if len(sys.argv) > 3 else '0/1').split('/')]
PB, UX, UZ, H = 480, -13200, -12300, .1; N = int(PB / H); L = sorted(glob.glob(f'{V}/p_kes/*.kes'))[kn[0]::kn[1]]; R = []
def zstd(b, n):  # Python 3.12'de zstd yok: node acar
    return subprocess.run(['node', '-e', "const z=require('zlib');const c=[];process.stdin.on('data',d=>c.push(d)).on('end',()=>process.stdout.write(z.zstdDecompressSync(Buffer.concat(c))))"], input=b, capture_output=True, check=True).stdout
def boya(M, T, v):
    q = np.round((T + PB / 2) / H * 16).astype(np.int32)
    for t in q: cv2.fillConvexPoly(M, t, v, cv2.LINE_8, 4)
for f in L:
    ad = os.path.basename(f)[:-4]; b = open(f, 'rb').read(); n, m = np.frombuffer(b[:8], '<i4'); sil = np.frombuffer(b[8:8 + n * 4], '<i4'); uc = np.frombuffer(b[8 + n * 4:8 + n * 4 + m * 4], '<f4').reshape(-1, 3, 3)
    M = np.zeros((N, N), np.uint8); u, w = sil >> 1, sil & 1; X, Z = (u % 96) * 5. - 240, (u // 96) * 5. - 240
    A = np.where(w[:, None, None] == 1, np.stack([np.stack([X + 5, Z], 1), np.stack([X + 5, Z + 5], 1), np.stack([X, Z + 5], 1)], 1), np.stack([np.stack([X, Z], 1), np.stack([X + 5, Z], 1), np.stack([X, Z + 5], 1)], 1)); boya(M, A, 1); boya(M, uc[:, :, [0, 2]], 0)
    i, j = map(int, ad.split('_'))
    for di in (0, -1, 1):  # yan karelerin yapilari sinirdan tasabilir
        for dj in (0, -1, 1):
            g = f'{O}/y/{i + di}_{j + dj}.bin'
            if not os.path.exists(g): continue
            b = open(g, 'rb').read(); nv, ni, ham, _ = np.frombuffer(b[:16], '<i4'); d = zstd(b[16:], ham); p = np.frombuffer(d[:nv * 12], '<f4').reshape(-1, 3)[:, [0, 2]] + [di * PB, dj * PB]; ix = np.frombuffer(d[nv * 12 * 2 + nv * 16 + nv * 4:], '<i4').reshape(-1, 3); ny = np.frombuffer(d[nv * 12:nv * 24], '<f4').reshape(-1, 3)[:, 1]; T = p[ix[ny[ix].mean(1) > .1]]  # yalniz yukari bakan yuzler ortuyor sayilir
            T = T[(np.abs(T).max(axis=(1, 2)) < 262)]; a = np.abs((T[:, 1, 0] - T[:, 0, 0]) * (T[:, 2, 1] - T[:, 0, 1]) - (T[:, 1, 1] - T[:, 0, 1]) * (T[:, 2, 0] - T[:, 0, 0])); boya(M, T[a > 1e-4], 0)
    k, et, st, mr = cv2.connectedComponentsWithStats(M, connectivity=4)
    for q in range(1, k):
        if st[q, 4] * H * H > .08 and min(st[q, 2], st[q, 3]) * H >= .2: R.append([round(st[q, 4] * H * H, 2), round(UX + i * PB + mr[q][0] * H, 1), round(UZ + j * PB + mr[q][1] * H, 1), round(st[q, 2] * H, 1), round(st[q, 3] * H, 1)])
R.sort(reverse=True); print(len(L), 'parca,', len(R), 'delik,', round(sum(r[0] for r in R), 1), 'm2')
for r in R[:400]: print(json.dumps(r))
