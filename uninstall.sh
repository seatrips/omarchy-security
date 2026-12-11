#!/usr/bin/env bash
# REFERENCE, not a one-click installer: this is what we ran on our own machine
# (Omarchy 4.0.x). Other hardware or Omarchy versions can differ. Read it first,
# or let your AI assistant check your system and adapt it. See README.md.
# Removes what install.sh added. Leaves the packages and ufw installed
# (ufw is part of Omarchy). Reboot afterwards so the sysctl values reset.
set -uo pipefail

echo "==> Security Watch and post-update hooks"
sudo systemctl disable --now security-watch.timer
sudo rm -f /etc/systemd/system/security-watch.{service,timer} \
  /usr/local/bin/security-watch /usr/local/bin/security-watch-ask \
  /etc/pacman.d/hooks/zz-security-watch.hook /etc/pacman.d/hooks/rkhunter-propupd.hook
sudo rm -rf /usr/local/share/security-watch
sudo systemctl daemon-reload

echo "==> Kernel hardening and protocol block"
sudo rm -f /etc/sysctl.d/99-zz-hardening.conf /etc/modprobe.d/blocked-protocols.conf \
  /usr/local/bin/blocked-module
echo "    /etc/ufw/sysctl.conf keeps log_martians=1 (harmless); restore its .bak.* file if you want the old one."

echo "==> OpenSnitch"
sudo systemctl disable --now opensnitchd
pkill -x opensnitch-ui
sed -i '/opensnitch-ui --background/d' ~/.config/hypr/autostart.lua 2>/dev/null

echo "==> Bluetooth auto-accept stays masked. To bring it back:"
echo "    systemctl --user unmask bt-agent.service && systemctl --user enable --now bt-agent.service"
echo
echo "Done. Reboot to reset the kernel settings."
