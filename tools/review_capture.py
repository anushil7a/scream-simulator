"""Offline Studio evidence checks. Run with py -3.13."""
import argparse
import json
import math
from pathlib import Path
import statistics

import cv2
import numpy as np


def compare(before, after, output):
    left, right = [cv2.imdecode(np.fromfile(p, dtype=np.uint8), cv2.IMREAD_COLOR)
                   for p in (before, after)]
    if left is None or right is None or left.shape != right.shape:
        raise ValueError('Unreadable or mismatched capture sizes')
    if output.resolve() in (before.resolve(), after.resolve()):
        raise ValueError('Preserve source screenshots')
    delta = cv2.absdiff(left, right).max(axis=2)
    changed = delta > 24
    marked = right.copy()
    marked[changed] = (0, 0, 255)
    output.parent.mkdir(parents=True, exist_ok=True)
    cv2.imencode('.png', marked)[1].tofile(output)
    glare = [float((cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY) >= 248).mean())
             for frame in (left, right)]
    return {'changed_pixels': int(changed.sum()), 'changed_fraction': float(changed.mean()),
            'bright_fraction': glare, 'review': bool(changed.any())}


def layout(path):
    # Supply mutually exclusive, visible screen rectangles in viewport pixels.
    data = json.loads(path.read_text(encoding='utf-8-sig'))
    width, height = data['viewport']
    if min(width, height) <= 0 or not data['boxes']:
        raise ValueError('Expected visible boxes and a positive viewport')
    issues = []
    seen = {}
    for name, (x, y, w, h) in data['boxes'].items():
        if not (0 <= x < x+w <= width and 0 <= y < y+h <= height):
            issues.append([name, 'clipped or empty'])
        for other, (a, b, c, d) in seen.items():
            if x < c and y < d and x+w > a and y+h > b:
                issues.append([name, other, 'overlap'])
        seen[name] = x, y, x+w, y+h
    return {'issues': issues, 'review': bool(issues)}


def benchmark(path):
    data = json.loads(path.read_text(encoding='utf-8-sig'))
    target = {'desktop': 60, 'console': 60, 'tablet': 60, 'phone': 60, 'low-end-phone': 30}[data['profile']]
    if not all(data.get(k) for k in ('scene', 'device', 'graphics', 'workload', 'build')):
        raise ValueError('Missing benchmark context')
    samples = data['frame_ms']
    if len(samples) < 300 or not all(type(t) in (int, float) and math.isfinite(t) and t > 0 for t in samples):
        raise ValueError('Need at least 300 positive frame times')
    p95 = statistics.quantiles(samples, n=100, method='inclusive')[94]
    return {'mean_fps': 1000 / statistics.mean(samples), 'p95_ms': p95, 'target': target,
            'review': p95 > 1000 / target}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_subparsers(dest='mode', required=True)
    diff = modes.add_parser('compare')
    for key in ('before', 'after', 'output'):
        diff.add_argument(key, type=Path)
    for key in ('layout', 'benchmark'):
        modes.add_parser(key).add_argument('path', type=Path)
    args = parser.parse_args()
    if args.mode == 'compare':
        result = compare(args.before, args.after, args.output)
    elif args.mode == 'layout':
        result = layout(args.path)
    else:
        result = benchmark(args.path)
    print(json.dumps(result))
    raise SystemExit(int(result['review']))
