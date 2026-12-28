#!/usr/bin/env bash
# Run a full test command N times and keep each report, log, exit code and wall time.
#   runs.sh <checkout> <outdir> <count> [--busy CORES] [--out-flag 'FLAGS WITH {}'] -- <command...>
# {} becomes the report path, <outdir>/rN.json. --busy keeps that many cores spinning for the length of the runs.
set -uo pipefail
usage() { sed -n 2,4p "$0" >&2; exit 2; }
[ "$#" -ge 5 ] || usage
checkout="$1"; mkdir -p "$2"; out="$(cd "$2" && pwd)"; count="$3"; shift 3
busy=0; flag=""
while [ "$#" -gt 0 ] && [ "$1" != "--" ]; do
  case "$1" in --busy) busy="$2"; shift 2 ;; --out-flag) flag="$2"; shift 2 ;; *) usage ;; esac
done
[ "${1:-}" = "--" ] || usage; shift
[ "$#" -gt 0 ] || usage
cd "$checkout" || exit 2
burners=()
stop() { [ "${#burners[@]}" -eq 0 ] || kill "${burners[@]}" 2>/dev/null; burners=(); }
trap stop EXIT; trap 'exit 130' INT TERM
for _ in $(seq 1 "$busy"); do ( while :; do :; done ) & burners+=("$!"); done
: > "$out/times.tsv"
for i in $(seq 1 "$count"); do
  extra=(); [ -z "$flag" ] || read -r -a extra <<< "${flag//\{\}/$out/r$i.json}"
  start=$(python3 -c 'import time; print(time.time())')
  "$@" ${extra[@]+"${extra[@]}"} > "$out/r$i.log" 2>&1; code=$?
  python3 -c 'import sys,time; print("%s\t%s\t%.1f" % (sys.argv[1], sys.argv[2], time.time()-float(sys.argv[3])))' "$i" "$code" "$start" | tee -a "$out/times.tsv"
done
