#!/usr/bin/env bash
set -u

DATA_DIR="${DATA_DIR:-$PWD/data}"
INTERVAL="${INTERVAL:-5}"
CPU_TIRED="${CPU_TIRED:-70}"
DISK_HUNGRY="${DISK_HUNGRY:-15}"
TEMP_FEVER="${TEMP_FEVER:-80}"
PROC_ROOT="${PROC_ROOT:-/proc}"
SYS_ROOT="${SYS_ROOT:-/sys}"
FS_ROOT="${FS_ROOT:-/}"

mkdir -p "$DATA_DIR"
CSV="$DATA_DIR/history.csv"
CURRENT="$DATA_DIR/current.json"
ALERTS="$DATA_DIR/alerts.json"

[[ -f "$CSV" ]] || echo "epoch,timestamp,cpu_percent,memory_percent,disk_free_percent,net_rx_bytes,net_tx_bytes,temperature_c" > "$CSV"
[[ -f "$ALERTS" ]] || echo '[]' > "$ALERTS"

prev_total=""
prev_idle=""
low_cpu_count=0
last_mood=""

read_cpu() {
  awk '
    /^cpu / {
      idle=$5+$6
      total=0
      for (i=2; i<=NF; i++) total+=$i
      print total, idle
      found=1
      exit
    }
    END { if (!found) print "0 0" }
  ' "$PROC_ROOT/stat" 2>/dev/null
}

read_memory() {
  awk '
    /^MemTotal:/ {t=$2}
    /^MemAvailable:/ {a=$2}
    END {
      if (t>0) printf "%.2f", (t-a)*100/t
      else print "0.00"
    }
  ' "$PROC_ROOT/meminfo" 2>/dev/null
}



read_network() {
  awk '
    BEGIN {rx=0; tx=0}
    NR>2 {
      line=$0
      sub(/^.*:/, "", line)
      gsub(/^[[:space:]]+/, "", line)
      n=split(line, v, /[[:space:]]+/)
      if (n>=9) {
        rx += v[1]
        tx += v[9]
      }
    }
    END {printf "%.0f %.0f\n", rx, tx}
  ' "$PROC_ROOT/net/dev" 2>/dev/null
}



