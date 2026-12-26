"""Static checks without a Dart toolchain: brackets, local imports, undefined local files."""
import os, re, sys

root = 'lib'
bad = 0
pairs = {')': '(', ']': '[', '}': '{'}

def strip(src):
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith('//', i):
            while i < n and src[i] != '\n': i += 1
        elif src.startswith('/*', i):
            j = src.find('*/', i + 2); i = n if j < 0 else j + 2
        elif src.startswith("'''", i) or src.startswith('"""', i):
            q = src[i:i+3]; j = src.find(q, i + 3); i = n if j < 0 else j + 3
        elif c in '\'"':
            raw = i > 0 and src[i-1] == 'r'
            j = i + 1
            while j < n and src[j] != c:
                if src[j] == '\\' and not raw: j += 1
                if src[j] == '\n': break
                j += 1
            i = j + 1
        else:
            out.append(c); i += 1
    return ''.join(out)

files = []
for d, _, fs in os.walk('.'):
    if d.startswith('./.') : continue
    for f in fs:
        if f.endswith('.dart'): files.append(os.path.join(d, f))

for f in files:
    src = open(f).read()
    code = strip(src)
    st = []
    for ln, line in enumerate(code.split('\n'), 1):
        for ch in line:
            if ch in '([{': st.append((ch, ln))
            elif ch in ')]}':
                if not st or st[-1][0] != pairs[ch]:
                    print(f'{f}:{ln}: unmatched {ch}'); bad += 1; st = []; break
                st.pop()
    if st:
        print(f'{f}: unclosed {st[-1][0]} from line {st[-1][1]}'); bad += 1
    for m in re.finditer(r"^import '([^']+)'", src, re.M):
        path = m.group(1)
        if path.startswith('package:euvi_tracker/'):
            t = os.path.join('lib', path[len('package:euvi_tracker/'):])
        elif path.startswith('package:') or path.startswith('dart:'):
            continue
        else:
            t = os.path.normpath(os.path.join(os.path.dirname(f), path))
        if not os.path.exists(t):
            print(f'{f}: missing import {path}'); bad += 1

print('files:', len(files), 'problems:', bad)
sys.exit(1 if bad else 0)
