#!/bin/bash
# a real dependency stack, everything outside base/ghc-internal/rts rebuilt through the wrapper
exp=$(cd "$(dirname "$0")" && pwd); out=$exp/out2; mkdir -p "$out"
cd "$exp/t2"; cabal update >/dev/null
for v in orig c; do
  cat > cabal.project <<P
packages: .
constraints: containers source, text source, bytestring source, time source
allow-newer: all
package *
  ghc-options: -pgma $exp/as-wrapper.sh
P
  export VARIANT=$v ASLOG=$out/$v.as.log
  echo "=== $v"; s=$(date +%s)
  cabal --store-dir="$out/store-$v" build --builddir="$out/dist-$v" exe:t2 >"$out/$v.build.log" 2>&1 || { echo BUILD FAILED; tail -40 "$out/$v.build.log"; continue; }
  echo "build seconds $(($(date +%s) - s))"
  bin=$(cabal --store-dir="$out/store-$v" list-bin --builddir="$out/dist-$v" exe:t2); cp "$bin" "$out/t2-$v"
  size -m "$bin" | grep -E "Section __text|Segment __TEXT|Section __data:|Section __const"
  cp "$bin" /tmp/s; strip /tmp/s; echo "file $(stat -f %z "$bin") stripped $(stat -f %z /tmp/s) gz $(gzip -9c /tmp/s | wc -c)"
  for r in "-A1m" "-A256k" "-G1 -A2m" "-c -A2m" "-N3 -A1m"; do
    "$bin" +RTS $r -RTS >"$out/$v.txt" 2>&1; echo "run [$r] rc=$? $(md5 -q "$out/$v.txt")"
  done
done
cat "$out/orig.txt"; cat "$out"/*.as.log | grep -E "error|warning" | sort | uniq -c | sort -rn | head
rm -rf "$out"/store-* "$out"/dist-*
