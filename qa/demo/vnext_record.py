import subprocess as sp,time,re,json,os
from pathlib import Path
from xml.etree import ElementTree as ET
out=Path('demo-output');out.mkdir(exist_ok=True)
events=[];clips=[];rec=None
def adb(*args):return sp.check_output(['adb',*args],stderr=sp.STDOUT,timeout=40)
def log(label):
 events.append({'event':label,'time':time.time()});(out/'journey.json').write_text(json.dumps(events,indent=2));print(label,flush=True)
def snap(label):
 (out/(label+'.png')).write_bytes(adb('exec-out','screencap','-p'));log(label)
def xy(x,y):
 adb('shell','input','tap',str(int(780*x)),str(int(1688*y)));time.sleep(.65)
def dump():
 adb('shell','uiautomator','dump','/sdcard/window.xml')
 return adb('shell','cat','/sdcard/window.xml')
def tap(label,scroll=False):
 for attempt in range(8):
  raw=dump();matches=[]
  for n in ET.fromstring(raw).iter('node'):
   name=' '.join((n.get('text',''),n.get('content-desc',''))).casefold()
   if label.casefold() not in name:continue
   b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
   if len(b)==4 and b[2]>b[0] and b[3]>b[1]:matches.append((0 if n.get('clickable')=='true' else 1,(b[2]-b[0])*(b[3]-b[1]),(b[0]+b[2])//2,(b[1]+b[3])//2))
  if matches:
   _,_,x,y=min(matches);adb('shell','input','tap',str(x),str(y));time.sleep(.65);return
  if scroll:adb('shell','input','swipe','390','1370' if attempt<4 else '600','390','600' if attempt<4 else '1370','350')
  time.sleep(.5)
 (out/'missing.xml').write_bytes(raw);raise AssertionError(label)
def back():adb('shell','input','keyevent','4');time.sleep(.65)
def nav(n):
 adb('shell','input','tap',str([76,228,390,552,704][n]),'1515');time.sleep(.8)
def start_record():
 global rec
 n=len(clips);path=f'/sdcard/demo-{n}.mp4';rec=sp.Popen(['adb','shell','screenrecord','--size','780x1688','--bit-rate','3500000','--time-limit','180',path],stdout=sp.DEVNULL,stderr=sp.DEVNULL);clips.append(path);time.sleep(1)
def stop_record():
 global rec
 if rec:
  try:adb('shell','pkill','-2','screenrecord')
  except Exception:pass
  try:rec.wait(timeout=12)
  except Exception:rec.terminate()
  rec=None
  time.sleep(1)
def chapter():stop_record();start_record()
adb('shell','wm','size','780x1688');adb('shell','wm','density','320')
adb('shell','settings','put','global','show_touches','1')
adb('shell','settings','put','secure','long_press_timeout','500')
adb('install','-r','apk/app-release.apk')
adb('shell','am','force-stop','com.android.launcher3')
adb('shell','am','start','-W','-n','dev.radquiz.preview/com.example.quizvocab2.MainActivity')
time.sleep(5)
start_record()
try:
 snap('01-login');tap('Continue with Apple');snap('02-home')
 tap('Review mode');snap('03-review-setup');tap('3 questions');tap('Start quiz');snap('04-review-question')
 tap('Save question');tap('Femur');snap('05-feedback');tap('Next',True);tap('Coronal');snap('05b-wrong-feedback');tap('Next',True);tap('Patella');tap('Finish',True);snap('06-results');tap('Back to home')
 nav(4);snap('07-saved');tap('Incorrect answers');snap('08-mistakes');nav(2)
 tap('Exam practice',True);snap('09-exam-setup');tap('Time limit');snap('10-timer-default');tap('5s');snap('11-timer-minimum');tap('60s');tap('3 questions');tap('Start quiz');snap('12-exam-question')
 tap('Femur');tap('Next',True);tap('Sagittal');tap('Next',True);tap('Pectoral girdle');tap('Finish',True);snap('14-exam-results');tap('Back to home')
 chapter()
 tap('Competitive',True);snap('15-competitive-setup');tap('3 questions');tap('Start quiz');snap('16-player-one')
 tap('Femur');tap('Next',True);tap('Sagittal');tap('Next',True);tap('Pectoral girdle');tap('Finish',True);snap('17-handoff');tap('Ready to play');snap('18-player-two')
 tap('Ulna');tap('Next',True);tap('Coronal');tap('Next',True);tap('Patella');tap('Finish',True);snap('19-competitive-results');tap('Back to home')
 nav(3);snap('20-leaderboard');tap('Week');time.sleep(1);tap('All Time');nav(0);snap('21-profile');tap('Statistics',True);snap('25-statistics');tap('Most missed',True);snap('26-targeted-review');back();back()
 chapter()
 nav(1);snap('22-question-bank');tap('Create question');snap('23-editor');tap('2 options',True);snap('23b-two-options');back()
 nav(2);tap('My quizzes',True);snap('41-my-quizzes');tap('Create quiz',True);snap('42-create-quiz');xy(.47,.15);adb('shell','input','text','Anatomy%spreview');back();tap('Which bone is located in the thigh',True);tap('Save quiz',True);snap('43-created-quiz');back()
 nav(2);tap('Competitive',True);tap('Online challenge',True);snap('27-online');tap('or sign in with email');snap('28-email');tap('Create account');snap('29-registration')
 log('Demo complete')
finally:
 stop_record()
 for i,path in enumerate(clips):
  try:adb('pull',path,str(out/f'clip-{i}.mp4'))
  except Exception as e:print(e)
 (out/'flutter.log').write_bytes(adb('logcat','-d','-s','flutter'))
