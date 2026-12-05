"""Two independent AOSP emulator sessions, release APK, real Supabase authentication.
Never records the login form or writes credential values to evidence."""
import hashlib,json,os,re,subprocess as sp,time
from pathlib import Path
from xml.etree import ElementTree as ET
role=os.environ['QA_ROLE']
out=Path('e2e-evidence');out.mkdir(exist_ok=True)
email=os.environ['QA_EMAIL'];password=os.environ['QA_PASSWORD']
assert email and password,'Missing dedicated QA credentials'
# adb input text supports simple test-account passwords without shell escaping.
assert re.fullmatch(r'[A-Za-z0-9._+@%-]+',email) and re.fullmatch(r'[A-Za-z0-9]+',password),'Use dedicated QA account with alphanumeric password'
pkg='dev.radquiz.preview'
apk=Path('apk/app-release.apk')
events=[]
import sys
def on_fail(kind,value,tb):
 if events or role=='guest':
  try:
   if events:(out/'failure.png').write_bytes(adb('exec-out','screencap','-p'))
   raw=ET.tostring(dump(),encoding='unicode').replace(email,'[redacted]').replace(password,'[redacted]')
   (out/'failure-ui.xml').write_text(raw)
  except Exception:pass
 sys.__excepthook__(kind,value,tb)
sys.excepthook=on_fail
def adb(*args):
 p=sp.run(['adb',*args],capture_output=True,timeout=45)
 if p.returncode:raise RuntimeError('ADB operation failed: '+args[0])
 return p.stdout
def dump():
 for _ in range(3):
  try:
   adb('shell','uiautomator','dump','/sdcard/qa.xml')
   return ET.fromstring(adb('shell','cat','/sdcard/qa.xml'))
  except (ET.ParseError,RuntimeError):time.sleep(.5)
 raise AssertionError('No valid UI hierarchy')
def nodes():
 return list(dump().iter('node'))
def label(n):return ' '.join(dict.fromkeys(v for v in (n.get('text',''),n.get('content-desc',''),n.get('hint',''),n.get('hint-text','')) if v)).strip()
def bounds(n):
 b=list(map(int,re.findall(r'\d+',n.get('bounds',''))))
 return b if len(b)==4 and b[2]>b[0] and b[3]>b[1] else None
