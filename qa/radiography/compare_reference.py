"""Measure RadQuiz screenshots against the SHA-verified full source reference."""
import argparse,hashlib,json
from pathlib import Path
import numpy as np
from PIL import Image
from skimage.metrics import structural_similarity
p=argparse.ArgumentParser()
p.add_argument('reference',type=Path)
p.add_argument('captures',type=Path)
p.add_argument('output',type=Path)
p.add_argument('--strict',action='store_true')
a=p.parse_args()
assert hashlib.sha256(a.reference.read_bytes()).hexdigest()=='6b4fcdd781b7d10031e3c2e9ed497ac9c271c45516d70f0e249c028c4b922ca9','Wrong reference bytes'
im=Image.open(a.reference).convert('RGB')
assert im.size==(1600,1200)
a.output.mkdir(parents=True,exist_ok=True)
boxes={'01-login':(75,135,520,1096),'02-home':(1082,106,1524,1064),'03-leaderboard':(579,121,1021,1079)}
size=(390,844)
results={}
for name,box in boxes.items():
 x=np.asarray(im.crop(box).resize(size,Image.Resampling.LANCZOS),dtype=np.float32)
 y=np.asarray(Image.open(a.captures/(name+'.png')).convert('RGB').resize(size,Image.Resampling.LANCZOS),dtype=np.float32)
 d=np.abs(x-y)
 mask=np.ones(x.shape[:2],dtype=bool)
 for yy in (slice(0,40),slice(-40,None)):
  for xx in (slice(0,40),slice(-40,None)):mask[yy,xx]=False
 rgb=100*np.mean(np.max(d,axis=2)[mask]<=16)
 ssim=100*structural_similarity(x[40:-40,10:-10],y[40:-40,10:-10],channel_axis=2,data_range=255)
 err=np.clip(np.max(d,axis=2)/100,0,1)
 heat=np.zeros_like(x);heat[:,:,0]=255*err;heat[:,:,1]=180*(1-err);heat[:,:,2]=45*(1-err);heat[~mask]=245
 Image.fromarray(heat.astype('uint8')).save(a.output/(name+'-heatmap.png'))
 results[name]={'pixel_match_rgb16_pct':round(float(rgb),2),'ssim_pct':round(float(ssim),2),'pass':bool(min(rgb,ssim)>=90)}
report={'minimum_pct':90,'target_pct':95,'metrics':results,'all_pass':all(x['pass'] for x in results.values()),'quiz_feedback':'not scored: no corresponding full reference states'}
(a.output/'metrics.json').write_text(json.dumps(report,indent=2))
print(json.dumps(report,indent=2))
if a.strict and not report['all_pass']:raise SystemExit(1)
