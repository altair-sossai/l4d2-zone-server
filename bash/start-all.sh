#!/bin/bash

script_dir="$(dirname "$(readlink -f "$0")")"
servers_file="$script_dir/servers.conf"

if [ ! -f "$servers_file" ]; then
    echo "The file '$servers_file' does not exist."
    exit 1
fi

status=0
declare -A seen_ports=()
declare -A seen_ids=()

while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    line="${line%%#*}"
    read -r port server_id map _ <<< "$line"

    if [ -z "$port" ]; then
        continue
    fi

    if [ -z "$map" ]; then
        echo "Invalid line in servers.conf (expected <port> <publicId> <map>): $line"
        status=1
        continue
    fi

    if [[ ! "$port" =~ ^[0-9]+$ ]] || [[ ! "$server_id" =~ ^[a-z0-9-]+$ ]] || [[ ! "$map" =~ ^[A-Za-z0-9_]+$ ]]; then
        echo "Invalid line in servers.conf (port: digits; publicId: lowercase letters, digits and hyphens; map: letters, digits and underscores): $line"
        status=1
        continue
    fi

    if [ -n "${seen_ports[$port]:-}" ]; then
        echo "The port $port is listed more than once in servers.conf: $line"
        status=1
        continue
    fi

    if [ -n "${seen_ids[$server_id]:-}" ]; then
        echo "The publicId $server_id is listed more than once in servers.conf: $line"
        status=1
        continue
    fi

    seen_ports[$port]=1
    seen_ids[$server_id]=1

    "$script_dir/start.sh" "$port" "$map" "$server_id" < /dev/null || status=1
done < "$servers_file"

exit $status
