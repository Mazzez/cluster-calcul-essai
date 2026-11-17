#!/bin/bash
# seance 5 - execute par sudo sur un noeud : /etc/hosts, smartmontools, etat du disque
D="$(cd "$(dirname "$0")" && pwd)"
U="$(stat -c %U "$D")"
H="$(hostname)"
DISQUE="$(lsblk -dno NAME,TYPE,TRAN | awk '$2 == "disk" && $3 != "usb" && $1 !~ /^(zram|loop|ram)/ { print $1; exit }')"
{
  echo "== $(date '+%F %T') sur $H"
  if cmp -s /etc/hosts "$D/hosts.cluster"; then
    echo "/etc/hosts : déjà à jour"
  else
    [ -e /etc/hosts.avant-seance5 ] || cp -p /etc/hosts /etc/hosts.avant-seance5
    install -m 644 -o root -g root "$D/hosts.cluster" /etc/hosts && echo "/etc/hosts : remplacé (ancien fichier : /etc/hosts.avant-seance5)"
  fi
  if dpkg -s smartmontools > /dev/null 2>&1; then
    echo "smartmontools : déjà installé"
  elif dpkg -i "$D/smartmontools_7.4-3_amd64.deb" > "$D/dpkg_$H.txt" 2>&1; then
    echo "smartmontools : installé"
  else
    echo "smartmontools : ÉCHEC de l'installation (voir dpkg_$H.txt)"
  fi
  echo "disque relevé : /dev/$DISQUE"
} > "$D/racine_$H.txt" 2>&1
smartctl -i -H -A "/dev/$DISQUE" > "$D/smart_$H.txt" 2>&1
echo "code_smartctl=$?" >> "$D/smart_$H.txt"
smartctl -x "/dev/$DISQUE" > "$D/smart_complet_$H.txt" 2>&1
chown -R "$U:" "$D"
sed 's/^/    /' "$D/racine_$H.txt"
