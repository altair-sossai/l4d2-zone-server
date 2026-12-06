#!/bin/bash

game_user="l4d2"
install_dir="/home/steam/l4d2"
game_dir="$install_dir/left4dead2"
scripts_dir="$game_dir/bash"

if [ ! -d "$game_dir" ]; then
    echo "The game folder '$game_dir' does not exist."
    exit 1
fi

if ! id -u "$game_user" > /dev/null 2>&1; then
    sudo useradd --system --user-group --create-home --home-dir "/home/$game_user" --shell /usr/sbin/nologin "$game_user" || exit 1
fi

sudo chown root:"$game_user" "$install_dir" "$game_dir"
sudo chmod 1775 "$install_dir" "$game_dir"
sudo chown -R -h root:root "$scripts_dir"
sudo chmod -R go-w "$scripts_dir"

sudo find "$install_dir" -mindepth 1 \
    -path "$scripts_dir" -prune \
    -o -path "$game_dir" \
    -o \( ! -user "$game_user" -o ! -group "$game_user" \) -exec chown -h "$game_user:$game_user" {} +
