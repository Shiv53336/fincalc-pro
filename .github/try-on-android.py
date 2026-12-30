"""Uses the test app on an emulator the way a person would, and takes pictures.

Fails when the app closes or reports an error. A step whose button isn't found
gives a warning only."""
import base64
import os
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

ADB, APK, APP = os.environ['ADB'], sys.argv[1], 'com.fincalcpro.app.test'


def adb(*args, binary=False):
    out = subprocess.run([ADB, *args], capture_output=True, timeout=180).stdout
    return out if binary else out.decode(errors='replace')


def nodes():
    adb('shell', 'uiautomator', 'dump', '/sdcard/ui.xml')
    try:
        return list(ET.fromstring(adb('exec-out', 'cat', '/sdcard/ui.xml')).iter('node'))
    except ET.ParseError:
        return []


def words(n):
    return ' '.join(n.get(k) or '' for k in ('text', 'content-desc', 'hint')).strip()


def centre(n):
    x1, y1, x2, y2 = map(int, re.findall(r'\d+', n.get('bounds')))
    return (x1 + x2) // 2, (y1 + y2) // 2


def tap(pattern, scroll=0, kind=None):
    for i in range(scroll + 1):
        found = [n for n in nodes() if (pattern is None or re.search(pattern, words(n))) and (kind is None or kind in n.get('class'))]
        if found:
            adb('shell', 'input', 'tap', *map(str, centre(found[-1] if pattern else found[0])))
            time.sleep(3)
            return True
        adb('shell', 'input', 'swipe', '270', '750', '270', '450', '300')
        time.sleep(1)
    print(f'::warning::Not found: {pattern or kind}')
    return False


def alive(when):
    if adb('shell', 'pidof', APP).strip():
        return
    print(f'::error::The app closed {when}.')
    print(adb('logcat', '-d', '-b', 'crash')[-6000:])
    sys.exit(1)


def look(name):
    alive('at ' + name)
    open(f'shots/{name}.png', 'wb').write(adb('exec-out', 'screencap', '-p', binary=True))
    # Also in the log, for reading without a download.
    text = base64.b64encode(open(f'shots/{name}.png', 'rb').read()).decode()
    print(f'::group::Picture {name}')
    for i in range(0, len(text), 8000):
        print('PIC', name, text[i:i + 8000])
    print('::endgroup::')
    print(name, '|', ' / '.join(w for w in map(words, nodes()) if w)[:700].replace('\n', ' '))


def open_app():
    adb('shell', 'am', 'start', '-W', '-n', APP + '/com.fincalcpro.app.MainActivity')
    time.sleep(12)


# A phone 360 wide, the most common width, with small pictures.
adb('shell', 'wm', 'size', '540x1200')
adb('shell', 'wm', 'density', '240')
print(adb('install', APK))
adb('logcat', '-c')
open_app()
look('01-first-open')
tap('^Skip$')
tap('^Get started$')
time.sleep(12)
look('02-home')
if not any(re.search('^Tax', words(n)) for n in nodes()):
    print('::error::Home didn’t open.')
    sys.exit(1)

tap('^Tax')
tap(None, scroll=2, kind='EditText')
adb('shell', 'input', 'text', '1500000.75')
time.sleep(2)
look('03-typing-a-salary')
adb('shell', 'input', 'keyevent', 'BACK')
time.sleep(2)
tap('Compare|Calculate', scroll=8)
look('04-tax-result')
tap('^Share PDF', scroll=8)
time.sleep(6)
look('05-share-menu')
print('In front:', re.findall(r'topResumedActivity.*', adb('shell', 'dumpsys', 'activity', 'activities'))[:1])
adb('shell', 'input', 'keyevent', 'BACK')
time.sleep(3)
look('05b-back-in-the-app')
adb('shell', 'input', 'keyevent', 'BACK')
time.sleep(2)

tap('^Invest')
for _ in range(6):
    adb('shell', 'input', 'swipe', '270', '850', '270', '300', '200')
time.sleep(6)
look('06-end-of-sip-page-with-ad')

adb('shell', 'cmd', 'uimode', 'night', 'yes')
time.sleep(4)
tap('^Home')
look('07-dark')
adb('shell', 'cmd', 'uimode', 'night', 'no')
adb('shell', 'settings', 'put', 'system', 'font_scale', '1.5')
time.sleep(5)
look('08-large-text')
adb('shell', 'settings', 'put', 'system', 'font_scale', '1.0')
time.sleep(3)

# The same app again on top, as an update: it has to open on Home, not on the welcome pages.
print(adb('install', '-r', APK))
open_app()
look('09-after-an-update')

log = adb('logcat', '-d')
open('shots/log.txt', 'w').write(log)
for line in [l for l in log.splitlines() if re.search(r' I Ads +:| I flutter ', l)][:25]:
    print(line[:240])
bad = [l for l in log.splitlines() if re.search(r'FATAL EXCEPTION|Unhandled Exception|MissingPluginException|ANR in ' + APP, l)]
if bad:
    print('::error::The app reported an error.')
    print('\n'.join(bad[:10]))
    sys.exit(1)
print('It opened, stayed open and updated.')
