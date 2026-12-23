#!/bin/bash
# build and run every variant; never stop at the first failure
exp=$(cd "$(dirname "$0")" && pwd)
out=$exp/out; mkdir -p "$out"
G="ghc -O1 -threaded -rtsopts -package containers -package stm"
sw_vers; clang --version; ld -v 2>&1 | head -5; xcode-select -p; ls /Applications | grep Xcode
(cd "$exp/t" && $G -keep-s-files -outputdir "$out/s" -o "$out/keep" Main.hs cb.c -v2 >"$out/keep.log" 2>&1; grep -n "dead_strip" "$out/keep.log" | cut -c1-300 | head -3)
find "$exp/t" "$out" -name '*.s' -exec cp {} "$out/" \; 2>/dev/null
for v in orig a b c; do for ld in new classic; do for dbg in "" "-debug"; do
  name=$v-$ld$dbg; d=$out/obj-$v; mkdir -p "$d"
  L=""; [ $ld = classic ] && L="-optl-Wl,-ld_classic"
  export VARIANT=$v ASLOG=$out/$v.as.log
  echo "=== $name"
  if ! (cd "$exp/t" && $G -pgma "$exp/as-wrapper.sh" $L $dbg -outputdir "$d" -o "$out/$name" Main.hs cb.c >"$out/$name.build.log" 2>&1); then
    echo "BUILD FAILED"; grep -E "error|ld:|warning" "$out/$name.build.log" | sort | uniq -c | sort -rn | head -15; continue
  fi
  grep -E "ld: |warning" "$out/$name.build.log" | sort | uniq -c | head
  size -m "$out/$name" | grep -E "Section __text|Segment __TEXT|Section __data:|Section __const" | tr '\n' ' '; echo
  echo "file $(stat -f %z "$out/$name") unusedsyms $(nm "$out/$name" | grep -ci 'Lib_unused\|Ffi_unused') marker $(strings - "$out/$name" | grep -c UNUSED_MARKER)"
  if [ -z "$dbg" ]; then R="-A1m|-A256k|-G1|-c -A1m|-xn -A1m|-N3 -A512k"; else R="-DS -A1m|-DS -G1 -A4m|-DS -c -A2m"; fi
  IFS='|'; for r in $R; do unset IFS
    perl -e 'alarm 240; exec @ARGV' "$out/$name" +RTS $r -K8m -RTS >"$out/run.txt" 2>"$out/run.err"; rc=$?
    echo "run [$r] rc=$rc $(md5 -q "$out/run.txt") $(head -c 200 "$out/run.err" | tr '\n' ' ')"
    [ $v = orig ] && cp "$out/run.txt" "$out/expected.txt"
  done
done; done; done
cat "$out/expected.txt"
for v in orig a b c; do echo "== assembler messages $v"; grep -h "error\|warning" $out/$v.as.log 2>/dev/null | sed -E 's/.*(error|warning): /\1: /; s/L[A-Za-z0-9_]+/L…/g' | sort | uniq -c | sort -rn | head; done
rm -f "$out/run.txt" "$out/run.err"
# load the rewritten objects into GHCi as well
(cd "$exp/t" && VARIANT=c ghc -O1 -dynamic-too -pgma "$exp/as-wrapper.sh" -package containers -package stm -outputdir "$out/ghci" Lib.hs && VARIANT=c ghc -O1 -dynamic-too -fobject-code -package containers -package stm -outputdir "$out/ghci" -e "print (Lib.primes !! 100, Lib.eval (Lib.B 3 4))" Lib.hs) 2>&1 | tail -5
