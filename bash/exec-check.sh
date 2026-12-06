#!/bin/bash

script_dir="$(dirname "$(readlink -f "$0")")"
state_dir="/var/lib/l4d2-security"
checkpoint="$state_dir/exec-check.checkpoint"
log_file="/var/log/l4d2-security.log"
webhook_file="$script_dir/security_webhook.txt"

allowed=(
    /usr/bin/dash
    /usr/bin/date
    /usr/bin/sleep
    /usr/bin/cat
    /usr/bin/rm
    /home/steam/l4d2/srcds_linux
)

sudo mkdir -p "$state_dir"

events=$(sudo ausearch -k l4d2_exec --checkpoint "$checkpoint" --format text 2> /dev/null)
status=$?

if [ "$status" -ge 10 ]; then
    sudo rm -f "$checkpoint"
    events=$(sudo ausearch -k l4d2_exec -ts recent --checkpoint "$checkpoint" --format text 2> /dev/null)
fi

suspicious=""

while IFS= read -r line; do
    executable=$(grep -oE "executed [^ ]+" <<< "$line" | cut -d' ' -f2)

    if [ -z "$executable" ]; then
        continue
    fi

    known=0
    for path in "${allowed[@]}"; do
        if [ "$executable" = "$path" ]; then
            known=1
            break
        fi
    done

    if [ "$known" -eq 0 ]; then
        suspicious+="$line"$'\n'
    fi
done <<< "$events"

if [ -z "$suspicious" ]; then
    exit 0
fi

while IFS= read -r line; do
    if [ -n "$line" ]; then
        echo "$(date -Is) EXEC $line" | sudo tee -a "$log_file" > /dev/null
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
