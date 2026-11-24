#!/bin/bash
# seance 6 - execute par root (sudo) : depot local, logiciels, chrony
#   racine.sh depot SOURCE     maitre : depot copie depuis la cle, verifie, declare a apt
#   racine.sh chrony-maitre    maitre : chrony installe et regle en serveur de temps
#   racine.sh lancer ROLE      lance l'installation en arriere-plan (ROLE : maitre ou noeud)
#   racine.sh installer ROLE   l'installation elle-meme (appelee par « lancer »)
set -u
D="$(cd "$(dirname "$0")" && pwd)"
U="$(stat -c %U "$D")"
E="$D/etat_installation.txt"
L="$D/installation.log"
. "$D/paquets.conf"
export LC_ALL=C DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none
# --force-unsafe-io : dpkg n'attend pas l'écriture de chaque fichier sur ces disques durs lents
# (installation bien plus rapide) ; « sync » force l'écriture à la fin de l'installation.
APT_OPTS=(-y --no-install-recommends -o DPkg::Lock::Timeout=300 -o Dpkg::Options::=--force-unsafe-io
          -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)
[ "$(id -u)" = 0 ] || { echo "racine.sh : a lancer avec sudo"; exit 1; }

verifier_depot() { ( cd "$1" && sha256sum -c --quiet SHA256SUMS ) > "$D/verif_depot.txt" 2>&1; }
droits_depot()   { chown -R root:root /srv/depot && chmod -R u=rwX,go=rX /srv/depot; }
source_apt()     { install -m 644 -o root -g root "$D/depot.sources" /etc/apt/sources.list.d/depot.sources; }

mode_depot() {  # $1 = dossier depot de la cle
  local src=$1
  if [ -s /srv/depot/SHA256SUMS ] && cmp -s "$src/SHA256SUMS" /srv/depot/SHA256SUMS && verifier_depot /srv/depot; then
    echo "  /srv/depot est déjà à jour, empreintes vérifiées"
  else
    echo "  Copie de la clé vers /srv/depot ($(du -sm "$src" | cut -f1) Mo), environ une minute..."
    rm -rf /srv/depot.nouveau && mkdir -p /srv/depot.nouveau || return 1
    cp -r "$src/." /srv/depot.nouveau/ || return 1
    find /srv/depot.nouveau -name '._*' -delete; rm -f /srv/depot.nouveau/.DS_Store   # fichiers du Mac
    echo "  Vérification des empreintes..."
    verifier_depot /srv/depot.nouveau || return 2
    rm -rf /srv/depot && mv /srv/depot.nouveau /srv/depot || return 1
  fi
  droits_depot && source_apt || return 1
  apt-get update > "$D/apt_update.txt" 2>&1 || return 3
  apt-cache policy chrony | grep -q 'file:/srv/depot' || return 4
  return 0
}

configurer_chrony() {  # $1 = maitre | noeud
  local f=/etc/chrony/chrony.conf change=0
  [ -f "$f" ] || return 1
  [ -e "$f.avant-seance6" ] || cp -p "$f" "$f.avant-seance6"
  if grep -q '^pool ' "$f"; then sed -i 's/^pool /#pool /' "$f"; change=1; fi
  if [ "$1" = maitre ]; then
    if ! cmp -s "$D/chrony_maitre.conf" /etc/chrony/conf.d/cluster.conf; then
      install -m 644 -o root -g root "$D/chrony_maitre.conf" /etc/chrony/conf.d/cluster.conf; change=1
    fi
  elif ! cmp -s "$D/chrony_noeud.sources" /etc/chrony/sources.d/cluster.sources; then
    install -m 644 -o root -g root "$D/chrony_noeud.sources" /etc/chrony/sources.d/cluster.sources; change=1
  fi
  if [ "$change" = 1 ] || ! systemctl is-active --quiet chrony; then systemctl restart chrony; fi
  sleep 1; systemctl is-active --quiet chrony
}

