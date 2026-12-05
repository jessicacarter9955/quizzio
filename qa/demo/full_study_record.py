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
 return ' '.join(dict.fromkeys(n.get(k,'') for k in ('text','content-desc','hint','hint-text') if n.get(k,''))).strip()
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

def top():
 for _ in range(3):
  adb('shell','input','swipe','390','420','390','1450','350');time.sleep(.4)
def measured_field(name,value,x,y,screen):
 top()
 assert_visible(screen)
 # The Flutter multiline editor does not consistently publish an EditText node
 # to Android UIAutomator. Use the actual 780x1688 captured editor geometry.
 capture('before-'+re.sub(r'[^a-zA-Z0-9]','-',name))
 adb('shell','input','tap',str(x),str(y));time.sleep(1)
 adb('shell','input','text',value.replace(' ','%s'))
 time.sleep(.8);back();top();assert_visible(screen)
 capture('filled-'+re.sub(r'[^a-zA-Z0-9]','-',name))
def enter_named(name,value,fallback_y,screen):
 try:
  field(name,value)
 except AssertionError as exc:
  # Do not retry if the first entry was performed but inaccessible afterwards.
  if 'Editable field not found' not in str(exc):raise
  measured_field(name,value,390,fallback_y,screen)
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
 tap('Femur');capture('10a-exam-correct');tap('Next');tap('Coronal');capture('10b-exam-incorrect');tap('Next');tap('Pectoral girdle');tap('Finish');capture('11-exam-results')
 tap('Back to home');chapter();tap('Competitive');capture('12-competitive-setup')
 tap('3 questions');tap('Start quiz');capture('13-player-one')
 tap('Femur');capture('13a-player-one-correct');tap('Next');tap('Sagittal');tap('Next');tap('Pectoral girdle');tap('Finish');capture('14-handoff')
 tap('Ready to play');capture('15-player-two')
 tap('Ulna');capture('15a-player-two-incorrect');tap('Next');tap('Coronal');tap('Next');tap('Patella');tap('Finish');capture('16-duel-results')
 tap('Back to home');chapter();tap('Leaderboard');capture('17-leaderboard');tap('Week',True);capture('17b-week');tap('All Time',True);capture('17c-all-time')
 tap('Profile');capture('18-profile');tap('Statistics');capture('18b-statistics');tap('Memory & spaced repetition');capture('18c-memory');tap('See all');capture('18d-missed-review');back();back()

 chapter();tap('Question packs')
 capture('01-question-bank')
 tap('Create question');capture('02-editor')
 tap('2 options',True);capture('03-two-options')
 tap('3 options',True);capture('04-three-options')
 tap('2 options',True)
 # Fixed geometry measured on the failed run's real Android capture; all fields
 # are in the same form after restoring scroll to top. Save and reopen prove values.
 measured_field('Question','Which imaging technique uses echoes from sound waves',390,470,'Create question')
 measured_field('Option A','Ultrasound',390,875,'Create question')
 chapter()
 measured_field('Option B','CT',390,1060,'Create question')
 measured_field('Explanation','Ultrasound uses returning sound echoes',390,1450,'Create question')
 tap('Add to question bank');capture('05-question-saved')
 assert_visible('Question packs')
 chapter()
 tap('My quizzes');capture('06-my-quizzes')
 tap('Create quiz');capture('07-create-quiz')
 enter_named('Quiz name','Imaging essentials',312,'Create quiz')
 enter_named('Search question bank','Which imaging technique uses echoes from sound waves',975,'Create quiz')
 # The search field itself contains the same text as the result. Select the
 # checkable result, not the editable search input, and verify the actual count.
 question='Which imaging technique uses echoes from sound waves'
 for attempt in range(8):
  matches=[n for n in hierarchy() if question.casefold() in label_of(n).casefold() and box(n) and n.get('class')!='android.widget.EditText' and (n.get('checkable')=='true' or n.get('class')=='android.widget.CheckBox')]
  if matches:
   n=matches[0]
   if n.get('checked')!='true':
    x,y,x2,y2=box(n)
    adb('shell','input','tap',str((x+x2)//2),str((y+y2)//2));time.sleep(2)
   break
  adb('shell','input','swipe','390','1370','390','520','450');time.sleep(.8)
 else:
  raise AssertionError('Checkable question result not found: '+question)
 top()
 assert_visible('1 selected');capture('08-question-selected')
 tap('Save quiz');assert_visible('Imaging essentials');capture('09-created-quiz')
 chapter()
 tap('Practice quiz');capture('10-custom-quiz-setup')
 tap('Start quiz');assert_visible('Which imaging technique uses echoes from sound waves')
 capture('11-custom-quiz-question');tap('Ultrasound',True);capture('12-custom-feedback')
 tap('Finish');capture('13-custom-result');tap('Back to home')
 assert_visible('Imaging essentials')
 tap('Share quiz');capture('14-native-quiz-share');back()
 chapter()
 back();tap('Question packs');tap('Import question pack');capture('15-import-picker');back()
 tap("Let's Play");tap('My challenges');capture('16-online-sign-in');tap('or sign in with email');capture('17-empty-email-form');tap('Create account');capture('18-empty-registration')
 (out/'complete.txt').write_text('PASS: created, saved, practiced and shared a new quiz')
finally:
 stop_record()
 for i,path in enumerate(clips):
  adb('pull',path,str(out/f'clip-{i:02}.mp4'))
 (out/'flutter.log').write_bytes(adb('logcat','-d','-s','flutter'))
