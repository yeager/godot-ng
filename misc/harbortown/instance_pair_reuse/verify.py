#!/usr/bin/env python3
"""Compare paired lifecycle output, including RGB even when alpha is zero."""
import argparse
import json
from pathlib import Path
from PIL import Image

STAGES = ['initial', 'moved', 'volumes-moved', 'hidden', 'restored', 'masked',
          'resized', 'replaced-custom', 'custom-cleared', 'freed-recreated',
          'crossed-boundaries']


def verify(before, after):
    traces = []
    for directory in (before, after):
        trace = json.loads((directory / 'trace.json').read_text())
        if [row['stage'] for row in trace] != STAGES:
            raise ValueError(f'Incomplete or reordered lifecycle trace: {directory}')
        if any(row['draws'] <= 0 or row['primitives'] <= 0 for row in trace):
            raise ValueError(f'Empty rendering counters: {directory}')
        traces.append(trace)
    if traces[0] != traces[1]:
        raise ValueError('Native draw/primitive counters differ')
    for stage in STAGES:
        pixels = []
        for directory in (before, after):
            with Image.open(directory / (stage + '.png')) as image:
                if image.size != (640, 480):
                    raise ValueError(f'Wrong dimensions: {directory}/{stage}.png')
                pixels.append(image.convert('RGBA').tobytes())
        if pixels[0] != pixels[1]:
            changed = sum(pixels[0][i:i+4] != pixels[1][i:i+4]
                          for i in range(0, len(pixels[0]), 4))
            raise ValueError(f'{stage}: {changed} differing RGBA pixels')
    # Detect a static/empty capture sequence independently of paired equality.
    for directory in (before, after):
        with Image.open(directory / 'initial.png') as initial, Image.open(directory / 'moved.png') as moved:
            if initial.convert('RGBA').tobytes() == moved.convert('RGBA').tobytes():
                raise ValueError(f'Object movement did not change the image: {directory}')
    print(f'PASS: {len(STAGES)} lifecycle stages, strict RGBA pixels and native counters')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('before', type=Path)
    parser.add_argument('after', type=Path)
    args = parser.parse_args()
    verify(args.before, args.after)
