import subprocess as s, time, re, json
from pathlib import Path
from xml.etree import ElementTree as ET
out=Path('demo-output');out.mkdir(exist_ok=True)
clips=[];rec=None;events=[]
def adb(*args):return s.check_output(['adb',*args])
def capture(name):
 (out/(name+'.png')).write_bytes(adb('exec-out','screencap','-p'))
 events.append(name);(out/'journey.json').write_text(json.dumps(events,indent=2))
 print(name,flush=True);time.sleep(2.4)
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
def tap(label, exact=False):
 for attempt in range(5):
  adb('shell','uiautomator','dump','/sdcard/window.xml')
  raw=adb('shell','cat','/sdcard/window.xml')
  xml=ET.fromstring(raw); matches=[]
  for n in xml.iter('node'):
   text=' '.join((n.get('text',''),n.get('content-desc',''))).casefold()
   if (label.casefold()!=text.strip() if exact else label.casefold() not in text):continue
   bounds=re.findall(r'\d+',n.get('bounds',''))
   if len(bounds)!=4:continue
   x,y,x2,y2=map(int,bounds)
   if x2>x and y2>y:matches.append((0 if n.get('clickable')=='true' else 1,(x2-x)*(y2-y),(x+x2)//2,(y+y2)//2))
  if matches:
   _,_,x,y=min(matches)
   adb('shell','input','tap',str(x),str(y));time.sleep(2);return
  (out/('missing-'+re.sub(r'[^a-zA-Z0-9]','_',label)+'.xml')).write_bytes(raw)
  adb('shell','input','swipe','390','1370' if attempt<3 else '520','390','520' if attempt<3 else '1370','400')
  time.sleep(1)
 raise AssertionError('Visible control not found: '+label)
def back():
 adb('shell','input','keyevent','4');time.sleep(1)
def hierarchy():
 adb('shell','uiautomator','dump','/sdcard/window.xml')
 return list(ET.fromstring(adb('shell','cat','/sdcard/window.xml')).iter('node'))
def label_of(n):
 return ' '.join(n.get(k,'') for k in ('text','content-desc','hint','hint-text')).strip()
def box(n):
 b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
 return b if len(b)==4 and b[2]>b[0] and b[3]>b[1] else None
def field(label,value):
 for attempt in range(10):
  ns=hierarchy()
  fields=[n for n in ns if n.get('class')=='android.widget.EditText' and box(n)]
  matches=[n for n in fields if label.casefold() in label_of(n).casefold()]
  if not matches:
   captions=[box(n) for n in ns if box(n) and label_of(n).casefold()==label.casefold()]
   if captions:
    below=[n for n in fields if box(n)[1]>=captions[0][3]-4]
    matches=sorted(below,key=lambda n:box(n)[1])[:1]
  if not matches and label=='Quiz name' and fields:matches=sorted(fields,key=lambda n:box(n)[1])[:1]
  if matches:
   x,y,x2,y2=box(matches[0])
   adb('shell','input','tap',str((x+x2)//2),str((y+y2)//2));time.sleep(.6)
   adb('shell','input','text',value.replace(' ','%s'));back()
   if any(value.casefold() in label_of(n).casefold() for n in hierarchy()):return
   raise AssertionError('Field value not confirmed: '+label)
  adb('shell','input','swipe','390','1370' if attempt<5 else '520','390','520' if attempt<5 else '1370','400');time.sleep(.5)
 raise AssertionError('Editable field not found: '+label)
def assert_visible(label):
 if not any(label.casefold() in label_of(n).casefold() for n in hierarchy()):raise AssertionError('Missing expected content: '+label)
adb('shell','wm','size','780x1688');adb('shell','wm','density','320')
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
 tap('Next');tap('Coronal');capture('05b-incorrect-feedback');tap('Next');tap('Patella');tap('Finish');capture('06-review-results')
 tap('Back to home');tap('Saved questions');capture('07-saved-questions')
 tap('Incorrect answers');capture('08-incorrect-answers')
 chapter();tap("Let's Play");tap('Exam practice');capture('09-exam-setup');tap('Time limit');capture('09b-timer-settings');tap('5s',True);capture('09c-minimum-timer');tap('60s',True)
 tap('3 questions');tap('Start quiz');capture('10-exam-question')
 tap('Femur');tap('Next');tap('Sagittal');tap('Next');tap('Pectoral girdle');tap('Finish');capture('11-exam-results')
 tap('Back to home');chapter();tap('Competitive');capture('12-competitive-setup')
 tap('3 questions');tap('Start quiz');capture('13-player-one')
 tap('Femur');tap('Next');tap('Sagittal');tap('Next');tap('Pectoral girdle');tap('Finish');capture('14-handoff')
 tap('Ready to play');capture('15-player-two')
 tap('Ulna');tap('Next');tap('Coronal');tap('Next');tap('Patella');tap('Finish');capture('16-duel-results')
 tap('Back to home');chapter();tap('Leaderboard');capture('17-leaderboard');tap('Week',True);capture('17b-week');tap('All Time',True);capture('17c-all-time')
 tap('Profile');capture('18-profile');tap('Statistics');capture('18b-statistics');tap('Memory & spaced repetition');capture('18c-memory');tap('See all');capture('18d-missed-review');back();back()
 chapter()
 tap('Question packs');capture('19-question-bank')
 tap('Create question');capture('20-question-editor');tap('2 options',True);capture('21-two-options')
 tap('3 options',True);capture('21b-three-options');tap('2 options',True)
 field('Question','Which modality uses sound waves')
 field('Option A','Ultrasound')
 field('Option B','CT')
 field('Explanation','Ultrasound uses high frequency sound waves')
 capture('21c-filled-question')
 tap('Add to question bank');capture('22-question-saved')
 chapter()
 tap('My quizzes');capture('23-my-quizzes');tap('Create quiz');capture('24-create-quiz')
 field('Quiz name','Imaging essentials')
 field('Search question bank','Which modality uses sound waves')
 tap('Which modality uses sound waves');capture('25-custom-question-selected')
 tap('Save quiz');assert_visible('Imaging essentials');capture('26-created-quiz')
 tap('Practice quiz');capture('27-custom-quiz-setup');tap('Start quiz');assert_visible('Which modality uses sound waves')
 capture('28-custom-quiz-question');tap('Ultrasound',True);capture('29-custom-feedback');tap('Finish');capture('30-custom-result');tap('Back to home')
 tap('Share quiz');capture('31-quiz-sharing');back()
 chapter()
 back();tap('Question packs');capture('32-question-packs');tap('Import question pack');capture('33-import-file-picker');back()
 tap("Let's Play");tap('My challenges');capture('34-online-sign-in');tap('or sign in with email');capture('35-empty-email-form');tap('Create account');capture('36-empty-registration')
 (out/'complete.txt').write_text('PASS: recorded Android UI journey')
finally:
 stop_record()
 for i,path in enumerate(clips):
  adb('pull',path,str(out/f'clip-{i:02}.mp4'))
 (out/'flutter.log').write_bytes(adb('logcat','-d','-s','flutter'))
