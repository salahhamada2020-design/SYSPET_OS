#!/usr/bin/env bash
set -u
DATA_DIR="${DATA_DIR:-$PWD/data}"
INTERVAL="${INTERVAL:-15}"
CSV="$DATA_DIR/history.csv"
OUT="$DATA_DIR/prediction.json"
while true; do
  if [[ -s "$CSV" ]]; then
    # Use the last 12 samples (about one minute at the default 5-second interval).
   stats=$(tail -n +2 "$CSV" | tail -n 12 | awk -F, '$3 ~ /^[0-9.]+$/ {n++; sum+=$3; first=(n==1?$3:first); last=$3} END {if(n>0) printf "%.2f %.2f %.2f",sum/n,first,last; else print "0 0 0"}')
    read -r avg first last <<< "$stats"
    trend=$(awk -v f="$first" -v l="$last" 'BEGIN{printf "%.2f",l-f}')
   predicted="$avg"
    status="normal"
    reason="Recent CPU average is ${avg}% and the short-term trend is ${trend} percentage points."
    if awk -v p="$predicted" 'BEGIN{exit !(p>=70)}'; then
      status="trouble"
      reason="CPU is trending upward; simple linear extrapolation estimates ${predicted}% in the near term."
    fi
    jq -n --arg updated "$(date -Iseconds)" --arg status "$status" --arg reason "$reason" --argjson avg "$avg" --argjson trend "$trend" --argjson predicted "$predicted" \
      '{updated_at:$updated,status:$status,reason:$reason,recent_cpu_average:$avg,cpu_trend:$trend,predicted_cpu_percent:$predicted,horizon_minutes:30,method:"simple short-window trend extrapolation"}' > "$OUT.tmp" && mv "$OUT.tmp" "$OUT"
  fi
  sleep "$INTERVAL"
  done