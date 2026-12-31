# Testi, kullanicinin ekranina hic gelmeyen ayri bir masaustunde calistirir: pencere, odak, fare ve gorev cubugu
# kullanicida kalir. Yine de ekranda bir oyun penceresi gorulurse test hemen kapatilir.
#   python -I gizli.py <en_cok_sn> <gunluk.txt> <program> [argumanlar...]
import sys, os, time, subprocess, msvcrt, ctypes as C
from ctypes import wintypes as W

D, H, P, B, Z = W.DWORD, W.HANDLE, C.c_void_p, W.BOOL, C.c_size_t
u32, k32 = C.WinDLL('user32', use_last_error=True), C.WinDLL('kernel32', use_last_error=True)
AD = 'antep_test'


def al(lib, ad, don, *arg):
    f = getattr(lib, ad)
    f.restype, f.argtypes = don, arg
    return f


class Baslangic(C.Structure):  # STARTUPINFOW
    _fields_ = [('cb', D), ('r1', W.LPWSTR), ('masaustu', W.LPWSTR), ('baslik', W.LPWSTR), ('olcu', D * 7), ('bayrak', D),
                ('goster', W.WORD), ('r2', W.WORD), ('r3', P), ('gir', H), ('cik', H), ('hata', H)]


class Surec(C.Structure):  # PROCESS_INFORMATION
    _fields_ = [('surec', H), ('parca', H), ('pid', D), ('tid', D)]


class Bellek(C.Structure):  # PROCESS_MEMORY_COUNTERS
    _fields_ = [('cb', D), ('sayfa', D), ('tepe', Z), ('simdi', Z), ('kota', Z * 4), ('ayrilan', Z), ('tepe_ayrilan', Z)]


sure, gunluk, komut = float(sys.argv[1]), sys.argv[2], sys.argv[3:]
# Cizim onbellegi: her golgelendirici degisikligi eskilerin ustune eklenir, oyun hepsini acilista iki kez bellege alir (223 MB'a kadar sismisti).
# 110 MB'i gecerse silinir; oyun kendisi yeniden olusturur. Oyna.bat da aynisini yapar.
import glob
for _f in glob.glob(os.path.expandvars(r'%APPDATA%\Godot\app_userdata\Antep Bisiklet\vulkan\*.cache')):
    if os.path.getsize(_f) > 110e6: os.remove(_f)
komut[0] = os.path.abspath(komut[0])


class Genel0(C.Structure):  # MEMORYSTATUSEX
    _fields_ = [('boy', D), ('yuk', D), ('s', C.c_uint64 * 7)]


def bos_mb():
    g = Genel0(); g.boy = C.sizeof(g); al(k32, 'GlobalMemoryStatusEx', B, P)(C.byref(g)); return g.s[3] / 1048576


# Kullanicinin programlari bellekten olmasin: tam oyun ancak yeterli yer varken baslar (EN_AZ=MB; kucuk denemeler 0 verir)
_az, _t = float(os.environ.get('EN_AZ', '4000')), time.time()
while bos_mb() < _az:
    if time.time() - _t > float(os.environ.get('BEKLE', '45')):
        sys.exit(f'bellek yetersiz: bos {bos_mb():.0f} MB, gereken {_az:.0f} MB; test baslatilmadi')
    time.sleep(2)
if not al(u32, 'CreateDesktopW', H, W.LPCWSTR, W.LPCWSTR, P, D, D, P)(AD, None, None, 0, 0x10000000, None):
    sys.exit(f'gizli masaustu acilamadi ({C.get_last_error()}): test baslatilmadi')
gorev = al(k32, 'CreateJobObjectW', H, P, W.LPCWSTR)(None, None)
sinir = (C.c_byte * 144)()
C.c_uint32.from_buffer(sinir, 16).value = 0x2000  # bu betik kapanirsa oyun da kapansin
if os.environ.get('SINIR'):  # MB: bellegi yetmeyen bilgisayar gibi
    C.c_uint32.from_buffer(sinir, 16).value |= 0x200; C.c_uint64.from_buffer(sinir, 120).value = int(os.environ['SINIR']) << 20
