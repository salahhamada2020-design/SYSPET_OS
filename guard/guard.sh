#!/usr/bin/env bash
set -u
DATA_DIR="${DATA_DIR:-$PWD/data}"
INTERVAL="${INTERVAL:-15}"
LOG_DIR="${LOG_DIR:-/var/log}"
PROC_ROOT="${PROC_ROOT:-/proc}"
WATCH_FILES="${WATCH_FILES:-/etc/passwd /etc/group}"
OUT="$DATA_DIR/alerts.json"
CPU_PROCESS_LIMIT="${CPU_PROCESS_LIMIT:-70}"
KNOWN_PORTS="$DATA_DIR/known_ports.txt"
HASH_FILE="$DATA_DIR/file_hashes.txt"
mkdir -p "$DATA_DIR"
[[ -f "$OUT" ]] || echo '[]' > "$OUT"

add_alert() {
  local message="$1"
  local tmp
  tmp=$(mktemp)
  jq --arg time "$(date -Iseconds)" --arg message "$message" '. = ([{"time":$time,"message":$message,"source":"guard"}] + .)[:100]' "$OUT" > "$tmp" 2>/dev/null && mv "$tmp" "$OUT" || rm -f "$tmp"
  printf '%s | %s\n' "$(date -Iseconds)" "$message" >> "$DATA_DIR/alerts.log"
}

while true; do
  # Check common Linux authentication log files for failed login messages.
  auth_found=0
  for log in "$LOG_DIR/auth.log" "$LOG_DIR/secure"; do
if [[ -r "$log" ]] && grep -Eqi 'failed password|authentication failure|invalid user|conversation failed' "$log"; then
      auth_found=1
      break
    fi
  done
  if (( auth_found )); then
    add_alert "Authentication log contains failed-login or invalid-user entries; review the host log for details."
  fi
  # Detect processes using unusually high CPU.
  high_cpu=$(ps -eo pid,comm,%cpu --no-headers |
    awk -v limit="$CPU_PROCESS_LIMIT" '$3+0 > limit {
      printf "PID %s (%s) is using %s%% CPU", $1, $2, $3
    }')

  if [[ -n "$high_cpu" ]]; then
    add_alert "High-CPU process detected: $high_cpu"
  fi
  # Snapshot listening TCP ports from the host network tables. A new port is a review alert, not proof of attack.
  ports=$(awk 'NR>1 && $4=="0A" {print $2}' "$PROC_ROOT/net/tcp" "$PROC_ROOT/net/tcp6" 2>/dev/null | awk -F: '{print $NF}' | sort -u)
  if [[ -n "$ports" ]]; then
    if [[ ! -f "$KNOWN_PORTS" ]]; then
      printf '%s\n' "$ports" > "$KNOWN_PORTS"
    else
      new_ports=$(comm -13 "$KNOWN_PORTS" <(printf '%s\n' "$ports" | sort -u))
      if [[ -n "$new_ports" ]]; then
        add_alert "New listening TCP port(s) observed (hex): $(echo "$new_ports" | paste -sd ' ' -). Verify whether these services are expected."
        printf '%s\n' "$ports" > "$KNOWN_PORTS"
      fi
    fi
  fi

  # SHA-256 integrity baseline for explicitly configured files.
  current_hashes=""
  for f in $WATCH_FILES; do
    [[ -f "$f" && -r "$f" ]] || continue
    h=$(sha256sum "$f" 2>/dev/null | awk '{print $1}')
    [[ -n "$h" ]] && current_hashes+="$h  $f"$'\n'
  done
  if [[ -n "$current_hashes" ]]; then
    if [[ ! -f "$HASH_FILE" ]]; then
      printf '%s' "$current_hashes" > "$HASH_FILE"
    elif ! diff -q "$HASH_FILE" <(printf '%s' "$current_hashes") >/dev/null 2>&1; then
      add_alert "A monitored file checksum changed. Review the configured file(s) and verify whether the change was expected."
      printf '%s' "$current_hashes" > "$HASH_FILE"
    fi
  fi

  sleep "$INTERVAL"
done
