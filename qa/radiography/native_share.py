import subprocess as sp,time,re
from pathlib import Path
out=Path('native-qa');out.mkdir(exist_ok=True)
def adb(*args):return sp.check_output(['adb',*args],stderr=sp.STDOUT,timeout=20)
p=sp.Popen(['flutter','test','integration_test/group_native_test.dart','-d','emulator-5554','--reporter','expanded'])
seen=False
deadline=time.monotonic()+900
try:
 while p.poll() is None and time.monotonic()<deadline:
  try:
   state=adb('shell','dumpsys','activity','activities').decode(errors='replace')
   focus='\n'.join(x for x in state.splitlines() if 'mResumedActivity' in x or 'topResumedActivity' in x)
   if not seen and re.search(r'ChooserActivity|com.android.intentresolver',focus,re.I):
    time.sleep(.8)
    (out/'native-share-sheet.png').write_bytes(adb('exec-out','screencap','-p'))
    (out/'chooser-focus.txt').write_text(focus)
    seen=True
    adb('shell','input','keyevent','4')
  except (sp.SubprocessError,OSError) as exc:print(type(exc).__name__,flush=True)
  time.sleep(1)
 if p.poll() is None:raise AssertionError('Native test timed out')
 assert p.returncode==0,'Flutter device test failed'
 assert seen,'Native Android chooser not observed'
 print('PASS: native share chooser appeared and HTTPS clipboard value matched')
finally:
 if p.poll() is None:p.terminate()
