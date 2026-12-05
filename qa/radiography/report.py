from pathlib import Path
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4
from reportlab.lib.utils import ImageReader
from PIL import Image
import os
p=Path('qa-output')
files=sorted(p.glob('*.png'))
expected=50
assert files,'Missing real captures'
c=canvas.Canvas(str(p/'RadQuiz-visual-QA.pdf'),pagesize=A4)
w,h=A4
c.setFillColorRGB(.32,.39,.87);c.rect(0,h-125,w,125,fill=1,stroke=0)
c.setFillColorRGB(1,1,1);c.setFont('Helvetica-Bold',28);c.drawString(35,h-50,'Radiology Trivia')
c.setFont('Helvetica',14);c.drawString(35,h-78,'Functional and visual QA')
c.setFillColorRGB(.13,.17,.24);c.setFont('Helvetica-Bold',17);c.drawString(35,h-160,f'{len(files)} / {expected} real UI captures')
c.setFont('Helvetica',11)
for i,line in enumerate(['Global login-style blue gradient on every app screen.','Exam: optional timer, solutions only at submission.','Competitive: two-player local match, same questions, timed.','Default 60 seconds; minimum 5 seconds per question.','Online matches and explicit cloud backups use isolated Supabase RPC; device E2E pending.','Evidence: Flutter widget renderer; not a physical device.','Commit: '+os.environ.get('GITHUB_SHA','local')[:12]]):
 c.drawString(35,h-195-i*22,line)
c.showPage()
for f in files:
 c.setFillColorRGB(.32,.39,.87);c.rect(0,h-76,w,76,fill=1,stroke=0)
 c.setFillColorRGB(1,1,1);c.setFont('Helvetica-Bold',18);c.drawString(35,h-35,f.stem.replace('-',' ').title())
 c.setFont('Helvetica',9);c.drawString(35,h-55,('Actual Flutter render / test API fixture | ' if (30<=int(f.stem.split('-')[0])<=37 or int(f.stem.split('-')[0]) in (47,48)) else 'Actual Flutter widget render | ')+os.environ.get('GITHUB_SHA','local')[:12])
 im=Image.open(f);scale=min((w-70)/im.width,(h-125)/im.height)
 c.drawImage(ImageReader(im),(w-im.width*scale)/2,25,width=im.width*scale,height=im.height*scale)
 c.showPage()
c.save()
assert len(files)==expected, f'Incomplete capture coverage: {len(files)}/{expected}'
