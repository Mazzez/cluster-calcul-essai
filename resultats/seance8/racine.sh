#!/bin/bash
# seance 8 - execute par root (sudo) sur un noeud, depuis /var/tmp/seance8
#   racine.sh comptes               le compte d'installation quitte /home (dossier et cle dans /srv/comptes)
#   racine.sh nfs JETON EMPREINTE   /home et /srv/depot du maitre (NFS, montes au premier acces), puis controles
#   racine.sh nfs-retirer           retour aux dossiers locaux du noeud
#   racine.sh munge EMPREINTE       cle MUNGE du maitre installee, munge relance
#   racine.sh slurm                 slurm.conf (et cgroup.conf) installes, slurmd relance
set -u
D="$(cd "$(dirname "$0")" && pwd)"
. "$D/seance.conf"
v="INST_$(hostname)"; INST="${!v:-}"
export LC_ALL=C
[ "$(id -u)" = 0 ] || { echo "racine.sh : a lancer avec sudo"; exit 1; }
cd / || exit 1
S=""
ecr() { echo "$1" >> "$S"; }
debut() { S=$D/$1.txt; { echo "debut=$(date +%T)"; echo "hote=$(hostname)"; } > "$S"; chmod 644 "$S"; }
fin() { ecr "code=$1"; ecr "message=$2"; ecr "fin=$(date +%T)"; rm -f "$D/prive/munge.key"; sync; exit "$1"; }

# ------------------------------------------------ compte d'installation hors de /home
sessions() { ps -eo ruid=,euid=,pid=,comm= | awk -v u="$1" '$1 == u || $2 == u { printf "%s%s(%s)", s, $4, $3; s = " " }'; }
attendre_libre() {  # $1 numero, $2 secondes : plus aucun processus de ce compte (sessions fermees)
  local u=$1 t0 l
  t0=$(date +%s)
  while :; do
    l=$(ps -eo ruid=,euid=,comm= | awk -v u="$u" '$1 == u || $2 == u { print $3 }')
    [ -z "$l" ] && return 0
    # Seul reste le gestionnaire systemd de l'utilisateur, qui attend 10 s apres la deconnexion : on l'arrete.
    if [ -z "$(echo "$l" | grep -vxE 'systemd|\(sd-pam\)')" ]; then systemctl stop "user@$u.service" 2> /dev/null; fi
    [ $(( $(date +%s) - t0 )) -ge "$2" ] && return 1
    sleep 1
  done
}

