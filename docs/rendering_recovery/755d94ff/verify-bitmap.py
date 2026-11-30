import sys
from PIL import Image
from pathlib import Path
dir=Path(sys.argv[1])
for f in ('original','swapped'):
 ref=Path('oracle',f+'.rgba').read_bytes()
 im=Image.open(dir/('initial-'+f+'-bitmap.png')).convert('RGBA')
 print(f,im.size,'bitmap exact',im.tobytes()==ref,flush=True)
 assert im.size==(64,32) and im.tobytes()==ref
