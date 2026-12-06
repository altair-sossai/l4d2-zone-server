#!/bin/bash

game_user="l4d2"
script_dir="$(dirname "$(readlink -f "$0")")"
rules_file="/etc/audit/rules.d/l4d2.rules"
cron_file="/etc/cron.d/l4d2-exec-check"

if ! command -v auditctl > /dev/null 2>&1; then
    if ! sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq auditd > /dev/null 2>&1; then
        echo "Could not install auditd."
        exit 1
    fi
fi

if ! uid=$(id -u "$game_user" 2> /dev/null); then
    echo "The user '$game_user' does not exist: run permissions.sh first."
    exit 1
fi

rules="-a always,exit -F arch=b32 -S execve,execveat -F uid=$uid -k l4d2_exec
-a always,exit -F arch=b64 -S execve,execveat -F uid=$uid -k l4d2_exec"

if [ "$(sudo cat "$rules_file" 2> /dev/null)" != "$rules" ]; then
    echo "$rules" | sudo tee "$rules_file" > /dev/null
fi

sudo systemctl enable --now auditd > /dev/null 2>&1
sudo augenrules --load > /dev/null 2>&1

cron="*/5 * * * * root $script_dir/exec-check.sh"

if [ "$(sudo cat "$cron_file" 2> /dev/null)" != "$cron" ]; then
    echo "$cron" | sudo tee "$cron_file" > /dev/null
    sudo chmod 644 "$cron_file"
fi
