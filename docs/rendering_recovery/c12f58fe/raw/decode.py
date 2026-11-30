# Lossless PNG crop / WebGPU byte-transport boundary. Pixel comparisons use Tower.
import sys, json, math
from PIL import Image, ImageChops
from pathlib import Path
entry, prefix, tmp = json.loads(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
w,h = entry['canvas']
s = entry['dpr']
x,y = [v*s for v in entry['css'][:2]]
def rgb(path, data):
    (tmp/path).write_bytes(data.convert('RGB').tobytes())
def coords(v):
    return math.floor(v+0.5)
def emit(kind, im, base):
    bx, by = base
    left,top = bx+coords(x),by+coords(y)
    # Compare the nominal crop and its nearest vertical alternatives. Preserve image bounds.
    offsets = [0,-1,1] if s==1.5 else [0]
    for dy in offsets:
        start=top+dy
        if not (0<=left<=im.width-w and 0<=start<=im.height-h): continue
        piece=im.crop((left,start,left+w,start+h))
        name=kind+str(dy)+'.rgb'
        rgb(name,piece)
        print(kind,dy,left,start,w,h,*piece.getchannel('A').getextrema() if 'A' in piece.getbands() else (255,255),name)
def border(im):
    # Take the distinctive solid header border from outside the canvas,
    # independently on each capture. Require the same full-width run.
    import numpy as np
    a=np.asarray(im.convert('RGB'))
    iy,ix=np.where(np.all(a==[73,80,78],axis=2))
    rows,counts=np.unique(iy,return_counts=True)
    idx=counts.argmax()
    row=rows[idx]
    cols=ix[iy==row]
    assert cols.size>=890*s and cols[-1]-cols[0]+1==cols.size
    return int(cols[0]),int(row),int(cols.size)
page=Image.open(str(prefix)+'.png')
out=Image.open(str(prefix)+'.output.png')
if not entry['fullscreen']:
    p=border(page); o=border(out)
    assert p[2]==o[2]
    base=(o[0]-p[0],o[1]-p[1])
else:
    # Fullscreen page viewport is bottom aligned below the Chromium flag banner.
    assert page.width==out.width and page.height<=out.height
    base=(0,out.height-page.height)
emit('page',page,(0,0))
emit('output',out,base)
f=Path(str(prefix)+'.texels')
if f.is_file():
    data=f.read_bytes()
    assert len(data)==w*h*4
    mode={'rgba8unorm':'RGBA','bgra8unorm':'BGRA'}[entry['format']]
    im=Image.frombytes('RGBA',(w,h),data,'raw',mode)
    amin,amax=im.getchannel('A').getextrema()
    rgb('texture.rgb',im)
    print('texture',0,0,0,w,h,amin,amax,'texture.rgb')
