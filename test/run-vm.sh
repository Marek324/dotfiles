#!/usr/bin/env bash
# Boot one cloud image and run check.sh in it. Called by test/run.sh.
#
# usage: run-vm.sh <name> <image> <profile> <packages...>
# env:   WORK    work dir holding www/ (check.sh, repo.bundle) and the logs
#        EXTRA   optional raw disk; a btrfs root grows onto it (small images)
#        MEM     guest RAM in MiB (default 1280), CPUS (default 2)
#        TIMEOUT seconds before the VM is killed (default 1500)
#        SETUP   script in www/ to run as root first (e.g. vm-omarchy-setup.sh)
#        CHECK   script in www/ to run as tester (default check.sh, which also
#                gets the profile); packages may then be empty
#
# The image runs with -snapshot, so nothing is written back to it. cloud-init
# reads its config over HTTP from www/ (served on the host's loopback, which
# the guest sees as 10.0.2.2), installs the packages, runs check.sh as the
# user "tester", prints the result on the serial console and powers off.
set -u
name=$1 img=$2 profile=$3
shift 3
: "${WORK:?set WORK}"
www=$WORK/www
pkgs=$(printf '%s, ' "$@")
pkgs=${pkgs%, }
port=${PORT:-8000}
check=${CHECK:-check.sh}
setup_cmd=
[[ -n ${SETUP:-} ]] && setup_cmd="curl -fsS http://10.0.2.2:$port/$SETUP | PORT=$port bash 2>&1 | sed 's/^/VMTEST /' > /dev/ttyS0;"

printf 'instance-id: vmtest-%s\nlocal-hostname: vmtest-%s\n' "$name" "$name" >"$www/meta-data"
: >"$www/vendor-data"
cat >"$www/user-data" <<EOF
#cloud-config
users:
  - name: tester
    shell: /bin/bash
    lock_passwd: true
bootcmd:
  - [sh, -c, "if [ -b /dev/vdb ] && findmnt -no FSTYPE / | grep -q btrfs; then btrfs device add -f /dev/vdb /; fi; echo \"VMTEST INFO  root fs \$(findmnt -no FSTYPE /), \$(df -h --output=size,avail / | tail -1)\" > /dev/ttyS0"]
package_update: ${PKG_UPDATE:-true}
packages: [${pkgs}]
runcmd:
  - [sh, -c, "curl -fsS http://10.0.2.2:$port/$check -o /tmp/check.sh && curl -fsS http://10.0.2.2:$port/repo.bundle -o /tmp/repo.bundle && chmod 644 /tmp/check.sh /tmp/repo.bundle && $setup_cmd su - tester -c 'bash /tmp/check.sh /tmp/repo.bundle $profile' 2>&1 | sed 's/^/VMTEST /' > /dev/ttyS0; echo VMTEST_DONE > /dev/ttyS0; poweroff"]
EOF

(cd "$www" && exec python3 -m http.server "$port" --bind 127.0.0.1) >"$WORK/$name.http.log" 2>&1 &
http=$!
trap 'kill $http 2>/dev/null' EXIT
sleep 1
# Another server on the port (say, a leftover run) would hand the guest a
# stale check.sh and bundle, so make sure this one is up and serving ours.
if ! kill -0 "$http" 2>/dev/null || ! curl -fsS "http://127.0.0.1:$port/check.sh" | cmp -s - "$www/check.sh"; then
  echo "FAIL  could not serve $www on port $port (in use? set PORT=...)"
  exit 1
fi

extra=()
[[ -n ${EXTRA:-} ]] && extra=(-drive "file=$EXTRA,if=virtio,format=raw")

timeout "${TIMEOUT:-1500}" qemu-system-x86_64 -enable-kvm -cpu host -m "${MEM:-1280}" -smp "${CPUS:-2}" \
  -snapshot -drive "file=$img,if=virtio" "${extra[@]}" \
  -nic user,model=virtio-net-pci \
  -smbios "type=1,serial=ds=nocloud;s=http://10.0.2.2:$port/" \
  -display none -monitor none -serial "file:$WORK/$name.serial"
rc=$?
((rc == 0)) || echo "FAIL  qemu exited $rc (timeout ${TIMEOUT:-1500} s)"

grep -a '^VMTEST' "$WORK/$name.serial" | sed 's/^VMTEST //' | tr -d '\r' >"$WORK/$name.result"
cat "$WORK/$name.result"
grep -q '^RESULT fails=0' "$WORK/$name.result"
