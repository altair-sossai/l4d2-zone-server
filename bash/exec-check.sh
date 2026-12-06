#!/bin/bash

script_dir="$(dirname "$(readlink -f "$0")")"
state_dir="/var/lib/l4d2-security"
state_file="$state_dir/exec-check.last"
log_file="/var/log/l4d2-security.log"
webhook_file="$script_dir/security_webhook.txt"
audit_logs=(/var/log/audit/audit.log.1 /var/log/audit/audit.log)

allowed=(
    /usr/bin/dash
    /home/steam/l4d2/srcds_linux
    /usr/bin/dirname
    /usr/bin/id
    /usr/bin/date
    /usr/bin/sleep
    /usr/bin/cat
    /usr/bin/rm
)

sudo mkdir -p "$state_dir"

events=$(sudo cat "${audit_logs[@]}" 2> /dev/null \
    | grep "type=SYSCALL" \
    | grep 'key="l4d2_exec"' \
    | sed -nE 's/.*msg=audit\(([0-9]+)\.([0-9]+):([0-9]+)\).* exe=("[^"]*"|[0-9A-Fa-f]+).*/\1\2 \3 \4/p')

if [ -z "$events" ]; then
    exit 0
fi

newest=$(tail -n 1 <<< "$events" | cut -d' ' -f1,2)

if ! sudo test -f "$state_file"; then
    echo "$newest" | sudo tee "$state_file" > /dev/null
    exit 0
fi

read -r last_key last_serial < <(sudo cat "$state_file")

new_events=$(awk -v key="${last_key:-0}" -v serial="${last_serial:-0}" '($1 > key) || ($1 == key && $2 > serial)' <<< "$events")

echo "$newest" | sudo tee "$state_file" > /dev/null

suspicious=""

while read -r key _ exe; do
    if [ -z "$key" ]; then
        continue
    fi

    known=0
    for path in "${allowed[@]}"; do
        if [ "$exe" = "\"$path\"" ]; then
            known=1
            break
        fi
    done

    if [ "$known" -eq 0 ]; then
        suspicious+="$(date -d "@${key:0:10}" -Is) exe=$exe"$'\n'
    fi
done <<< "$new_events"

if [ -z "$suspicious" ]; then
    exit 0
fi

while IFS= read -r line; do
    if [ -n "$line" ]; then
        echo "$line" | sudo tee -a "$log_file" > /dev/null
    fi
done <<< "$suspicious"

logger -p auth.alert -t l4d2-security "The game user ran an unexpected program; see $log_file"

if ! sudo test -s "$webhook_file"; then
    exit 0
fi

url=$(sudo head -n 1 "$webhook_file")
text=$(printf "The game user on %s ran an unexpected program:\n%s" "$(hostname)" "$(head -c 1500 <<< "$suspicious")")
json_text=$(sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\t/ /g' <<< "$text" | awk '{printf "%s\\n", $0}')

curl -s -m 15 -o /dev/null -H "Content-Type: application/json" -d "{\"content\": \"$json_text\"}" "$url"
