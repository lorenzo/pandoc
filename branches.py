"""For branches the assembler resolved itself, check the linked image still reaches the same symbol+offset."""
import subprocess, sys, re, bisect
od, nm, linked, *objs = sys.argv[1:]
def syms(f):
    r = {}
    for l in subprocess.run([nm, '-n', f], capture_output=True, text=True).stdout.splitlines():
        p = l.split()
        if len(p) == 3 and p[1] in 'tT': r[p[2]] = int(p[0], 16)
    return r
BR = re.compile(r'^\s*([0-9a-f]+):\s+(?:[0-9a-f]{8}\s+)?(b|b\.\w+|cbn?z|tbn?z)\s+(.*)$')
def branches(f):
    out, last = {}, None
    for l in subprocess.run([od, '-d', '-r', '--no-show-raw-insn', f], capture_output=True, text=True).stdout.splitlines():
        if 'ARM64_RELOC' in l:
            out.pop(last, None); continue
        m = BR.match(l)
        if m:
            t = re.search(r'0x([0-9a-f]+)(?: <.*>)?\s*$', m.group(3))
            last = int(m.group(1), 16)
            if t: out[last] = int(t.group(1), 16)
        elif re.match(r'^\s*[0-9a-f]+:', l): last = int(l.split(':')[0], 16)
    return out
L, LB = syms(linked), branches(linked)
tot = bad = gone = 0; ex = []
for o in objs:
    s = syms(o); by = sorted((a, n) for n, a in s.items()); keys = [a for a, _ in by]
    def loc(a):
        i = bisect.bisect_right(keys, a) - 1
        return by[i][1], a - by[i][0]
    for a, t in branches(o).items():
        if a < keys[0] or t < keys[0]: continue
        n, off = loc(a); tn, toff = loc(t)
        if n not in L: continue
        tot += 1
        if tn not in L: gone += 1; ex.append((n, hex(off), 'target dropped', tn))
        elif LB.get(L[n] + off) != L[tn] + toff: bad += 1; ex.append((n, hex(off), 'lands elsewhere', tn))
print(dict(branches=tot, target_dropped=gone, wrong_target=bad), ex[:4])
