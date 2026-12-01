#!/usr/bin/env python3
"""포에버 클라이언트의 공식 UI 소스(Blizzard_APIDocumentationGenerated)에서
위젯 메서드 목록을 추출해 tests/api_methods.lua 로 저장한다.

사용법: python3 gen_api.py <wow-ui-source/Interface/AddOns/Blizzard_APIDocumentationGenerated>
"""
import re, sys, os, glob

src = sys.argv[1]
out = {}
for path in sorted(glob.glob(os.path.join(src, "*.lua"))):
    text = open(path, encoding="utf8", errors="replace").read()
    m = re.search(r'^\tName = "(\w+)",\n\tType = "ScriptObject"', text, re.M)
    if not m:
        continue
    name = m.group(1)
    funcs = re.findall(r'^\t\t\tName = "(\w+)",\n\t\t\tType = "Function"', text, re.M)
    out.setdefault(name, set()).update(funcs)

with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "api_methods.lua"), "w") as f:
    f.write("-- 자동 생성 파일 (gen_api.py). 포에버 1.60.1 위젯 API 메서드 목록\nreturn {\n")
    for name in sorted(out):
        f.write('  %s = { %s },\n' % (name, ", ".join('"%s"' % x for x in sorted(out[name]))))
    f.write("}\n")
print(len(out), "script objects;", sum(len(v) for v in out.values()), "methods")
print(sorted(out))
