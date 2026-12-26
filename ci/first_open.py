"""Drives the first open on the emulator and keeps what the watchers say.

One calibration run reads where the buttons are; the measured runs then tap
those places by time alone, as a person does, with nothing reading the screen.
"""
import base64
import pathlib
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

apk, out = sys.argv[1], pathlib.Path(sys.argv[2])
out.mkdir(exist_ok=True)
APP = 'net.mrecode.mre_quran'


def adb(*args, check=False, binary=False):
    result = subprocess.run(['adb', *args], capture_output=True, timeout=180)
    if check and result.returncode:
        raise RuntimeError(result.stderr.decode(errors='replace'))
    return result.stdout if binary else result.stdout.decode(errors='replace')


def nodes():
    adb('shell', 'uiautomator', 'dump', '/sdcard/ui.xml')
    try:
        tree = ET.fromstring(adb('shell', 'cat', '/sdcard/ui.xml'))
    except ET.ParseError:
        return []
    found = []
    for node in tree.iter('node'):
        label = (node.get('content-desc') or '') + ' ' + (node.get('text') or '')
        x1, y1, x2, y2 = map(int, re.findall(r'\d+', node.get('bounds')))
        found.append((label.strip(), (x1 + x2) // 2, (y1 + y2) // 2))
    return found


def find(word, limit=90):
    end = time.time() + limit
    before = None
    while time.time() < end:
        seen = nodes()
        wait = next(((x, y) for label, x, y in seen if label == 'Wait'), None)
        if wait:
            tap(wait)
            time.sleep(3)
            continue
        at = next(((x, y) for label, x, y in seen if word in label), None)
        if at and at == before:
            return at
        before = at
        time.sleep(1)
    print('calibration: not found', word, '/'.join(n[0] for n in nodes() if n[0])[:600])
    return None


def tap(at):
    adb('shell', 'input', 'tap', str(at[0]), str(at[1]))


def note(line):
    print('STEP', line, flush=True)
    adb('shell', 'log', '-t', 'PROBE', f'"STEP {line}"')


def launch(clear=True, offline=False):
    # The emulator's launcher hangs on a slow runner; a fresh one has no box up.
    adb('shell', 'am', 'force-stop', 'com.google.android.apps.nexuslauncher')
    adb('shell', 'am', 'broadcast', '-a', 'android.intent.action.CLOSE_SYSTEM_DIALOGS')
    if clear:
        adb('shell', 'pm', 'clear', APP)
    state = 'disable' if offline else 'enable'
    adb('shell', 'svc', 'wifi', state)
    adb('shell', 'svc', 'data', state)
    time.sleep(8)
    adb('shell', 'am', 'force-stop', APP)
    adb('logcat', '-c')
    adb('shell', 'monkey', '-p', APP, '-c', 'android.intent.category.LAUNCHER', '1')


def picture(name, data):
    text = base64.b64encode(data).decode()
    for i in range(0, len(text), 3000):
        print(f'B64 {name} {text[i:i + 3000]}')


def report(name):
    log = adb('logcat', '-d', '-v', 'time')
    (out / f'{name}.log').write_text(log)
    last = None
    for line in log.splitlines():
        if 'Impeller' in line and name == 'calibration':
            print(name, line[:18], line.split('): ', 1)[-1][:200])
        if 'PROBE' not in line or 'PROBE_DNS' in line:
            continue
        if 'main busy' in line:
            stack = ' | '.join(line.split('ms: ', 1)[-1].split(' | ')[:8])
            if stack != last:
                print(name, line[:18], 'BUSY', stack[:700])
                last = stack
        else:
            print(name, line[:18], line.split('): ', 1)[-1][:200])


def record(name, seconds):
    return subprocess.Popen(['adb', 'shell', 'screenrecord', '--time-limit', str(seconds),
                             '--bit-rate', '2000000', f'/sdcard/{name}.mp4'])


def sheet(name, video):
    video.wait(timeout=120)
    movie = out / f'{name}.mp4'
    adb('pull', f'/sdcard/{name}.mp4', str(movie))
    tiles = out / f'{name}.jpg'
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', str(movie), '-vf',
                    'fps=2,scale=150:-1,tile=8x5', '-frames:v', '1', '-q:v', '6', str(tiles)])
    if tiles.exists():
        picture(name, tiles.read_bytes())


def measured(name, gap, spots, offline=False, settle=35):
    launch(offline=offline)
    time.sleep(settle)
    video = record(name, 20)
    time.sleep(1)
    note('tap later')
    tap(spots['later'])
    time.sleep(2)
    note('tap continue')
    tap(spots['continue'])
    time.sleep(gap)
    note('tap tools')
    tap(spots['tools'])
    note('tap tools sent')
    # Which threads are busy while it happens.
    pid = adb('shell', 'pidof', APP).strip()
    for moment in (1, 2, 4):
        time.sleep(1 if moment < 4 else 2)
        top = adb('shell', 'top', '-H', '-b', '-n', '1', '-p', pid)
        busy = [' '.join(l.split()) for l in top.splitlines()[5:11]]
        print(name, 'TOP', f'{moment}s', ' || '.join(busy))
    sheet(name, video)
    picture(f'{name}-end', adb('exec-out', 'screencap', '-p', binary=True))
    note('end')
    report(name)


adb('install', '-r', '-g', apk, check=True)
adb('shell', 'pm', 'revoke', APP, 'android.permission.POST_NOTIFICATIONS')
adb('shell', 'settings', 'put', 'global', 'hide_error_dialogs', '1')
time.sleep(90)

# Calibration: the whole first open once, read step by step; again if it missed.
for attempt in range(3):
    launch()
    spots = {'later': find('لاحقًا', 180)}
    if spots['later']:
        tap(spots['later'])
        time.sleep(3)
        spots['continue'] = find('المتابعة دون تنزيل', 60)
    if spots.get('continue'):
        tap(spots['continue'])
        # The adhan's suggestion comes a while after; put away, the tabs can be read.
        later = find('لاحقًا', 60)
        if later:
            tap(later)
            time.sleep(3)
        spots['tools'] = find('أدوات', 60)
    print('spots', attempt, spots)
    if all(spots.get(k) for k in ('later', 'continue', 'tools')):
        break
    picture(f'calibration{attempt}', adb('exec-out', 'screencap', '-p', binary=True))
else:
    sys.exit('calibration failed')
report('calibration')



def visits(name, spots):
    """Each tab twice: what the first visit costs, and the next."""
    # Reader -> Tools -> Listen -> Tools -> Listen.
    taps = [('tools1', spots['tools']), ('listen1', (815, spots['tools'][1])),
            ('tools2', (405, spots['tools'][1])), ('listen2', (815, spots['tools'][1]))]
    for label, at in taps:
        note(f'tap {label}')
        tap(at)
        time.sleep(6)
    picture(f'{name}-end', adb('exec-out', 'screencap', '-p', binary=True))
    note('end')
    report(name)


def clear_prompts():
    for word in ('لاحقًا', 'المتابعة دون تنزيل', 'لاحقًا'):
        at = find(word, 25)
        if at:
            tap(at)
            time.sleep(3)


for round_ in (1, 2):
    launch()
    time.sleep(35)
    note('tap later')
    tap(spots['later'])
    time.sleep(2)
    note('tap continue')
    tap(spots['continue'])
    time.sleep(1)
    visits(f'cleared{round_}', spots)
    # The same install again, its data kept.
    launch(clear=False)
    time.sleep(20)
    clear_prompts()
    time.sleep(5)
    visits(f'kept{round_}', spots)
