#!/usr/bin/env bash
# hisat2 wrapper (hisat2 fallback wrapper): same command line and output. Runs the real hisat2 as asked; if it has not
# finished after HISAT2_LIMIT seconds (default 7200) it is stopped and the run restarts with --no-temp-splicesite.
# Reason: with temporary splice sites one repetitive read can hold one thread for hours while the others wait.
# Output goes through a temporary BAM in the current folder, so only a complete run reaches stdout.
set -o pipefail
REAL=${HISAT2_REAL:-}
if [ -z "$REAL" ]; then
  while read -r p; do head -c 200 "$p" | grep -aq 'hisat2 fallback wrapper' || { REAL=$p; break; }; done < <(type -aP hisat2)
fi
[ -n "$REAL" ] || { echo "no real hisat2 on PATH" >&2; exit 127; }
case " $* " in *" --no-temp-splicesite "*) exec "$REAL" "$@";; *" -1 "*|*" -U "*) ;; *) exec "$REAL" "$@";; esac
D=$(mktemp -d "$PWD/hisat2_fallback.XXXXXX") || exit 1; trap 'command rm -rf "$D"' EXIT
run() {  # extra options before the caller's own; sets rc (hisat2) and src (samtools)
  "${LIMIT[@]}" "$REAL" "$@" 2> "$D/err" | samtools view -b -1 -o "$D/out.bam" - 2> "$D/st.err"
  local s=("${PIPESTATUS[@]}"); rc=${s[0]}; src=${s[1]}
}
LIMIT=(timeout -k 30 "${HISAT2_LIMIT:-7200}"); run "$@"
if [ "$rc" = 124 ] || [ "$rc" = 137 ]; then
  echo "[hisat2_fallback] not finished after ${HISAT2_LIMIT:-7200} s, restarting with --no-temp-splicesite" >&2
  LIMIT=(); run --no-temp-splicesite "$@"
fi
cat "$D/err" >&2
[ "$rc" = 0 ] && [ "$src" = 0 ] || { cat "$D/st.err" >&2; echo "[hisat2_fallback] failed: hisat2 $rc, samtools $src" >&2; exit 1; }
samtools view -h "$D/out.bam"
