# PNG / Sway IPC boundary adapted from 755d94ff's decode.py and c05b6977 geometry.
import json, sys, re
from pathlib import Path
from PIL import Image
folder = Path(sys.argv[1])
for geom in sorted(folder.glob('*.geometry')):
    key = geom.stem
    rect = json.loads(geom.read_text())
    panel = 'HEADLESS-2' if key.startswith(('moved-', 'resized-')) else 'HEADLESS-1'
    outputs = json.loads(geom.with_suffix('.outputs').read_text())
    out, = (output for output in outputs if output['name'] == panel and output['active'])
    assert out['transform'] == 'normal'
    scale, o, r, c = out['scale'], out['rect'], rect['rect'], rect['window_rect']
    assert rect['focused'] and rect['visible']
    size = (c['width'], c['height'])
    origin = ((r['x'] + c['x'] - o['x']) * scale, (r['y'] + c['y'] - o['y']) * scale)
    logical = re.search(r'logical=(\d+)x(\d+)', geom.with_suffix('.sdl').read_text())
    drawable = re.search(r'drawable=(\d+)x(\d+)', geom.with_suffix('.sdl').read_text())
    chain = re.search(r'swapchain_width=(\d+) swapchain_height=(\d+)',geom.with_suffix('.chain').read_text())
    assert tuple(map(int, logical.groups())) == size
    extent = tuple(map(int, chain.groups()))
    assert extent == tuple(map(int, drawable.groups())) == tuple(s * scale for s in size)
    assert all(v == int(v) for v in origin)
    x, y = map(int, origin)
    w, h = extent
    with Image.open(geom.with_suffix('.png')) as im:
        assert im.size == (out['current_mode']['width'], out['current_mode']['height'])
        assert 0 <= x < x+w <= im.width and 0 <= y < y+h <= im.height
        crop = im.crop((x,y,x+w,y+h)).convert('RGBA')
        geom.with_suffix('.rgba').write_bytes(crop.tobytes())
        print(key, panel, scale, out['scale_filter'], im.size, (x,y), extent, im.mode)
