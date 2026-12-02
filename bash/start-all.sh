#!/bin/bash

script_dir="$(dirname "$(readlink -f "$0")")"
servers_file="$script_dir/servers.conf"

if [ ! -f "$servers_file" ]; then
    echo "The file '$servers_file' does not exist."
    exit 1
fi

status=0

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

    "$script_dir/start.sh" "$port" "$map" "$server_id" || status=1
done < "$servers_file"

exit $status
