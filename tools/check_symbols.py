"""Finds top-level names used in a file whose defining file is not imported."""
import os, re, sys
defs = {}
files = {}
for d, _, fs in os.walk('lib'):
    for f in fs:
        if f.endswith('.dart'):
            p = os.path.join(d, f); src = open(p).read(); files[p] = src
            names = set(re.findall(r'^(?:abstract\s+)?(?:class|enum|extension|mixin)\s+(\w+)', src, re.M))
            names |= set(re.findall(r'^(?:final|const|typedef)\s+(?:[\w<>?,\s]+?\s)?(\w+)\s*=', src, re.M))
            names |= set(re.findall(r'^(?:Future<[^>]*>|Future|void|bool|int|double|String|Color|dynamic|[A-Z]\w*(?:<[^>]*>)?\??)\s+(\w+)\s*\(', src, re.M))
            for n in names:
                if not n.startswith('_'): defs.setdefault(n, set()).add(p)
bad = 0
for p, src in files.items():
    imports = set()
    for m in re.finditer(r"^import '([^']+)'", src, re.M):
        path = m.group(1)
        if path.startswith('package:euvi_tracker/'): imports.add(os.path.normpath('lib/' + path[len('package:euvi_tracker/'):]))
        elif not path.startswith(('package:', 'dart:')): imports.add(os.path.normpath(os.path.join(os.path.dirname(p), path)))
    body = re.sub(r"^import .*$", '', src, flags=re.M)
    for n, where in defs.items():
        if p in where: continue
        if re.search(r'\b' + re.escape(n) + r'\b', body) and not (where & imports):
            print(f'{p}: uses {n}, defined in {sorted(where)}'); bad += 1
    # extension members
    if re.search(r'\.(unitSingular|unitPlural|singular|quickLabel|quickStep|tracksProgress)\b|\bMediaFormat\b|\bEntryStatus\b|\bratingLabels\b', body) \
       and 'lib/core/formats.dart' not in imports and p != 'lib/core/formats.dart':
        print(f'{p}: needs core/formats.dart'); bad += 1
print('symbol problems:', bad)
