#!/usr/bin/env bash
# miniprot wrapper, installed as a file called miniprot earlier on PATH than the real one (HPC: src-44df8e5/src/). Same command line, same alignments.
# Titin-size queries need far more memory each, and related species put hundreds of them next to each other, so all
# threads hit them at once (Oryzias_latipes, umd.a, 2026-12-15). Queries longer than MINIPROT_LONG_AA run in a second
# pass on MINIPROT_LONG_THREADS threads. A failed pass is retried with half the threads, down to 1.
# 2026-12-18: if MINIPROT_LONG_REAL is set, the long pass uses that binary (miniprot 0.18 + miniprot-0.18-dpcap.patch)
# with MINIPROT_MAX_DP_CELLS=$MINIPROT_LONG_MAX_DP_CELLS: a hit whose DP is above that many cells is skipped and logged
# instead of killing the run (Lumbricus, Owenia: one allocation larger than umd.c's 2 TB). Below the cap: same output.
# Output is written only after both passes succeed: short queries first, then long ones. On failure: no output, exit 1.
set -uo pipefail
REAL=${MINIPROT_REAL:-}
if [ -z "$REAL" ]; then  # the first miniprot on PATH that is not a copy of this wrapper
  while IFS= read -r p; do
    head -c 200 "$p" | grep -aq 'miniprot wrapper' || { REAL=$p; break; }
  done < <(type -aP miniprot)
  [ -n "$REAL" ] || { echo "[miniprot_split] no real miniprot on PATH" >&2; exit 127; }
fi
LONG_AA=${MINIPROT_LONG_AA:-10000}; LONG_T=${MINIPROT_LONG_THREADS:-2}
# Only EviAnn's form is split: options ... -t N ... <genome> <one protein FASTA>. Everything else goes straight through.
args=("$@"); n=$#; ti=-1
for ((i = 0; i < n - 2; i++)); do [ "${args[i]}" = -t ] && ti=$((i + 1)); done
if [ $n -lt 4 ] || [ $ti -lt 0 ] || [ ! -f "${args[n-1]}" ] || [ ! -f "${args[n-2]}" ]; then exec "$REAL" "$@"; fi
query=${args[n-1]}; T=${args[ti]}
D=$(mktemp -d "${TMPDIR:-$PWD}/miniprot_split.XXXXXX") || exit 1
trap 'command rm -rf "$D"' EXIT
: > $D/short.faa; : > $D/long.faa
awk -v m="$LONG_AA" -v s="$D/short.faa" -v l="$D/long.faa" '
  function out() { if (h != "") { f = (n > m) ? l : s; print h "\n" q > f } }
  /^>/ { out(); h = $0; q = ""; n = 0; next } { q = q $0; n += length($0) } END { out() }' "$query" || exit 1
echo "[miniprot_split] $(grep -c '>' $D/short.faa) queries <= $LONG_AA aa, $(grep -c '>' $D/long.faa) longer" >&2
run() {  # name, threads
  local t=$2 a bin=$REAL cap=; [ -s $D/$1.faa ] || { : > $D/$1.gff; return 0; }
  if [ $1 = long ] && [ -n "${MINIPROT_LONG_REAL:-}" ]; then bin=$MINIPROT_LONG_REAL cap=${MINIPROT_LONG_MAX_DP_CELLS:-}; fi
  while :; do
    a=("${args[@]}"); a[ti]=$t; a[n-1]=$D/$1.faa
    echo "[miniprot_split] $1: $t threads${cap:+, DP cap $cap cells}" >&2
    MINIPROT_MAX_DP_CELLS=$cap "$bin" "${a[@]}" > $D/$1.gff && return 0
    echo "[miniprot_split] $1 failed with $t threads" >&2
    [ $t -le 1 ] && return 1
    t=$((t / 2)); sleep ${MINIPROT_RETRY_SLEEP:-60}
  done
}
run long $((LONG_T < T ? LONG_T : T)) && run short $T || { echo "[miniprot_split] giving up" >&2; exit 1; }
cat $D/short.gff $D/long.gff
