#!/bin/bash
# used with -pgma; VARIANT and REWRITE come from the environment
here=$(cd "$(dirname "$0")" && pwd)
args=(); tmp=
for a in "$@"; do
  case "$a" in
    *.s) if [ -n "$VARIANT" ] && [ "$VARIANT" != orig ]; then
           tmp=$(mktemp -d)/x.s
           python3 -I "$here/rewrite.py" "$VARIANT" "$a" "$tmp"; a=$tmp
         fi;;
  esac
  args+=("$a")
done
clang "${args[@]}" 2> >(tee -a "${ASLOG:-/dev/null}" >&2)
rc=$?
exit $rc
