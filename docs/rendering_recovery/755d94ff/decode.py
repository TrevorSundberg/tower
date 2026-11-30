# PNG/Wayland boundary, reuses the 9097c83c heading registration.
from pathlib import Path
from PIL import Image, ImageChops
import sys,json,math,hashlib
tag=Path(sys.argv[1])
rnd=lambda a:math.floor(a+0.5)
oracle={f:Path('oracle',f+'.rgba').read_bytes() for f in ('original','swapped')}
fail=False
for stage in (sys.argv[2:] or ('initial','moved','resized','returned')):
 for frame in oracle:
  key=stage+'-'+frame
  rec=json.loads((tag/(key+'.json')).read_text()); s=rec['dpr']
  def im(suffix):return Image.open(tag/(key+suffix+'.png')).convert('RGBA')
  client,output=im(''),im('-output')
  x,y=(rnd(rec['rect'][k]*s) for k in ('x','y'))
  u,v=rnd(32*s),rnd(36*s); w,h=rnd(220*s),rnd(29*s)
  head=client.crop((u,v,u+w,v+h))
  rows=[head.crop((0,k,w,k+1)).tobytes() for k in range(h)]
  k=max(range(h),key=lambda i:len(set(rows[i]))); needle=rows[k];assert len(set(needle))>8
  data=output.tobytes();pos=-1;hits=[]
  while (pos:=data.find(needle,pos+1))>=0:
   if pos%4:continue
   hy,hx=divmod(pos//4,output.width);hy-=k
   if output.crop((hx,hy,hx+w,hy+h)).tobytes()==head.tobytes():hits.append([hx-u,hy-v])
  r=rec['window']['rect'];o=rec['output']; scale=o['scale']
  ox=(r['x']-o['rect']['x'])*scale;oy=(r['y']-o['rect']['y']+r['height']-rec['inner'][1])*scale
  got={'frame':key,'swayId':rec['window']['id'],'output':o['name'],'swayScale':scale,'dpr':s,'backing':rec['backing'],'pre':rec['pre'],'geometryEstimate':[ox,oy],'headingOrigin':hits,'clientOrigin':[x,y],'clientSize':client.size,'outputSize':output.size,'placed':len(hits)==1}
  def compare(buf,which):
   expected=oracle[which]
   return sum(a!=b for a,b in zip(memoryview(buf).cast('I'),memoryview(expected).cast('I'),strict=True))
  raw=(tag/(key+'.'+rec['format'])).read_bytes()
  assert len(raw)==16384
  mode={'rgba8unorm':'RGBA','bgra8unorm':'BGRA'}[rec['format']]
  mapped=Image.frombytes('RGBA',(64,64),raw,'raw',mode).tobytes()
  got['mapped']=[compare(mapped[:8192],'original'),compare(mapped[8192:],'swapped')]
  # Lossless nominal RGBA crops. White margin verifies the full colored extent.
  def check(surface,px,py):
   assert px>0 and py>0 and px+64<surface.width and py+32<surface.height
   crop=surface.crop((px,py,px+64,py+32))
   area=surface.crop((px-1,py-1,px+65,py+33)).convert('RGB')
   return {'different':compare(crop.tobytes(),frame),'origin':[px,py],'extentIn66x34':ImageChops.difference(area,Image.new('RGB',area.size,'white')).getbbox(),'alpha':crop.getchannel('A').getextrema()}
  got['client']=check(client,x,y)
  if hits: got['desktop']=check(output,hits[0][0]+x,hits[0][1]+y)
  good=lambda g:g['different']==0 and g['extentIn66x34']==(1,1,65,33)
  got['pass']=good(got['client']) and len(hits)==1 and good(got['desktop']) and got['mapped']==[0,0] and rec['backing']==[64,32] and s==scale and rec['visual']==[1,0,0] and rec['error']=='' and rec['frame']==frame and output.size==(o['current_mode']['width'],o['current_mode']['height'])
  fail |= not got['pass'];print(json.dumps(got),flush=True)
sys.exit(int(fail))