mode_chrony_maitre() {
  if ! dpkg -s chrony > /dev/null 2>&1; then
    apt-get install "${APT_OPTS[@]}" chrony || return 1
  fi
  configurer_chrony maitre
}

mode_lancer() {  # $1 = maitre | noeud
  local p
  p=$(awk -F= '$1 == "pid" { p = $2 } END { print p }' "$E" 2> /dev/null)
  if [ -n "$p" ] && ! grep -q '^code=' "$E" && [ -r "/proc/$p/cmdline" ] && tr '\0' ' ' < "/proc/$p/cmdline" | grep -q racine.sh; then
    echo "  Installation déjà en cours sur $(hostname)."; return 0
  fi
  rm -f "$E" "$D/apt_statut.txt"; : > "$L"; chown "$U:" "$L"
  setsid nohup bash "$D/racine.sh" installer "$1" >> "$L" 2>&1 < /dev/null &
  local _; for _ in $(seq 20); do [ -s "$E" ] && break; sleep 0.5; done
  [ -s "$E" ] || echo "  Installation NON lancée sur $(hostname)."
}

fin()   { { echo "code=$1"; echo "message=$2"; echo "fin=$(date +%T)"; } >> "$E"; chown -R "$U:" "$D"; exit "$1"; }
etape() { echo "etape=$1" >> "$E"; }
nb_paquets() { dpkg-query -W -f='${db:Status-Abbrev}\n' | grep -c '^ii'; }

mode_installer() {  # $1 = maitre | noeud
  local role=$1 paquets code
  case "$role" in
    maitre) paquets="$P_COMMUNS $P_MAITRE" ;;
    noeud)  paquets="$P_COMMUNS $P_NOEUDS" ;;
    *) exit 1 ;;
  esac
  { echo "debut=$(date +%T)"; echo "pid=$$"; echo "role=$role"; echo "paquets_avant=$(nb_paquets)"; } > "$E"
  chown "$U:" "$E"
  etape "depot"
  if [ -d "$D/depot" ]; then
    verifier_depot "$D/depot" || fin 2 "depot abime pendant la copie (voir verif_depot.txt)"
    rm -rf /srv/depot && mkdir -p /srv && mv "$D/depot" /srv/depot || fin 3 "depot non deplace dans /srv/depot"
  elif [ -s /srv/depot/SHA256SUMS ]; then
    verifier_depot /srv/depot || fin 2 "depot abime dans /srv/depot (voir verif_depot.txt)"
  else
    fin 2 "depot absent"
  fi
  droits_depot; source_apt
  etape "logiciels"
  dpkg --configure -a
  apt-get update || fin 4 "apt-get update en echec"
  apt-get install "${APT_OPTS[@]}" -o APT::Status-Fd=3 $paquets 3> "$D/apt_statut.txt"
  code=$?
  sync
  [ "$code" = 0 ] || fin 5 "apt-get install en echec, code $code (voir installation.log)"
  etape "chrony"
  configurer_chrony "$role" || fin 6 "chrony ne demarre pas"
  echo "paquets_apres=$(nb_paquets)" >> "$E"
  dpkg-query -W -f='${Package}\t${Version}\n' $paquets > "$D/versions.tsv" 2> /dev/null
  dpkg-query -W -f='${db:Status-Abbrev}\t${Package}\t${Version}\t${Architecture}\n' | awk -F'\t' '$1 ~ /^ii/ { print $2 "\t" $3 "\t" $4 }' > "$D/paquets_apres.tsv"
  fin 0 "installation terminee"
}

case "${1:-}" in
  depot) mode_depot "$2" ;;
  chrony-maitre) mode_chrony_maitre ;;
  lancer) mode_lancer "$2" ;;
  installer) mode_installer "$2" ;;
  *) echo "usage : sudo bash racine.sh depot SOURCE | chrony-maitre | lancer ROLE"; exit 1 ;;
esac
