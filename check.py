"""Atom check on GHC arm64 Darwin assembly.
Counts branches that cross an atom boundary (the assembler resolves them with no relocation)
and atoms of a live function that only such a branch reaches (the linker would drop them)."""
import re, sys
LAB = re.compile(r'^([A-Za-z_$][\w$.]*):')
SECT = re.compile(r'^\s*\.(text|data|section|const|const_data)\b')
BR = re.compile(r'^\s*(b|bl|b\.\w+|cbn?z|tbn?z)\s')
TOK = re.compile(r'(?<![\w$.:])([A-Za-z_$][\w$.]{2,})')
def run(path):
    alt, atoms, where = set(), [], {}
    text = False; cur = None; proc = -1
    lines = open(path, encoding='latin-1').read().split('\n')
    for l in lines:
        if l.lstrip().startswith('.alt_entry'): alt.add(l.split()[1])
    body = []
    for l in lines:
        if SECT.match(l):
            text = l.strip().startswith('.text'); proc += 1
            # text at the start of a section chunk still belongs to the preceding atom
        m = LAB.match(l)
        if m and not m.group(1).startswith('L') and m.group(1) not in alt:
            cur = len(atoms); atoms.append(dict(name=m.group(1), proc=proc, text=text, refs=set(), hidden=set()))
        if m: where[m.group(1)] = cur
        body.append((cur, l, text))
    cross = 0
    for a, l, t in body:
        if a is None or LAB.match(l) or l.lstrip().startswith(('.globl', '.alt_entry', '.string')): continue
        br = BR.match(l)
        for s in TOK.findall(l):
            w = where.get(s)
            if w is None or w == a: continue
            if br and s.startswith('L'):
                cross += 1; atoms[a]['hidden'].add(w)
            else: atoms[a]['refs'].add(w)
    def reach(roots, hid):
        seen, st = set(roots), list(roots)
        while st:
            x = st.pop()
            for y in atoms[x]['refs'] | (atoms[x]['hidden'] if hid else set()):
                if y not in seen: seen.add(y); st.append(y)
        return seen
    lost = set(); split = 0
    for i, a in enumerate(atoms):
        if not a['text']: continue
        d = reach([i], True) - reach([i], False)
        lost |= d
    procs = {}
    for a in atoms:
        if a['text']: procs[a['proc']] = procs.get(a['proc'], 0) + 1
    split = sum(v > 1 for v in procs.values())
    return dict(text_atoms=sum(procs.values()), procs=len(procs), split_procs=split, crossing=cross, lost_atoms=len(lost)), [atoms[i]['name'] for i in sorted(lost)][:5]
for p in sys.argv[1:]: print(p, *run(p))