al(k32, 'SetInformationJobObject', B, H, C.c_int, P, D)(gorev, 9, sinir, 144)
f = open(gunluk, 'wb')
h = msvcrt.get_osfhandle(f.fileno())
os.set_handle_inheritable(h, True)
b, s = Baslangic(), Surec()
b.cb, b.masaustu, b.bayrak, b.cik, b.hata = C.sizeof(b), AD, 0x100, h, h
yarat = al(k32, 'CreateProcessW', B, W.LPCWSTR, W.LPWSTR, P, P, B, D, P, W.LPCWSTR, P, P)
# askida baslat + konsol penceresi yok + dusuk oncelik (ONCELIK=normal: oyuncunun yasayacagi gibi)
if not yarat(None, C.create_unicode_buffer(subprocess.list2cmdline(komut)), None, None, True, 0x4 | 0x8000000 | (0x20 if os.environ.get('ONCELIK') == 'normal' else 0x4000), None, None, C.byref(b), C.byref(s)):
    sys.exit(f'program baslamadi ({C.get_last_error()})')
al(k32, 'AssignProcessToJobObject', B, H, H)(gorev, s.surec)
al(k32, 'ResumeThread', D, H)(s.parca)

bekle, kapat = al(k32, 'WaitForSingleObject', D, H, D), al(k32, 'TerminateJobObject', B, H, C.c_uint)
liste, ac = al(k32, 'QueryInformationJobObject', B, H, C.c_int, P, D, P), al(k32, 'OpenProcess', H, D, B, D)
olc, birak = al(k32, 'K32GetProcessMemoryInfo', B, H, P, D), al(k32, 'CloseHandle', B, H)
on, sahip = al(u32, 'GetForegroundWindow', W.HWND), al(u32, 'GetWindowThreadProcessId', D, W.HWND, P)
acik, kilit = al(u32, 'IsWindowVisible', B, W.HWND), al(u32, 'GetClipCursor', B, P)
TUR = C.WINFUNCTYPE(B, W.HWND, W.LPARAM)
gez = al(u32, 'EnumWindows', B, TUR, W.LPARAM)  # yalniz bu betigin masaustu, yani kullanicinin ekrani


def kimin(w):
    d = D()
    sahip(w, C.byref(d))
    return d.value


def alan():
    r = W.RECT()
    kilit(C.byref(r))
    return r.left, r.top, r.right, r.bottom


t0, ilk, bakis, pencere, odak, fare, tepe, neden = time.time(), alan(), 0, 0, 0, 0, 0, ''
class Genel(C.Structure):  # MEMORYSTATUSEX
    _fields_ = [('boy', D), ('yuk', D), ('s', C.c_uint64 * 7)]


genel = al(k32, 'GlobalMemoryStatusEx', B, P)
ince = []  # IZ=1: her bakista ayrilan bellek
class Bolge(C.Structure):  # MEMORY_BASIC_INFORMATION64
    _fields_ = [('taban', C.c_uint64), ('ayir', C.c_uint64), ('koruma0', D), ('p', D), ('boy', C.c_uint64), ('durum', D), ('koruma', D), ('tur', D), ('p2', D)]


def harita(pid):  # surecin ayirdigi bellek: hangi boyda kac blok (HARITA=saniye)
    vq = al(k32, 'VirtualQueryEx', Z, H, P, P, Z)
    a = ac(0x400 | 0x10, False, pid)
    b, adr, say, top = Bolge(), 0, {}, {}
    blok = {}
    while vq(a, adr, C.byref(b), C.sizeof(b)):
        if b.durum == 0x1000:
            t = {0x20000: 'ozel', 0x40000: 'eslenmis', 0x1000000: 'dosya'}.get(b.tur, '?')
            top[t] = top.get(t, 0) + b.boy
            if t == 'ozel':
                blok[b.ayir] = blok.get(b.ayir, 0) + b.boy
        adr = b.taban + b.boy
        if adr >= 1 << 47: break
    birak(a)
    for v in blok.values():
        k = max(0, (v >> 10).bit_length())
        q = say.setdefault(k, [0, 0]); q[0] += 1; q[1] += v
    print('harita:', {k: round(v / 1048576) for k, v in top.items()}, '| ozel bloklar:', ' '.join(f'<{2 ** k / 1024:g}MB:{n}x={v / 1048576:.0f}' for k, (n, v) in sorted(say.items()) if v > 4e6))
    print('en buyukler (MB):', ' '.join(f'{v / 1048576:.0f}' for v in sorted(blok.values(), reverse=True)[:40]))


