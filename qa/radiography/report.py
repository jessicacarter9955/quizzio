from pathlib import Path
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4
from reportlab.lib.utils import ImageReader
from PIL import Image
import os
p=Path('qa-output')
files=sorted(p.glob('*.png'))
assert len(files)==5, 'Missing real captures'
c=canvas.Canvas(str(p/'RadQuiz-visual-QA.pdf'),pagesize=A4)
w,h=A4
for f in files:
 c.setFont('Helvetica-Bold',18);c.drawString(35,h-40,f.stem)
 c.setFont('Helvetica',9);c.drawString(35,h-58,'Actual Flutter widget render | '+os.environ.get('GITHUB_SHA','local')[:12])
 im=Image.open(f);scale=min((w-70)/im.width,(h-110)/im.height)
 c.drawImage(ImageReader(im),(w-im.width*scale)/2,35,width=im.width*scale,height=im.height*scale)
 c.showPage()
c.save()
