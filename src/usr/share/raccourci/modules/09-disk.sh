# shellcheck shell=bash
# 09-disk.sh : disques et stockage

# @desc: Espace disque des systèmes de fichiers réels
# @cat: disk
# @usage: dfh
dfh() {
  df -hT -x tmpfs -x devtmpfs -x squashfs -x overlay -x efivarfs
}

# @desc: Arborescence des disques et partitions
# @cat: disk
# @usage: blk
blk() {
  lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT,LABEL
}

# @desc: Liste les montages, ou monte un périphérique
# @cat: disk
# @usage: mnt [peripherique dossier]
mnt() {
  if [ $# -eq 0 ]; then
    findmnt --real
  elif [ $# -eq 2 ]; then
    _rc_sudo mkdir -p -- "$2" && _rc_sudo mount "$1" "$2"
  else
    printf 'Usage : mnt [peripherique dossier]\n' >&2
    return 1
  fi
}

# @desc: Démonte un périphérique ou un dossier
# @cat: disk
# @usage: umnt <peripherique|dossier>
umnt() {
  _rc_need 'umnt <peripherique|dossier>' "${1:-}" || return 1
  _rc_sudo umount "$1"
}

# @desc: Utilisation des inodes
# @cat: disk
# @usage: inod
inod() {
  df -i -x tmpfs -x devtmpfs -x squashfs -x overlay
}

# @desc: Les 15 plus gros dossiers d'un chemin (sans changer de système de fichiers)
# @cat: disk
# @usage: dsk [chemin]
dsk() {
  _rc_sudo du -xh --max-depth=1 "${1:-/}" 2>/dev/null | sort -rh | head -n 15
}

# @desc: Santé SMART d'un disque
# @cat: disk
# @usage: smart <peripherique>
smart() {
  _rc_need 'smart <peripherique>   (ex : smart /dev/sda)' "${1:-}" || return 1
  _rc_tool smartctl smartmontools || return 1
  _rc_sudo smartctl -H -A "$1"
}

# @desc: Affiche l'usage du swap
# @cat: disk
# @usage: swap
swap() {
  swapon --show
  free -h | awk '/^Swap:/ {print "Swap : " $3 " / " $2}'
}

# @desc: Lance fstrim sur tous les systèmes de fichiers compatibles
# @cat: disk
# @usage: trim
trim() {
  _rc_sudo fstrim -av
}

# @desc: UUID et types des partitions (blkid)
# @cat: disk
# @usage: uuid
uuid() {
  _rc_sudo blkid
}

# @desc: Affiche /etc/fstab sans commentaires
# @cat: disk
# @usage: fstab
fstab() {
  grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' /etc/fstab
}
