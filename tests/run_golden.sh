#!/usr/bin/env bash
# Compare a tool's output with tests/golden.
# Usage: tests/run_golden.sh xmp <path to fastdnamp> [out-dir]
#        tests/run_golden.sh mms <path to mms> [out-dir]
# With out-dir, the outputs are kept there (use it to regenerate tests/golden).
set -euo pipefail
export LC_ALL=C  # sort order must not depend on the locale
tool=$1
bin=$(realpath "$2")
here=$(cd "$(dirname "$0")" && pwd)
repo=$(dirname "$here")
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
out=$(realpath -m "${3:-$tmp/out}")  # absolute: run_mms writes from inside $tmp
mkdir -p "$out/$tool"

# fastdnamp writes restBound.txt into the working directory, so run it in $tmp.
# It prints debug text on stdout before the trees; keep the Newick trees only, sorted.
run_xmp() {  # name phylip
  (cd "$tmp" && "$bin" -r --seed=1 --updatesecs=0 "$2" 2>"$tmp/$1.err") |
    grep -oE '\([^;]*\);' | sort > "$out/xmp/$1.trees"
  grep -oE 'with score [0-9]+' "$tmp/$1.err" | tail -1 | sed 's/with score //' > "$out/xmp/$1.score"
  # An independent scorer must give every output tree the score XMP reports.
  local fitch
  fitch=$(python3 -I "$here/fitch.py" "$2" "$out/xmp/$1.trees" | sed 's/.*: //')
  if [ "$fitch" != "[$(cat "$out/xmp/$1.score")]" ]; then
    echo "$1: fitch.py gives $fitch, XMP gives $(cat "$out/xmp/$1.score")" >&2; exit 1
  fi
}

# mms rejects CRLF line endings, so give it an LF copy. Its last line is the
# wall-clock time, which is set to 00:00:00 so that a slow runner still matches.
run_mms() {  # name expected-exit-status alignment [extra args...]
  local name=$1 want=$2 aln=$3 rc=0; shift 3
  tr -d '\r' < "$aln" > "$tmp/mms_$name.phy"
  (cd "$tmp" && "$bin" alignment="mms_$name.phy" seed=1 "$@" > "$tmp/mms_$name.out" 2>&1) || rc=$?
  if [ "$rc" != "$want" ]; then echo "$name: mms exit status $rc, expected $want" >&2; exit 1; fi
  sed -E 's/^(MinMax Squeeze completed in )[0-9:]+$/\100:00:00/' "$tmp/mms_$name.out" > "$out/mms/$name.out"
}

case $tool in
  xmp)
    for f in data/quick_test/two_incompat_sites_of_weight_2.phy data/its/its10.phy \
             data/its/its15.phy data/measure/mt-10.phy; do
      run_xmp "$(basename "$f" .phy)" "$repo/$f"
    done
    for b in its10 its15; do
      python3 -I "$here/strip_acgt.py" "$repo/data/its/$b.phy" "$tmp/${b}_acgt.phy"
      run_xmp "${b}_acgt" "$tmp/${b}_acgt.phy"
    done
    ;;
  mms)
    # mms reads '-' and IUPAC codes as states; the _acgt inputs have neither.
    for b in its10 its15; do
      python3 -I "$here/strip_acgt.py" "$repo/data/its/$b.phy" "$tmp/${b}_acgt.phy"
      run_mms "${b}_acgt" 0 "$tmp/${b}_acgt.phy" iterations=20 nochanges=10
      run_mms "$b" 0 "$repo/data/its/$b.phy"
    done
    # The run behind data/mms_its36/log.txt, with a fixed seed. mms exits with
    # status 1 after any run with tree= (see README.md, Known issues). Its output
    # keeps the per-pass bounds and drops the 80,000 per-move lines.
    tr -d '\r' < "$repo/data/mms_its36/a_tree.tre" > "$tmp/a_tree.tre"
    run_mms its36_nomissambig 1 "$repo/data/mms_its36/its36_nomissambig.dat" \
      tree=a_tree.tre generatepart=likelygroup iterations=1000
    grep -vE '^\s+(selected |\.\.\.retrivialising)' "$out/mms/its36_nomissambig.out" > "$tmp/its36.out"
    mv "$tmp/its36.out" "$out/mms/its36_nomissambig.out"
    ;;
  *) echo "unknown tool: $tool" >&2; exit 2 ;;
esac

diff -r "$here/golden/$tool" "$out/$tool"
echo "golden $tool: all outputs match"
