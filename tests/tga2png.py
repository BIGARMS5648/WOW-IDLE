#!/usr/bin/env python3
"""미리보기용: Assets 폴더의 TGA 를 PNG 로 바꿔 임시 폴더에 둔다 (브라우저는 TGA 를 못 읽는다)."""
import os, sys
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
for root, _, files in os.walk(src):
    for f in files:
        if f.lower().endswith(".tga"):
            rel = os.path.relpath(os.path.join(root, f), src)[:-4] + ".png"
            out = os.path.join(dst, rel)
            os.makedirs(os.path.dirname(out), exist_ok=True)
            Image.open(os.path.join(root, f)).convert("RGBA").save(out)
print("converted to", dst)
