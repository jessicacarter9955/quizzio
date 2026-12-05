from pathlib import Path
import subprocess as sp
out=Path('client-output');out.mkdir(exist_ok=True)
assert Path('demo-output/complete.txt').is_file(), 'No complete authoring journey'
prior=next(Path('prior-study').rglob('clip-00.mp4')).parent
segments=[
 (prior/'clip-00.mp4',0,78.5,'Review - feedback and saved questions'),
 (prior/'clip-01.mp4',4,32,'Exam - optional timing'),
 (prior/'clip-01.mp4',70,8,'Exam - final result'),
 (prior/'clip-02.mp4',5,17,'Competitive - two students'),
 (prior/'clip-02.mp4',49,6,'Competitive - player handoff'),
 (prior/'clip-02.mp4',86,6,'Competitive - winner'),
 (prior/'clip-03.mp4',5,55,'Leaderboard, progress and memory'),
]
for f in sorted(Path('demo-output').glob('clip-*.mp4')):
 segments.append((f,0,None,'Create, practice and share your own quiz'))
host=next(Path('multiplayer').rglob('host.mp4'))
guest=next(Path('multiplayer').rglob('guest.mp4'))
segments.extend([(host,0,20,'Online multiplayer - Phone 1 / Host'),(host,23,13,'Phone 1 - share the HTTPS invitation'),(host,40,17,'Phone 1 - completes the challenge'),(guest,0,None,'Phone 2 / Guest - accepts and plays; shared ranking')])
for i,(p,start,dur,label) in enumerate(segments):
 dst=out/f'part-{i:02}.mp4'
 cmd=['ffmpeg','-v','error','-y','-ss',str(start),'-i',str(p)]
 if dur is not None:cmd+=['-t',str(dur)]
 cmd+=['-vf',f"fps=25,scale=780:1688,setsar=1,pad=780:1752:0:64:color=0x172b52,drawtext=text='{label}':fontcolor=white:fontsize=26:x=(w-tw)/2:y=18",'-an','-c:v','libx264','-preset','veryfast','-crf','20','-pix_fmt','yuv420p',str(dst)]
 sp.run(cmd,check=True)
(out/'concat.txt').write_text(''.join(f"file 'part-{i:02}.mp4'\n" for i in range(len(segments))))
final=out/'Radiology_Full_Client_Walkthrough.mp4'
sp.run(['ffmpeg','-v','error','-y','-f','concat','-safe','0','-i',str(out/'concat.txt'),'-c','copy','-movflags','+faststart',str(final)],check=True)
sp.run(['ffmpeg','-v','error','-i',str(final),'-f','null','-'],check=True)
sp.run(['ffprobe','-v','error','-show_entries','format=duration,size','-of','json',str(final)],check=True)
for f in out.glob('part-*.mp4'):f.unlink()
