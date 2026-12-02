#!/bin/bash

script_dir="$(dirname "$(readlink -f "$0")")"
servers_file="$script_dir/servers.conf"

if [ ! -f "$servers_file" ]; then
    echo "The file '$servers_file' does not exist."
    exit 1
fi

while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    line="${line%%#*}"
    read -r port _ <<< "$line"

    if [ -z "$port" ]; then
        continue
    fi

    "$script_dir/stop.sh" "$port"
done < "$servers_file"