mode_comptes() {
  local h nouveau u
  debut comptes
  { [ -n "$INST" ] && id "$INST" > /dev/null 2>&1; } || fin 2 "compte d'installation inconnu sur $(hostname)"
  h=$(getent passwd "$INST" | cut -d: -f6); nouveau=$COMPTES/$INST; u=$(id -u "$INST")
  ecr "compte=$INST"; ecr "avant=$h"
  if [ "$h" != "$nouveau" ]; then
    case "$h" in /home/*) ;; *) fin 3 "dossier inattendu pour $INST : $h" ;; esac
    [ ! -e "$nouveau" ] || fin 3 "$nouveau existe deja"
    attendre_libre "$u" 60 || fin 4 "session ouverte avec $INST : $(sessions "$u")"
    install -d -m 755 -o root -g root "$COMPTES"
    usermod -d "$nouveau" -m "$INST" 2> "$D/usermod.err" || fin 5 "usermod en echec : $(tr '\n' ' ' < "$D/usermod.err")"
  fi
  h=$(getent passwd "$INST" | cut -d: -f6)
  ecr "apres=$h"
  ecr "droits=$(stat -c '%U:%G %a' "$h" 2> /dev/null)"
  ecr "cle=$(grep -c 'ssh-' "$h/.ssh/authorized_keys" 2> /dev/null)"
  ecr "sudo=$(getent group sudo | cut -d: -f4)"
  { [ "$h" = "$nouveau" ] && [ -d "$nouveau" ]; } || fin 6 "dossier de $INST pas deplace"
  [ ! -e "/home/$INST" ] || fin 6 "/home/$INST existe encore"
  fin 0 "$INST : dossier $nouveau"
}

# ------------------------------------------------ partages NFS du maitre
BLOC_DEBUT="# >>> cluster ESSAI (seance 8) : partages NFS du maitre"
BLOC_FIN="# <<< cluster ESSAI (seance 8)"
OPTS="_netdev,nofail,x-systemd.automount,x-systemd.mount-timeout=30"
sans_bloc() { awk -v d="$BLOC_DEBUT" -v f="$BLOC_FIN" '$0 == d { s = 1 } !s { print } $0 == f { s = 0 }' /etc/fstab; }
retirer() {  # partages demontes, bloc retire de /etc/fstab : le noeud retrouve ses dossiers locaux
  local m t
  systemctl stop srv-depot.automount srv-depot.mount home.automount home.mount 2> /dev/null
  for m in /srv/depot /home; do
    while findmnt -n -o FSTYPE --mountpoint "$m" 2> /dev/null | grep -qE '^(nfs4?|autofs)$'; do umount -l "$m" 2> /dev/null || break; done
  done
  t=$(mktemp); sans_bloc > "$t" && cat "$t" > /etc/fstab; rm -f "$t"
  systemctl daemon-reload 2> /dev/null
  ecr "retire=oui"
}

mode_nfs() {
  local jeton=${1:-} emp=${2:-} t lu cle m
  debut nfs
  { [ -n "$jeton" ] && [ -n "$emp" ]; } || fin 2 "jeton ou empreinte manquant"
  [ "$(getent passwd "$INST" | cut -d: -f6)" = "$COMPTES/$INST" ] || fin 2 "$INST est encore dans /home : etape 2 d'abord"
  timeout 5 bash -c "exec 3<> /dev/tcp/$IP_MAITRE/2049" 2> /dev/null || fin 3 "le maitre ne repond pas sur le port NFS (2049)"
  [ -e /etc/fstab.avant-seance8 ] || cp -p /etc/fstab /etc/fstab.avant-seance8
  t=$(mktemp)
  { sans_bloc
    echo "$BLOC_DEBUT"
    printf 'maitre:/home\t\t/home\t\tnfs\trw,hard,%s\t0\t0\n' "$OPTS"
    printf 'maitre:/srv/depot\t/srv/depot\tnfs\tro,hard,%s\t0\t0\n' "$OPTS"
    echo "$BLOC_FIN"; } > "$t"
  cmp -s "$t" /etc/fstab || cat "$t" > /etc/fstab
  rm -f "$t"
  systemctl daemon-reload
  if ! systemctl start home.automount srv-depot.automount 2> "$D/nfs_start.err"; then
    retirer; fin 4 "montage impossible : $(tr '\n' ' ' < "$D/nfs_start.err")"
  fi
  # Le premier acces monte le partage. root lit comme « nobody » sur le partage : lectures faites par achour.
  lu=$(timeout 40 runuser -u "$EQUIPE" -- cat "$HOME_EQ/seance8/nfs/jeton" 2> "$D/nfs_home.err")
  ecr "home=$(findmnt -n -o SOURCE,FSTYPE -T "$HOME_EQ" 2> /dev/null | tail -n 1 | tr -s ' ' ',')"
  [ "$lu" = "$jeton" ] || { retirer; fin 5 "/home du maitre illisible ($(tr '\n' ' ' < "$D/nfs_home.err"))"; }
  cle=$(head -n 1 "$D/$EQUIPE.pub")
  timeout 20 runuser -u "$EQUIPE" -- grep -qxF -- "$cle" "$HOME_EQ/.ssh/authorized_keys" \
    || { retirer; fin 6 "cle du maitre absente de $HOME_EQ/.ssh/authorized_keys sur le maitre (etape 2)"; }
  for m in "$HOME_EQ" "$HOME_EQ/.ssh" "$HOME_EQ/.ssh/authorized_keys"; do
    t=$(timeout 20 runuser -u "$EQUIPE" -- stat -c '%U %a' "$m" 2> /dev/null)
    ecr "droits $m=$t"
    case "$t" in "$EQUIPE "*) ;; *) retirer; fin 6 "$m : proprietaire inattendu ($t)" ;; esac
    [ $(( 8#${t#* } & 8#022 )) = 0 ] || { retirer; fin 6 "$m modifiable par d'autres ($t) : SSH refuserait la cle"; }
  done
  [ "$(timeout 40 sha256sum /srv/depot/SHA256SUMS 2> /dev/null | cut -d' ' -f1)" = "$emp" ] \
    || { retirer; fin 7 "/srv/depot du maitre illisible"; }
  ecr "depot=$(findmnt -n -o SOURCE,FSTYPE,OPTIONS -T /srv/depot/SHA256SUMS 2> /dev/null | tail -n 1 | tr -s ' ' ',' | cut -c1-100)"
  if touch /srv/depot/.essai_ecriture 2> /dev/null; then
    rm -f /srv/depot/.essai_ecriture; retirer; fin 7 "/srv/depot n'est pas le partage du maitre (ecriture possible)"
  fi
  if apt-get -q update > "$D/apt_update.txt" 2>&1; then ecr "apt=ok"; else ecr "apt=echec"; fi
  fin 0 "partages du maitre en place"
}

mode_nfs_retirer() { debut nfs_retirer; retirer; fin 0 "partages retires, dossiers locaux"; }

# ------------------------------------------------ cle MUNGE du maitre
mode_munge() {
  local emp=${1:-} k=/etc/munge/munge.key c=$D/prive/munge.key a
  debut munge
  [ -n "$emp" ] || fin 2 "empreinte manquante"
  a=$(sha256sum "$k" 2> /dev/null | cut -d' ' -f1); ecr "avant=${a:0:16}"
  if [ "$a" != "$emp" ]; then
    [ -s "$c" ] || fin 2 "copie de la cle absente"
    [ "$(sha256sum "$c" | cut -d' ' -f1)" = "$emp" ] || fin 3 "copie de la cle abimee"
    if [ -e "$k" ] && [ ! -e "$k.avant-seance8" ]; then cp -p "$k" "$k.avant-seance8"; fi
    install -m 400 -o munge -g munge "$c" "$k" || fin 3 "installation de la cle impossible"
    ecr "copie=oui"
  fi
  rm -f "$c"
  if [ "$a" != "$emp" ] || ! systemctl is-active -q munge; then systemctl restart munge; sleep 1; fi
  systemctl is-active -q munge || fin 4 "munge ne demarre pas"
  [ "$(sha256sum "$k" | cut -d' ' -f1)" = "$emp" ] || fin 5 "cle differente de celle du maitre"
  munge -n 2> /dev/null | unmunge > /dev/null 2>&1 || fin 6 "munge en echec sur le noeud"
  fin 0 "cle du maitre en place"
}

# ------------------------------------------------ Slurm
mode_slurm() {
  local f
  debut slurm
  [ -s "$D/slurm.conf" ] || fin 2 "slurm.conf absent"
  install -d -m 755 /etc/slurm
  for f in slurm.conf cgroup.conf; do
    if [ -s "$D/$f" ]; then
      if ! cmp -s "$D/$f" "/etc/slurm/$f"; then
        if [ -e "/etc/slurm/$f" ] && [ ! -e "/etc/slurm/$f.avant-seance8" ]; then cp -p "/etc/slurm/$f" "/etc/slurm/$f.avant-seance8"; fi
        install -m 644 "$D/$f" "/etc/slurm/$f"
      fi
    elif [ -e "/etc/slurm/$f" ]; then
      mv -f "/etc/slurm/$f" "/etc/slurm/$f.retire-seance8"
    fi
  done
  ecr "empreinte=$(sha256sum /etc/slurm/slurm.conf | cut -c1-16)"
  systemctl enable slurmd > /dev/null 2>&1
  systemctl restart slurmd 2> "$D/slurmd_start.err"
  sleep 3
  if systemctl is-active -q slurmd; then fin 0 "slurmd actif"; fi
  journalctl -u slurmd -n 40 --no-pager > "$D/slurmd_journal.txt" 2>&1
  tail -n 40 /var/log/slurm/slurmd.log > "$D/slurmd_log.txt" 2> /dev/null
  fin 3 "slurmd ne demarre pas : $(grep -hiE 'error|fatal' "$D/slurmd_log.txt" "$D/slurmd_journal.txt" 2> /dev/null | tail -n 2 | tr '\n' ' ' | cut -c1-200)"
}

case "${1:-}" in
  comptes) mode_comptes ;;
  nfs) mode_nfs "${2:-}" "${3:-}" ;;
  nfs-retirer) mode_nfs_retirer ;;
  munge) mode_munge "${2:-}" ;;
  slurm) mode_slurm ;;
  *) echo "usage : sudo bash racine.sh comptes | nfs JETON EMPREINTE | nfs-retirer | munge EMPREINTE | slurm"; exit 1 ;;
esac
