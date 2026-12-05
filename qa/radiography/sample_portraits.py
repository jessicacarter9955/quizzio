#!/usr/bin/env python3
"""Licensed Pexels stock portraits for explicitly labeled example students only."""
from pathlib import Path
import urllib.request,io
from PIL import Image,ImageOps
ids=[11592111,19456424,20709195,16663566,18222929,33246842,36713166,20522618]
folder=Path('assets/images');folder.mkdir(parents=True,exist_ok=True)
for i,n in enumerate(ids):
 target=folder/f'rad_sample_{i}.jpg'
 if target.exists() and target.stat().st_size>1000:continue
 url=f'https://images.pexels.com/photos/{n}/pexels-photo-{n}.jpeg?auto=compress&cs=tinysrgb&w=480'
 req=urllib.request.Request(url,headers={'User-Agent':'RadiologyTrivia/1.0'})
 with urllib.request.urlopen(req,timeout=30) as resp: data=resp.read(4_000_000)
 im=ImageOps.exif_transpose(Image.open(io.BytesIO(data))).convert('RGB')
 im=ImageOps.fit(im,(256,256),method=Image.Resampling.LANCZOS,centering=(.5,.36))
 im.save(target,'JPEG',quality=92,optimize=True)
 print(n,im.size,target.stat().st_size)
