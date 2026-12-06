#!/bin/bash

game_user="l4d2"
install_dir="/home/steam/l4d2"
game_dir="$install_dir/left4dead2"

writable_dirs=(
    "$game_dir/logs"
    "$game_dir/downloads"
    "$game_dir/addons/sourcemod/logs"
    "$game_dir/addons/sourcemod/data"
)

writable_files=(
    "$install_dir/steam_appid.txt"
    "$game_dir/addonlist.txt"
    "$game_dir/stats.txt"
    "$game_dir/modelsounds.cache"
)

if [ ! -d "$game_dir" ]; then
    echo "The game folder '$game_dir' does not exist."
    exit 1
fi

if ! id -u "$game_user" > /dev/null 2>&1; then
    sudo useradd --system --user-group --create-home --home-dir "/home/$game_user" --shell /usr/sbin/nologin "$game_user" || exit 1
fi

sudo mkdir -p "${writable_dirs[@]}"
sudo touch "${writable_files[@]}"

prune=()
for dir in "${writable_dirs[@]}"; do
    prune+=(-path "$dir" -prune -o)
done

skip=()
for file in "${writable_files[@]}"; do
    skip+=(! -path "$file")
done

sudo find "$install_dir" "${prune[@]}" "${skip[@]}" \( ! -user root -o ! -group root \) -exec chown -h root:root {} +
sudo find "$install_dir" "${prune[@]}" ! -type l -perm /022 -exec chmod go-w {} +
sudo find "$install_dir" "${prune[@]}" ! -type l ! -perm -004 ! -name "server_secrets_*.cfg" ! -name "security_webhook.txt" -exec chmod o+r {} +
sudo find "$install_dir" "${prune[@]}" -type d ! -perm -001 -exec chmod o+x {} +

sudo chmod 755 "$install_dir" "$game_dir"
sudo find "${writable_dirs[@]}" \( ! -user "$game_user" -o ! -group "$game_user" \) -exec chown -h "$game_user:$game_user" {} +
sudo chown "$game_user:$game_user" "${writable_files[@]}"

for secrets in "$game_dir"/cfg/server_secrets_*.cfg; do
    if [ -f "$secrets" ]; then
        sudo chown root:"$game_user" "$secrets"
        sudo chmod 640 "$secrets"
    fi
done
