# system/

Files outside `$HOME` that `manifest/restore.sh` installs with sudo. Unlike
the profiles, these are **copied**, not symlinked (root owns them).

- `all/files/` mirrors `/` and is installed on every machine.
- `machine/<board>/files/` mirrors `/` and is installed only on the machine
  whose `/sys/class/dmi/id/board_name` is `<board>`: hardware fixes.
- `groups.txt` lists extra groups your user is added to (one per line).

`manifest/update-manifest.sh` copies the live versions of files tracked here
back into the repo, so edits made on the machine show up as drift. To track a
new file, copy it into the matching folder yourself.

## Machines

- `84DA`: HP OMEN 15-dc0xxx (Realtek ALC295). `alsa-omen.conf` loads
  `hda-omen-mic.fw`, which tells the kernel the headphone jack has no mic, so
  the internal mic stays usable with headphones plugged in. Needs a reboot.
