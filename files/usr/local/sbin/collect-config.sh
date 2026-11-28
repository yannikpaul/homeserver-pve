#!/bin/bash
# Sammelt die Host-Konfiguration (ohne Geheimnisse) und pusht sie nach GitHub.
set -euo pipefail
REPO=/root/homeserver-pve
cd "$REPO"
 
copy() {
  for f in "$@"; do
    [ -e "$f" ] || continue
    mkdir -p "$REPO/files$(dirname "$f")"
    cp -a "$f" "$REPO/files$f"
  done
}
 
copy /etc/pve/qemu-server/*.conf /etc/pve/lxc/*.conf \
     /etc/pve/storage.cfg /etc/pve/datacenter.cfg /etc/pve/jobs.cfg /etc/pve/mapping/*.cfg \
     /etc/network/interfaces /etc/hosts /etc/hostname /etc/fstab \
     /etc/modprobe.d/zfs.conf \
     /etc/systemd/system/zfs-load-key-tpm.service /usr/local/sbin/zfs-load-key-tpm.sh \
     /usr/local/sbin/collect-config.sh \
     /etc/sanoid/sanoid.conf /etc/smartd.conf /etc/hdparm.conf \
     /etc/nut/nut.conf /etc/nut/ups.conf /etc/nut/upsd.conf /etc/nut/upssched.conf /etc/nut/upssched-cmd \
     /etc/ssh/sshd_config.d/*.conf \
     /etc/apt/sources.list.d/*.sources /etc/apt/sources.list.d/*.list \
     /etc/proxmox-backup/datastore.cfg /etc/proxmox-backup/prune.cfg /etc/proxmox-backup/verification.cfg
 
# Konfiguration aus den Containern
mkdir -p "$REPO/files/ct"
pct exec 103 -- cat /etc/samba/smb.conf > "$REPO/files/ct/103-smb.conf" 2>/dev/null || true
 
# Zustand zum Nachschlagen
mkdir -p "$REPO/state"
zpool status            > "$REPO/state/zpool-status.txt"
zfs list -o name,used,avail,mountpoint,encryption,keystatus > "$REPO/state/zfs-list.txt"
zfs get -s local all    > "$REPO/state/zfs-local-props.txt"
pveversion -v           > "$REPO/state/pveversion.txt"
efibootmgr              > "$REPO/state/efibootmgr.txt" 2>/dev/null || true
lsblk -o NAME,SIZE,MODEL,SERIAL > "$REPO/state/lsblk.txt"
 
# Sicherheitsnetz: bricht ab, wenn etwas nach Passwort aussieht
if grep -r -i -E "^\s*(password|pass|secret)\s*[:=]\s*[^$ ]" "$REPO/files" >/dev/null; then
  echo "ABBRUCH: möglicher Klartext-Geheimnis-Eintrag gefunden:" >&2
  grep -r -n -i -E "^\s*(password|pass|secret)\s*[:=]\s*[^$ ]" "$REPO/files" >&2
  exit 1
fi
 
git add -A
git diff --cached --quiet || git commit -q -m "Stand $(date +%F)"
git push -q -u origin main
echo "OK: Konfiguration gesichert"
