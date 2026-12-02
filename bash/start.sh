#!/bin/bash

if [ "$#" -lt 3 ]; then
    echo "Usage: $0 <port> <map> <publicId>"
    exit 1
fi

port=$1
map=$2
server_id=$3
cfg_dir="/home/steam/l4d2/left4dead2/cfg"

if [[ ! "$port" =~ ^[0-9]+$ ]]; then
    echo "Invalid port '$port': use digits only."
    exit 1
fi

if [[ ! "$map" =~ ^[A-Za-z0-9_]+$ ]]; then
    echo "Invalid map '$map': use letters, digits and underscores only."
    exit 1
fi

if [[ ! "$server_id" =~ ^[a-z0-9-]+$ ]]; then
    echo "Invalid publicId '$server_id': use lowercase letters, digits and hyphens only."
    exit 1
fi

if [ ! -f "$cfg_dir/$server_id.cfg" ]; then
    echo "The server config 'cfg/$server_id.cfg' does not exist."
    exit 1
fi

if [ ! -f "$cfg_dir/server_secrets_$server_id.cfg" ]; then
    echo "The server secrets 'cfg/server_secrets_$server_id.cfg' do not exist: add the token of '$server_id' to PLAYSTATS_TOKENS and deploy."
    exit 1
fi

if sudo screen -list | sudo grep -P "\d+\.$port\b"; then
    echo "A screen with the name '$port' is already running."
    exit 1
fi

command=(
    /home/steam/l4d2/srcds_run
    -game left4dead2
    -insecure
    -port "$port"
    +sv_clockcorrection_msecs 20
    -timeout 10
    -tickrate 100
    +map "$map"
    -maxplayers 32
    +servercfgfile "$server_id.cfg"
)

sudo nice -n -20 screen -d -m -S "$port" "${command[@]}"
