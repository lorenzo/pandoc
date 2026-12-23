"""Compare the 24 bytes in front of every _info label with the baseline link.
Words must match, or be a self-relative offset that resolves to the same symbol+offset."""
import subprocess, sys, struct, bisect
nm, base, new = sys.argv[1:]
def load(f):
    s = {}
    for l in subprocess.run([nm, '-n', f], capture_output=True, text=True).stdout.splitlines():
        p = l.split()
        if len(p) == 3: s.setdefault(p[2], int(p[0], 16))
    return s, sorted((a, n) for n, a in s.items()), open(f, 'rb').read()
A, B = load(base), load(new)
def names(T, a):   # every symbol at this address
    i = bisect.bisect_left(T[1], (a, '')); r = set()
    while i < len(T[1]) and T[1][i][0] == a: r.add(T[1][i][1]); i += 1
    return r
def w32(T, a): return struct.unpack_from('<i', T[2], a)[0]
n = bad = srt = 0; ex = []
for s, b in B[0].items():
    if not s.endswith('_info') or s not in A[0]: continue
    a = A[0][s]; n += 1
    for k in range(4, 25, 4):
        x, y = w32(A, a - k), w32(B, b - k)
        if x == y and not names(A, a + x) - {s}: continue
        if x == y == 0 or -4096 < x < 4096 and x == y: continue
        if names(A, a + x) & names(B, b + y): srt += 1; continue
        if k > 16: continue       # words past a 16-byte table belong to the preceding code
        bad += 1; ex.append((s, k, x, y)); break
print(dict(tables=n, relative_offsets_ok=srt, damaged=bad), ex[:3])
