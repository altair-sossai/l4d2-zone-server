#!/bin/bash

sudo timedatectl set-timezone America/Sao_Paulo

sudo /home/steam/l4d2/left4dead2/bash/permissions.sh
sudo /home/steam/l4d2/left4dead2/bash/audit.sh
sudo /home/steam/l4d2/left4dead2/bash/iptables.sh
sudo /home/steam/l4d2/left4dead2/bash/start-all.sh
