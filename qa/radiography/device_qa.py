import subprocess as s, time, re
from pathlib import Path
from xml.etree import ElementTree as ET
out=Path('device-qa');out.mkdir(exist_ok=True)
def adb(*args):return s.check_output(['adb',*args])
def capture(name): (out/(name+'.png')).write_bytes(adb('exec-out','screencap','-p'))
def tap(label):
 for _ in range(5):
  adb('shell','uiautomator','dump','/sdcard/window.xml')
  xml=ET.fromstring(adb('shell','cat','/sdcard/window.xml'))
  for n in xml.iter('node'):
   if label in (n.get('text',''),n.get('content-desc','')):
    x,y,x2,y2=map(int,re.findall(r'\d+',n.get('bounds','')))
    adb('shell','input','tap',str((x+x2)//2),str((y+y2)//2));time.sleep(2);return
  time.sleep(1)
 raise AssertionError('Visible control not found: '+label)
adb('install','-r','apk/app-release.apk')
adb('shell','am','start','-W','-n','dev.radquiz.preview/com.example.quizvocab2.MainActivity')
time.sleep(4)
capture('01-login')
record=s.Popen(['adb','shell','screenrecord','--time-limit','60','/sdcard/radquiz.mp4'])
try:
 tap('Continue with Apple');capture('02-home')
 tap('Leaderboard');capture('03-leaderboard')
 tap("Let's Play");tap('Review mode');capture('04-review')
 tap('Femur');capture('05-feedback')
finally:
 adb('shell','pkill','-2','screenrecord')
 try:record.wait(timeout=10)
 except s.TimeoutExpired:record.terminate()
 time.sleep(2)
 adb('pull','/sdcard/radquiz.mp4',str(out/'walkthrough.mp4'))
 (out/'flutter.log').write_bytes(adb('logcat','-d','-s','flutter'))
