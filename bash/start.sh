#!/bin/bash

# Check if the number of arguments is sufficient
if [ "$#" -lt 3 ]; then
    echo "Usage: $0 <port> <map> <publicId>"
    exit 1
fi

# Extract the arguments
port=$1
map=$2
server_id=$3

if [ ! -f "/home/steam/l4d2/left4dead2/cfg/$server_id.cfg" ]; then
    echo "The server config 'cfg/$server_id.cfg' does not exist."
    exit 1
fi

# Check if a screen with the same name is already running
if sudo screen -list | sudo grep -P "\d+\.$port"; then
    echo "A screen with the name '$port' is already running."
    exit 1
fi

# Command to start the server
command="/home/steam/l4d2/srcds_run -game left4dead2 -insecure -port $port +sv_clockcorrection_msecs 20 -timeout 10 -tickrate 100 +map $map -maxplayers 32 +servercfgfile $server_id.cfg"

# Start the screen with the command
sudo nice -n -20 screen -d -m -S "$port" $command
