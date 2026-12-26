"""Drives the first open on the emulator and keeps what the watchers say."""
import pathlib
import re
import subprocess
import sys
import threading
import time
import xml.etree.ElementTree as ET

apk, out = sys.argv[1], pathlib.Path(sys.argv[2])
out.mkdir(exist_ok=True)
APP = 'net.mrecode.mre_quran'


def adb(*args, check=False, binary=False):
    result = subprocess.run(['adb', *args], capture_output=True, timeout=120)
    if check and result.returncode:
        raise RuntimeError(result.stderr.decode(errors='replace'))
    return result.stdout if binary else result.stdout.decode(errors='replace')


def nodes():
    adb('shell', 'uiautomator', 'dump', '/sdcard/ui.xml')
    xml = adb('shell', 'cat', '/sdcard/ui.xml')
    try:
        tree = ET.fromstring(xml)
    except ET.ParseError:
        return []
    found = []
    for node in tree.iter('node'):
        label = (node.get('content-desc') or '') + ' ' + (node.get('text') or '')
        x1, y1, x2, y2 = map(int, re.findall(r'\d+', node.get('bounds')))
        found.append((label.strip(), (x1 + x2) // 2, (y1 + y2) // 2))
    return found


def shot(name):
    (out / f'{name}.png').write_bytes(adb('exec-out', 'screencap', '-p', binary=True))


def note(line):
    stamp = time.strftime('%H:%M:%S')
    print(stamp, line, flush=True)
    adb('shell', 'log', '-t', 'PROBE', f'"{line}"')


def find(words, limit):
    end = time.time() + limit
    while time.time() < end:
        for label, x, y in nodes():
            if any(word in label for word in words):
                return x, y, label
        time.sleep(1)
    return None


def tap(words, name, limit=40):
    hit = find(words, limit)
    shot(name)
    if hit is None:
        note(f'not found: {name}; on screen: ' + ' / '.join(n[0] for n in nodes() if n[0])[:600])
        return False
    note(f'tap {name}')
    adb('shell', 'input', 'tap', str(hit[0]), str(hit[1]))
    return True


def run(name, wait=0, offline=False, clear=True):
    if clear:
        adb('shell', 'pm', 'clear', APP)
    adb('shell', 'svc', 'wifi', 'disable' if offline else 'enable')
    adb('shell', 'svc', 'data', 'disable' if offline else 'enable')
    time.sleep(5)
    adb('logcat', '-c')
    adb('shell', 'am', 'force-stop', APP)
    adb('shell', 'monkey', '-p', APP, '-c', 'android.intent.category.LAUNCHER', '1')
    note(f'--- {name}: launched')
    if clear:
        if find(['أوافق وأتابع', 'لاحقًا'], 60):
            tap(['أوافق وأتابع'], f'{name}-consent', limit=2)
        time.sleep(wait)
        tap(['لاحقًا'], f'{name}-sheet')
        time.sleep(1)
        tap(['المتابعة دون تنزيل'], f'{name}-dialog')
        time.sleep(0.5)
    else:
        time.sleep(15)
    video = subprocess.Popen(['adb', 'shell', 'screenrecord', '--time-limit', '40',
                              '--bit-rate', '2000000', f'/sdcard/{name}.mp4'])
    tap(['الأدوات'], f'{name}-before-tools')
    pressed = time.time()
    for second in (0.3, 1, 2, 3, 5, 8):
        time.sleep(max(0, pressed + second - time.time()))
        shot(f'{name}-tools-{second}s')
    time.sleep(3)
    tap(['القرآن', 'المصحف'], f'{name}-back', limit=10)
    time.sleep(3)
    shot(f'{name}-end')
    video.wait(timeout=60)
    adb('pull', f'/sdcard/{name}.mp4', str(out / f'{name}.mp4'))
    log = adb('logcat', '-d', '-v', 'time')
    (out / f'{name}.log').write_text(log)
    for line in log.splitlines():
        if 'PROBE' in line or 'Choreographer' in line or ('ANR' in line and APP in line):
            print(line[:900])


adb('install', '-r', '-g', apk, check=True)
# Without the permissions granted ahead: a person's first open has none.
adb('shell', 'pm', 'revoke', APP, 'android.permission.POST_NOTIFICATIONS')
for round_ in (1, 2):
    run(f'first{round_}')
run('waited', wait=60)
run('offline', offline=True)
run('second', clear=False)
