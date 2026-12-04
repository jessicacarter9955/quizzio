import subprocess as s, time, re, json
from pathlib import Path
from xml.etree import ElementTree as ET
out=Path('demo-output');out.mkdir(exist_ok=True)
clips=[];rec=None;events=[]
def adb(*args):return s.check_output(['adb',*args])
def capture(name):
 (out/(name+'.png')).write_bytes(adb('exec-out','screencap','-p'))
 events.append(name);(out/'journey.json').write_text(json.dumps(events,indent=2))
 print(name,flush=True)
def start_record():
 global rec
 path=f'/sdcard/radquiz-demo-{len(clips):02}.mp4'
 rec=s.Popen(['adb','shell','screenrecord','--bit-rate','3500000','--time-limit','180',path],stdout=s.DEVNULL,stderr=s.DEVNULL)
 clips.append(path);time.sleep(1)
def stop_record():
 global rec
 if rec:
  try:adb('shell','pkill','-2','screenrecord')
  except Exception:pass
  try:rec.wait(timeout=12)
  except Exception:rec.terminate()
  rec=None;time.sleep(1)
def chapter():stop_record();start_record()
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
  adb('shell','input','swipe','500','1750','500','650','400')
  time.sleep(1)
 raise AssertionError('Visible control not found: '+label)
adb('install','-r','apk/app-release.apk')
adb('shell','am','start','-W','-n','dev.radquiz.preview/com.example.quizvocab2.MainActivity')
time.sleep(4)
adb('shell','settings','put','global','show_touches','1')
start_record()
capture('01-login')
try:
 tap('Continue with Apple');capture('02-home')
 tap('Review mode');capture('03-review-setup')
 tap('3 questions');tap('Start quiz');capture('04-review-question')
 tap('Save question');tap('Femur');capture('05-review-feedback')
 tap('Next');tap('Coronal');tap('Next');tap('Patella');tap('Finish');capture('06-review-results')
 tap('Back to home');tap('Saved questions');capture('07-saved-questions')
 tap('Incorrect answers');capture('08-incorrect-answers')
 tap("Let's Play");tap('Exam practice');capture('09-exam-setup')
 tap('3 questions');tap('Start quiz');capture('10-exam-question')
 tap('Femur');tap('Next');tap('Sagittal');tap('Next');tap('Pectoral girdle');tap('Finish');capture('11-exam-results')
 tap('Back to home');chapter();tap('Competitive');capture('12-competitive-setup')
 tap('3 questions');tap('Start quiz');capture('13-player-one')
 tap('Femur');tap('Next');tap('Sagittal');tap('Next');tap('Pectoral girdle');tap('Finish');capture('14-handoff')
 tap('Ready to play');capture('15-player-two')
 tap('Ulna');tap('Next');tap('Coronal');tap('Next');tap('Patella');tap('Finish');capture('16-duel-results')
 tap('Back to home');tap('Leaderboard');capture('17-leaderboard')
 tap('Profile');capture('18-profile');tap('Statistics');capture('18b-statistics');adb('shell','input','keyevent','4');time.sleep(1)
 chapter()
 tap('Question packs');capture('19-question-bank')
 tap('Create question');capture('20-question-editor');tap('2 options');capture('21-two-options');adb('shell','input','keyevent','4');time.sleep(1)
 tap("Let's Play");tap('My quizzes');capture('22-my-quizzes');tap('Create quiz');capture('23-create-quiz');adb('shell','input','keyevent','4');time.sleep(1);adb('shell','input','keyevent','4');time.sleep(1)
 tap('My challenges');capture('24-online-login');tap('or sign in with email');capture('25-email-login')
 (out/'complete.txt').write_text('PASS: recorded Android UI journey')
finally:
 stop_record()
 for i,path in enumerate(clips):
  try:adb('pull',path,str(out/f'clip-{i:02}.mp4'))
  except Exception as e:print(e)
 (out/'flutter.log').write_bytes(adb('logcat','-d','-s','flutter'))
