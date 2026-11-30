# Decode the registered RGB PPMs using the same PNG/PPM library used for screenshots.
from PIL import Image
from pathlib import Path
import sys
for state in ('original','swapped','resized'):
    dim,color = ('192x96','swapped') if state == 'resized' else ('64x32',state)
    for source in ('producer-oracle', 'native-1', 'native-plain'):
        path = Path('native',source,state+'.ppm')
        image = Image.open(path).convert('RGBA')
        assert image.tobytes() == Path('reference',dim,color+'.rgba').read_bytes(), path
        print(path, image.size, 'all RGB samples matched')
