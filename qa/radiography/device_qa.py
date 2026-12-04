import subprocess as s, time, re
from pathlib import Path
from xml.etree import ElementTree as ET
out=Path('device-qa');out.mkdir(exist_ok=True)
def adb(*args):return s.check_output(['adb',*args])
def capture(name): (out/(name+'.png')).write_bytes(adb('exec-out','screencap','-p'))
def tap(label):
 for attempt in range(5):
  adb('shell','uiautomator','dump','/sdcard/window.xml')
  raw=adb('shell','cat','/sdcard/window.xml')
  xml=ET.fromstring(raw); matches=[]
  for n in xml.iter('node'):
   text=' '.join((n.get('text',''),n.get('content-desc',''))).casefold()
   if label.casefold() not in text:continue
   bounds=re.findall(r'\d+',n.get('bounds',''))
   if len(bounds)!=4:continue
   x,y,x2,y2=map(int,bounds)
   if x2>x and y2>y:matches.append((0 if n.get('clickable')=='true' else 1,(x2-x)*(y2-y),(x+x2)//2,(y+y2)//2))
  if matches:
   _,_,x,y=min(matches)
   adb('shell','input','tap',str(x),str(y));time.sleep(2);return
  (out/('missing-'+re.sub(r'[^a-zA-Z0-9]','_',label)+'.xml')).write_bytes(raw)
  time.sleep(1)
 raise AssertionError('Visible control not found: '+label)
adb('install','-r','apk/app-release.apk')
adb('shell','am','start','-W','-n','dev.radquiz.preview/com.example.quizvocab2.MainActivity')
time.sleep(4)
capture('01-login')
try:
 tap('Continue with Apple');capture('02-home')
 tap('Leaderboard');capture('03-leaderboard')
 tap("Let's Play");tap('Review mode');capture('04-review')
 tap('Femur');capture('05-feedback')
finally:
 (out/'flutter.log').write_bytes(adb('logcat','-d','-s','flutter'))
