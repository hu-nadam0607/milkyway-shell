#!/usr/bin/env python3
"""Redraws the shadow of the screen frame (assets/frameshadow.png). Only needed to change how it looks.
Usage: make_frame_shadow.py [strength=0.36] [width=14]   (14 is the maximum width)"""
import math, os, sys
from PIL import Image
A = float(sys.argv[1]) if len(sys.argv) > 1 else 0.36
R = float(sys.argv[2]) if len(sys.argv) > 2 else 14.0
RADIUS, S = 14.0, 58          # TopBar.innerR; 28 + 2 + 28 pixels
im = Image.new("RGBA", (S, S)); px = im.load()
for y in range(S):
    for x in range(S):
        qx, qy = (abs(v + 0.5 - S / 2) - S / 2 + RADIUS for v in (x, y))
        d = RADIUS - math.hypot(max(qx, 0), max(qy, 0)) - min(max(qx, qy), 0)
        f = max(0.0, min(1.0, 1 - d / R))
        px[x, y] = (0, 0, 0, round(255 * A * f * f * max(0.0, min(1.0, d + 0.5))))
im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../assets/frameshadow.png"), optimize=True)
