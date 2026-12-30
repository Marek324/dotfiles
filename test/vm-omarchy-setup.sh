#!/usr/bin/env bash
# Root setup inside the "omarchy" test VM (an Arch cloud image), before
# check-restore.sh runs as the user "tester". Called by cloud-init.
#
# Turns pacman into omarchy's: its repo and pinned stable mirror (the host's
# pacman.conf and mirrorlist) and its signing keys (the host's omarchy-keyring
# files), so signatures stay checked. Then three changes that exist only in
# this throwaway VM, so restore.sh can run unattended:
#   - tester gets passwordless sudo (restore.sh uses sudo for pacman/yay)
#   - chsh needs no password (restore.sh switches the login shell)
#   - lingering, so tester has a systemd user manager and a session bus
set -eu
src=http://10.0.2.2:${PORT:-8000}/omarchy

# Only a summary goes to stdout (the result log); command output goes to a
# log in the VM, whose tail is printed if a step fails.
exec 3>&1 >/var/log/vmtest-setup.log 2>&1
trap 'echo "FAIL  omarchy VM setup failed at line $LINENO:" >&3; tail -15 /var/log/vmtest-setup.log | sed "s/^/      /" >&3' ERR

curl -fsS "$src/pacman.conf" -o /etc/pacman.conf
curl -fsS "$src/mirrorlist" -o /etc/pacman.d/mirrorlist
for k in omarchy.gpg omarchy-trusted omarchy-revoked; do
  curl -fsS "$src/$k" -o "/usr/share/pacman/keyrings/$k"
done
pacman-key --init
pacman-key --populate archlinux omarchy
# -Syy: the image already synced newer databases from rolling Arch mirrors,
# which a plain -Sy keeps; -uu: move its packages back to the pinned snapshot.
pacman -Syyuu --noconfirm --needed git sudo
# The keys are in pacman's keyring now; swap the copied files for the real
# omarchy-keyring package, which owns them on an omarchy machine.
rm -f /usr/share/pacman/keyrings/omarchy{.gpg,-trusted,-revoked}
pacman -S --noconfirm omarchy-keyring

echo 'tester ALL=(ALL) NOPASSWD: ALL' >/etc/sudoers.d/90-tester
chmod 440 /etc/sudoers.d/90-tester
sed -i '1i auth sufficient pam_permit.so' /etc/pam.d/chsh
loginctl enable-linger tester
for _ in $(seq 30); do [ -S "/run/user/$(id -u tester)/bus" ] && break; sleep 1; done
echo "INFO  omarchy repo, keys and mirror set up; $(pacman -Sl omarchy | wc -l) packages in [omarchy]" >&3
