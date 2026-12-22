"""Rename GHC's split text sections in COFF objects and archives to `.text`.

Does what the proposed GHC patch does, on objects that are already built.
usage: share_text_names.py DIR...   (rewrites *.a and *.o in place)
"""
import os
import struct
import sys

KEY = b"__ghc_coff_comdat_"
B64 = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"


def is_haskell(sym):
    if sym.startswith((b"stg_", b"__stg_")):
        return False
    return sym.startswith(b".L") or sym.endswith((b"_info", b"_slow"))


def patch_object(b, o, size):
    if size < 20:
        return 0
    mach, nsec, _, symoff, nsym, opt, _ = struct.unpack_from("<HHIIIHH", b, o)
    if mach == 0 and nsec == 0xFFFF and size >= 56:
        if struct.unpack_from("<H", b, o + 4)[0] < 2:
            return 0
        nsec, symoff, nsym = struct.unpack_from("<III", b, o + 44)
        hdr, symsz = 56, 20
    elif mach == 0x8664:
        hdr, symsz = 20 + opt, 18
    else:
        return 0
    strtab = o + symoff + nsym * symsz
    if strtab + 4 > o + size:
        return 0
    end = strtab + struct.unpack_from("<I", b, strtab)[0]
    keys = {s[len(KEY):] for s in bytes(b[strtab + 4:end]).split(b"\0")
            if s.startswith(KEY)}
    n = 0
    for i in range(nsec):
        s = o + hdr + 40 * i
        raw = bytes(b[s:s + 8])
        if raw[:2] == b"//":
            v = 0
            for c in raw[2:]:
                v = v * 64 + B64.index(c)
        elif raw[:1] == b"/":
            v = int(raw[1:].rstrip(b"\0"))
        else:
            continue
        name = bytes(b[strtab + v:b.index(b"\0", strtab + v)])
        if not name.startswith(b".text$"):
            continue
        sym = name[6:]
        if sym in keys and is_haskell(sym):
            b[s:s + 8] = b".text\0\0\0"
            n += 1
    return n


def patch_file(path):
    with open(path, "rb") as f:
        b = bytearray(f.read())
    n = 0
    if b[:8] == b"!<arch>\n":
        p = 8
        while p + 60 <= len(b):
            size = int(b[p + 48:p + 58])
            if bytes(b[p:p + 16]).rstrip() not in (b"/", b"//", b"/SYM64/"):
                n += patch_object(b, p + 60, size)
            p += 60 + size + (size & 1)
    else:
        n = patch_object(b, 0, len(b))
    if n:
        with open(path, "wb") as f:
            f.write(b)
    return n


total = files = 0
for root in sys.argv[1:]:
    for d, _, names in os.walk(root):
        for name in names:
            if name.endswith((".a", ".o")):
                n = patch_file(os.path.join(d, name))
                total += n
                files += n > 0
print(f"renamed {total} sections in {files} files")