read_temperature() {
  local t=""

  t=$(curl -fsS --max-time 3 \
    "http://172.21.160.1:8085/data.json" 2>/dev/null |
    jq -r '
      .. | objects |
      select(.SensorId? == "/intelcpu/0/temperature/0") |
      .Value | sub(" °C"; "")
    ' 2>/dev/null)

  if [[ "$t" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
    echo "$t"
  else
    echo "null"
  fi
}

read_disk_free() {
  df -P "$FS_ROOT" 2>/dev/null |
    awk 'NR==2 {gsub("%","",$5); printf "%.2f", 100-$5}'
}

append_alert() {
  local msg="$1" ts="$2"
  local tmp
  tmp=$(mktemp)
  jq --arg time "$ts" --arg message "$msg" \
    '. = ([{"time":$time,"message":$message,"source":"collector"}] + .)[:100]' \
    "$ALERTS" > "$tmp" 2>/dev/null && mv "$tmp" "$ALERTS" || rm -f "$tmp"
  printf '%s | %s\n' "$ts" "$msg" >> "$DATA_DIR/alerts.log"
}

while true; do
  now=$(date +%s)
  readable=$(date -Iseconds)

  read -r total idle < <(read_cpu)
  total="${total:-0}"
  idle="${idle:-0}"

  cpu="0.00"
  if [[ -n "$prev_total" ]]; then
    dt=$((total-prev_total))
    di=$((idle-prev_idle))
    if (( dt > 0 )); then
      cpu=$(awk -v d="$dt" -v i="$di" 'BEGIN{printf "%.2f",100*(d-i)/d}')
    fi
  fi
  prev_total="$total"
  prev_idle="$idle"

  memory=$(read_memory)
  disk=$(read_disk_free)
  rx_tx=$(read_network)
  read -r rx tx <<< "$rx_tx"
  temp=$(read_temperature)

  # Supply safe numeric defaults if a host metric is unavailable.
  [[ "$memory" =~ ^[0-9]+([.][0-9]+)?$ ]] || memory="0.00"
  [[ "$disk" =~ ^[0-9]+([.][0-9]+)?$ ]] || disk="0.00"
  [[ "$rx" =~ ^[0-9]+([.][0-9]+)?$ ]] || rx="0"
  [[ "$tx" =~ ^[0-9]+([.][0-9]+)?$ ]] || tx="0"
  [[ "$cpu" =~ ^[0-9]+([.][0-9]+)?$ ]] || cpu="0.00"
  if [[ ! "$temp" =~ ^[0-9]+([.][0-9]+)?$ ]]; then temp="null"; fi

  mood="happy"
  reason="System metrics are within the configured warning thresholds."
  cpu_int=${cpu%.*}
  disk_int=${disk%.*}

  if (( cpu_int >= CPU_TIRED )); then
    mood="tired"
    reason="CPU usage is ${cpu}% (threshold ${CPU_TIRED}%)."
  elif (( disk_int <= DISK_HUNGRY )); then
    mood="hungry"
    reason="Free disk space is ${disk}% (threshold ${DISK_HUNGRY}%)."
  elif [[ "$temp" != "null" ]] && awk -v t="$temp" -v lim="$TEMP_FEVER" 'BEGIN{exit !(t>=lim)}'; then
    mood="feverish"
    reason="Temperature is ${temp}°C (threshold ${TEMP_FEVER}°C)."
  fi

  if awk -v c="$cpu" 'BEGIN{exit !(c<5)}'; then
    low_cpu_count=$((low_cpu_count+1))
  else
    low_cpu_count=0
  fi

  if (( low_cpu_count >= 12 )) && [[ "$mood" == "happy" ]]; then
    mood="sleeping"
    reason="CPU activity has remained low for about one minute."
  fi

  echo "$now,$readable,$cpu,$memory,$disk,$rx,$tx,$temp" >> "$CSV"

  # Create compact JSON history for the browser; retain the latest 120 samples.
  tail -n 120 "$CSV" |
    awk -F, '



    
  $1 ~ /^[0-9]+$/ {
        temp=$8
        if (temp=="" || temp=="null") temp="null"
        printf "%s{\"epoch\":%s,\"timestamp\":\"%s\",\"cpu_percent\":%s,\"memory_percent\":%s,\"disk_free_percent\":%s,\"temperature_c\":%s}",
          sep, $1, $2, $3, $4, $5, temp
        sep=","
      }
    ' |
    awk 'BEGIN{print "{\"rows\":["} {printf "%s",$0} END{print "]}"}' \
    > "$DATA_DIR/history.json.tmp" &&
    mv "$DATA_DIR/history.json.tmp" "$DATA_DIR/history.json"

  # Pass measurements as strings, then convert safely inside jq.
  # This avoids jq's "invalid JSON text passed to --argjson" error.
  jq -n \
    --arg epoch "$now" \
    --arg timestamp "$readable" \
    --arg cpu "$cpu" \
    --arg memory "$memory" \
    --arg disk "$disk" \
    --arg rx "$rx" \
    --arg tx "$tx" \
    --arg temp "$temp" \
    --arg mood "$mood" \
    --arg reason "$reason" \
    '{
      epoch: ($epoch | tonumber? // 0),
      timestamp: $timestamp,
      cpu_percent: ($cpu | tonumber? // 0),
      memory_percent: ($memory | tonumber? // 0),
      disk_free_percent: ($disk | tonumber? // 0),
      net_rx_bytes: ($rx | tonumber? // 0),
      net_tx_bytes: ($tx | tonumber? // 0),
      temperature_c: (if $temp == "null" or $temp == "" then null else ($temp | tonumber? // null) end),
      mood: $mood,
      reason: $reason
    }' > "$CURRENT.tmp" &&
    mv "$CURRENT.tmp" "$CURRENT"

  if [[ "$mood" != "$last_mood" ]]; then
    append_alert "Mood changed to $mood: $reason" "$readable"
    last_mood="$mood"
  fi

  sleep "$INTERVAL"
done