ayr, bosta = [], []  # oyunun ayirttigi bellek ve bilgisayarda kalan (sayfa dosyasi dahil)
izle, islem, sonra = [], [], 0  # bellek ve butun bilgisayarin islemci yuku: iki saniyede bir
zaman = al(k32, 'GetSystemTimes', B, P, P, P)


def yuk():  # (bos, toplam)
    a = [C.c_uint64() for _ in range(3)]
    zaman(*(C.byref(x) for x in a))
    return a[0].value, a[1].value + a[2].value


eski = yuk()
while True:
    bekle(s.surec, 200) or time.sleep(.1)
    q = (Z * 65)()
    liste(gorev, 3, q, C.sizeof(q), None)
    if not q[0] >> 32:
        break
    oyun, bul, top, ayir = set(q[1:1 + (q[0] >> 32)]), [], 0, 0
    gez(TUR(lambda w, _: bool(bul.append(w) if kimin(w) in oyun and acik(w) else None) or True), 0)
    bakis += 1
    pencere += bool(bul)
    odak += kimin(on()) in oyun
    fare += alan() != ilk
    for p in oyun:
        a = ac(0x1000, False, p)
        if a:
            m = Bellek()
            m.cb = C.sizeof(m)
            olc(a, C.byref(m), m.cb)
            top += m.simdi
            ayir += m.ayrilan
            birak(a)
    tepe = max(tepe, top)
    hr = os.environ.get('HARITA', '').split(',')  # saniye ya da m<MB>: o kadar bellek ayrilinca
    if hr[0] and (ayir / 1048576 > float(hr[0][1:]) if hr[0][0] == 'm' else time.time() - t0 > float(hr[0])):
        os.environ['HARITA'] = ','.join(hr[1:])
        print('ayrilan', round(ayir / 1048576))
        for p in oyun:
            harita(p)
    if os.environ.get('IZ'):
        ince.append(f'{time.time() - t0:.2f}:{ayir / 1048576:.0f}')
    if time.time() - t0 >= sonra:
        izle.append(f'{top / 1048576:.0f}')
        g = Genel()
        g.boy = C.sizeof(g)
        genel(C.byref(g))
        ayr.append(f'{ayir / 1048576:.0f}')
        bosta.append(f'{g.s[3] / 1048576:.0f}')
        yeni = yuk()
        islem.append(f'{100 - 100 * (yeni[0] - eski[0]) / max(1, yeni[1] - eski[1]):.0f}')
        eski = yeni
        sonra += 2
    ham = open(gunluk, 'rb').read()
    if bul:
        neden = 'EKRANDA GORUNDU'
    elif any(x in ham for x in (b'Parse Error', b'Compile Error', b'Failed to load script')):
        time.sleep(.5)
        neden = 'betik hatasi'
    elif time.time() - t0 > sure:
        neden = 'sure doldu'
    elif bos_mb() < float(os.environ.get('DIP', '450')):  # kullanicinin programlari bellekten olmasin: test hemen birakilir
        neden = 'BELLEK BITIYORDU, test durduruldu'
    if neden:
        kapat(gorev, 124)
        break
bekle(s.surec, 3000)
kod = D()
al(k32, 'GetExitCodeProcess', B, H, P)(s.surec, C.byref(kod))
print(f'cikis {kod.value} {neden}  {time.time() - t0:.0f} sn, bellek en cok {tepe / 1048576:.0f} MB | kullanicinin ekraninda {bakis} bakista: oyun penceresi {pencere}, odak {odak}, fare kilidi {fare}')
print('ayrilan (MB):', ' '.join(ayr), '| bilgisayarda bos:', ' '.join(bosta))
if ince:
    print('ince iz:', ' '.join(ince))
print('bellek seyri (2 sn arayla, MB):', ' '.join(izle), '| bilgisayarin islemci yuku %:', ' '.join(islem[1:]))