def click(n):
 x,y,x2,y2=bounds(n)
 adb('shell','input','tap',str((x+x2)//2),str((y+y2)//2));time.sleep(.7)
def swipe(up=True):
 adb('shell','input','swipe','390','1370' if up else '520','390','520' if up else '1370','400');time.sleep(.4)
def find(text,scroll=False,exact=False):
 for i in range(10 if scroll else 6):
  matches=[n for n in nodes() if bounds(n) and (label(n).casefold()==text.casefold() if exact else text.casefold() in label(n).casefold())]
  if matches:
   return min(matches,key=lambda n:(n.get('clickable')!='true',(bounds(n)[2]-bounds(n)[0])*(bounds(n)[3]-bounds(n)[1])))
  if scroll:swipe(i<5)
  time.sleep(.5)
 raise AssertionError('Control missing: '+text)
def tap(text,scroll=False,exact=False):click(find(text,scroll,exact))
def expand_invitation_code():
 # Flutter merges ExpansionTile semantics into its parent card on Android.
 # The actual failing capture has a clickable card ending in the View code line,
 # with separate Share and Copy controls. Tap the tile at the bottom of that
 # card rather than requiring an exact standalone accessibility label.
 for attempt in range(8):
  for n in nodes():
   b=bounds(n)
   if not b or n.get('clickable')!='true':continue
   lines=label(n).splitlines()
   if not any(line.strip() in ('View code','View link') for line in lines):continue
   x,y,x2,y2=b
   if y2-y>150:
    adb('shell','input','tap',str((x+x2)//2),str(y2-48))
   else:click(n)
   time.sleep(1)
   if re.search(r't-[0-9a-f]{24}',evidence()):return
  swipe(attempt<4)
 raise AssertionError('Invitation code not visible after expanding card')

def enter_field(text,value,scroll=False):
 # Flutter's floating label is not reliably exported as an Android accessibility label.
 # Use the editable node, then verify the entered title from the UI hierarchy.
 for i in range(8 if scroll else 1):
  all_nodes=nodes()
  fields=[n for n in all_nodes if n.get('class')=='android.widget.EditText' and bounds(n)]
  matching=[n for n in fields if text.casefold() in label(n).casefold()]
  if not matching and text=='Quiz title' and any('Group quiz' in label(n) for n in all_nodes):
   # Measured first group form: title is the first editable field below Group quiz.
   chips=[bounds(n) for n in all_nodes if 'Group quiz' in label(n) and bounds(n)]
   if chips:
    bottom=min(b[3] for b in chips)
    matching=[n for n in fields if bounds(n)[1]>=bottom]
    matching.sort(key=lambda n:bounds(n)[1])
    if not matching:
     # Measured screenshot at the fixed 780x1688 viewport; the text input is
     # immediately below the group chip and is validated by its entered text.
     y=bottom+65
     if 150<y<1500:
      adb('shell','input','tap','390',str(y));time.sleep(.6)
      adb('shell','input','text',value);adb('shell','input','keyevent','4');time.sleep(.6)
      if any(value in label(n) for n in nodes()):return
      raise AssertionError('Title value not present after measured field tap')
   if not matching and len(fields)==1:matching=fields
  if matching:
   click(matching[0]);adb('shell','input','text',value)
   adb('shell','input','keyevent','4');time.sleep(.6)
   if not any(value in label(n) for n in nodes()):raise AssertionError('Entered value not visible')
   return
  if scroll:swipe(i<4)
 raise AssertionError('Cannot identify field: '+text)
def snap(name):
 # Only called after login, with dedicated QA account labels.
 (out/(name+'.png')).write_bytes(adb('exec-out','screencap','-p'))
 events.append(name);(out/'journey.json').write_text(json.dumps(events,indent=2))
 print(name,flush=True);time.sleep(3)
def login():
 tap('or sign in with email')
 fields=[n for n in nodes() if n.get('class')=='android.widget.EditText' and bounds(n)]
 assert len(fields)>=2,'Login fields not visible'
 click(fields[0]);adb('shell','input','text',email);adb('shell','input','keyevent','4')
 fields=[n for n in nodes() if n.get('class')=='android.widget.EditText' and bounds(n)]
 click(fields[1]);adb('shell','input','text',password);adb('shell','input','keyevent','4')
 tap('Sign in',exact=True)
 time.sleep(2)
import atexit
record=None
record_index=0
def start_record():
 global record,record_index
 assert not any(n.get('class')=='android.widget.EditText' for n in nodes()), 'Refuse recording while editable login fields visible'
 record=sp.Popen(['adb','shell','screenrecord','--bit-rate','3500000','--time-limit','180',f'/sdcard/multiplayer-{record_index}.mp4'],stdout=sp.DEVNULL,stderr=sp.DEVNULL)
 time.sleep(1)
def stop_record():
 global record,record_index
 if record is None:return
 try:
  adb('shell','pkill','-2','screenrecord')
 except Exception:pass
 try:record.wait(timeout=15)
 except Exception:record.terminate()
 adb('pull',f'/sdcard/multiplayer-{record_index}.mp4',str(out/f'{role}-{record_index:02}.mp4'))
 record=None
 assert (out/f'{role}-{record_index:02}.mp4').stat().st_size>10000
 record_index+=1
atexit.register(stop_record)
def answers(options):
 tap('Start group quiz',True)
 for i,answer in enumerate(options):
  snap(role+'-question-'+str(i+1))
  tap(answer,True,True)
  if i<len(options)-1:time.sleep(.5)
 find('Quiz leaderboard',True)
 snap(role+'-ranking')
def evidence():
 return ' '.join(label(n) for n in nodes())
adb('shell','wm','size','780x1688');adb('shell','wm','density','320')
adb('install','-r',str(apk))
(out/'apk-sha256.txt').write_text(hashlib.sha256(apk.read_bytes()).hexdigest())
if role=='host':
 adb('shell','am','start','-W','-n',pkg+'/com.example.quizvocab2.MainActivity')
 time.sleep(4)
 tap('Continue with Apple')
 tap('Competitive',True)
 tap('Online challenge',True)
 login()
 find('My challenges');start_record();snap('host-my-challenges')
 tap('Create a challenge')
 snap('host-create-form')
 enter_field('Quiz title','Imaging-Class-'+os.environ['GITHUB_RUN_ID'],True)
 tap('3 questions',True,True)
 tap('Create challenge & generate link',True)
 snap('host-created')
 tap('Participants',True,True);snap('host-participants-before')
 tap('Challenge overview',True)
 tap('Invite classmates',True);snap('host-invitation-options')
 # Isolated backend: share a real, expiring invitation code, never a public shortener token.
 expand_invitation_code()
 match=re.search(r't-[0-9a-f]{24}',evidence())
 assert match,'Missing generated group invitation code'
 code=match.group(0)
 (out/'handoff.json').write_text(json.dumps({'code':code}))
 snap('host-expanded-code')
 tap('Share group link',True,True)
 snap('host-native-invitation')
 adb('shell','input','keyevent','4');time.sleep(1)
 find('Invite classmates',True)
 tap('Copy invitation link',True,True)
 snap('host-link-copied')
 stop_record();start_record()
 enter_field('Participant name','Alex',True)
 tap('Generate personal invite',True);snap('host-personal-invite-created')
 tap('Share personal invitation',True);snap('host-personal-invite-sheet')
 adb('shell','input','keyevent','4');time.sleep(1)
 tap('Challenge overview',True)
 answers(['Femur','Sagittal','Pectoral girdle'])
 find('3/3',True)
 snap('host-final-score');tap('Back to challenges',True);snap('host-history');stop_record()
 (out/'complete.txt').write_text('PASS host')
else:
 code=json.loads(Path('handoff/handoff.json').read_text())['code']
 assert re.fullmatch(r't-[0-9a-f]{24}',code)
 adb('shell','am','start','-W','-n',pkg+'/com.example.quizvocab2.MainActivity')
 time.sleep(4)
 tap('Continue with Apple')
 tap('Competitive',True)
 tap('Online challenge',True)
 login()
 find('My challenges');start_record()
 tap('Join challenge')
 enter_field('Invitation link or code',code,True)
 tap('Join challenge',True)
 find('You are invited!')
 if record is None:start_record()
 snap('guest-invitation')
 tap('Accept invitation')
 find('Start group quiz',True);snap('guest-accepted')
 answers(['Femur','Coronal','Patella'])
 find('1',True,True)
 find('2',True,True)
 # Require both scores on the actual ranking rows, not just participant counters.
 find('3/3',True);find('1/3',True)
 snap('guest-final-ranking');tap('Back to challenges',True);snap('guest-history');stop_record();start_record()
 tap('Online leaderboard',True,True);find('Top player',True);snap('guest-global-leaderboard')
 find('1',True,True);find('2',True,True)
 adb('shell','input','keyevent','4');time.sleep(1)
 adb('shell','input','keyevent','4');time.sleep(1)
 tap('Profile',True,True);tap('Online account and backup',True);tap('Edit profile',True);find('Choose profile photo',True);snap('guest-edit-profile');stop_record()
 (out/'complete.txt').write_text('PASS guest')
 print('PASS: independent Android guest accepted the real host invitation and both scores appeared',flush=True)
