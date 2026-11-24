#!/bin/bash
# seance 7 - execute par root (sudo) sur un noeud
#   racine.sh verif-lancer    lance en arriere-plan la verification des fichiers installes
#   racine.sh verif           la verification : dpkg --verify, reinstallation depuis /srv/depot, controle final
#   racine.sh achour-lancer   controles, puis lance en arriere-plan le changement de compte
#   racine.sh achour          achour prend le numero du maitre ; le compte d'installation passe a un autre numero
#   racine.sh restreindre     le compte d'installation perd sudo (lance par achour)
set -u
D="$(cd "$(dirname "$0")" && pwd)"
R=/var/tmp/seance7
. "$D/compte.conf"
v="INST_$(hostname)"; INST="${!v:-}"
export LC_ALL=C DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none
# Pas de --force-unsafe-io : dpkg attend que chaque fichier soit ecrit sur le disque.
APT_OPTS=(-y --no-install-recommends -o DPkg::Lock::Timeout=300
          -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)
[ "$(id -u)" = 0 ] || { echo "racine.sh : a lancer avec sudo"; exit 1; }
mkdir -p "$R" && chmod 755 "$R"

champ() { awk -F= -v k="$2" '$1 == k { v = substr($0, length(k) + 2) } END { print v }' "$1" 2> /dev/null; }
en_vie() { [ -n "$1" ] && [ -r "/proc/$1/cmdline" ] && tr '\0' ' ' < "/proc/$1/cmdline" | grep -q racine.sh; }

# ------------------------------------------------ verification des fichiers (dpkg --verify)
mode_verif_lancer() {
  local E=$R/etat_verif.txt _
  if [ -s "$E" ] && ! grep -q '^code=' "$E" && en_vie "$(champ "$E" pid)"; then
    echo "  Vérification déjà en cours sur $(hostname)."; return 0
  fi
  rm -f "$E" "$R/apt_statut.txt"
  setsid nohup bash "$D/racine.sh" verif > "$R/verif.log" 2>&1 < /dev/null &
  for _ in $(seq 20); do [ -s "$E" ] && break; sleep 0.5; done
  [ -s "$E" ] || { echo "  Vérification NON lancée sur $(hostname)."; return 1; }
}

fichier_deb() {  # paquet installe -> son .deb dans /srv/depot, a la meme version (rien s'il n'y est pas)
  local v f
  v=$(dpkg-query -W -f='${Version}' "$1" 2> /dev/null) || return 0
  f=$(apt-cache show "$1=$v" 2> /dev/null | awk '/^Filename:/ { print $2; exit }')
  if [ -n "$f" ] && [ -s "/srv/depot/$f" ]; then echo "/srv/depot/$f"; fi
}

tronque() {  # $1 fichier de configuration, $2 .deb : le fichier est-il le debut de l'original, coupe ?
  local o t r=1
  o=$(mktemp)
  dpkg-deb --fsys-tarfile "$2" 2> /dev/null | tar -xOf - ".$1" > "$o" 2> /dev/null
  t=$(stat -c %s "$1")
  if [ -s "$o" ] && [ "$t" -lt "$(stat -c %s "$o")" ] && cmp -s -n "$t" "$1" "$o"; then r=0; fi
  rm -f "$o"; return "$r"
}

analyser() {  # verify_avant.txt -> signales.tsv : chemin, nature, fichier de configuration, paquet, decision
  local l chemin conf nature p deb decision
  : > "$R/signales.tsv"
  cut -c13- "$R/verify_avant.txt" > "$R/chemins.txt"
  grep -xF -f "$R/chemins.txt" /var/lib/dpkg/info/*.list 2> /dev/null \
    | sed 's#^/var/lib/dpkg/info/##; s#\.list:#\t#' > "$R/chemin_paquet.tsv"
  while IFS= read -r l; do
    [ "${#l}" -gt 12 ] || continue
    chemin=${l:12}; conf=non; [ "${l:10:1}" = c ] && conf=oui
    if [ "${l:0:7}" = missing ] || [ ! -e "$chemin" ]; then nature=absent
    elif [ -f "$chemin" ] && [ ! -s "$chemin" ]; then nature=vide
    else nature=different; fi
    p=$(awk -F'\t' -v c="$chemin" '$2 == c { print $1; exit }' "$R/chemin_paquet.tsv")
    deb=""; [ -n "$p" ] && deb=$(fichier_deb "$p")
    if [ -z "$p" ]; then decision=inconnu
    elif [ "$conf" = oui ]; then
      if [ "$nature" = different ] && [ -n "$deb" ] && tronque "$chemin" "$deb"; then nature=tronque; fi
      if [ "$nature" = different ]; then decision=garder
      elif [ -n "$deb" ]; then decision=restaurer
      else decision=hors_depot; fi
    elif [ -n "$deb" ]; then decision=reinstaller
    else decision=hors_depot; fi
    printf '%s\t%s\t%s\t%s\t%s\n' "$chemin" "$nature" "$conf" "${p:-?}" "$decision" >> "$R/signales.tsv"
  done < "$R/verify_avant.txt"
  awk -F'\t' '$5 == "reinstaller" || $5 == "restaurer" { print $4 }' "$R/signales.tsv" | sort -u > "$R/a_reinstaller.txt"
}

compter() { awk -F'\t' -v c="$1" -v v="$2" '$c == v { k++ } END { print k + 0 }' "$R/signales.tsv"; }

mode_verif() {
  local E=$R/etat_verif.txt t0 code cm="" hors r p
  ecr() { echo "$1" >> "$E"; }
  fin() { ecr "code=$1"; ecr "message=$2"; ecr "fin=$(date +%T)"; sync; exit "$1"; }
  { echo "debut=$(date +%T)"; echo "t0=$(date +%s)"; echo "pid=$$"; } > "$E"; chmod 644 "$E"
  rm -f "$R"/verify_avant.* "$R"/verify_apres.* "$R/signales.tsv" "$R/a_reinstaller.txt" "$R/reinstallation.log" "$R/plan.txt"
  ecr "etape=preparation"
  grep -rslE -- 'unsafe-io' /etc/dpkg/dpkg.cfg /etc/dpkg/dpkg.cfg.d /etc/apt/apt.conf /etc/apt/apt.conf.d > "$R/unsafe_io.txt" 2> /dev/null
  ecr "unsafe_io=$(grep -c . "$R/unsafe_io.txt")"
  dpkg --audit > "$R/audit.txt" 2>&1
  if [ -s "$R/audit.txt" ]; then ecr "audit=reprise"; dpkg --configure -a > "$R/audit_reprise.txt" 2>&1; fi
  ( cd /srv/depot && sha256sum -c --quiet SHA256SUMS ) > "$R/verif_depot.txt" 2>&1 || fin 2 "depot /srv/depot abime (voir verif_depot.txt)"
  apt-get update > "$R/apt_update.txt" 2>&1 || fin 3 "apt-get update en echec (voir apt_update.txt)"
  ecr "etape=verification"
  t0=$(date +%s)
  dpkg --verify > "$R/verify_avant.txt" 2> "$R/verify_avant.err"
  ecr "duree_verification=$(( $(date +%s) - t0 ))"
  analyser
  # Paquets restes a moitie installes (coupure pendant une installation) : reinstalles aussi.
  dpkg-query -W -f='${db:Status-Abbrev}\t${binary:Package}\n' 2> /dev/null \
    | awk -F'\t' '$1 ~ /^[ih]/ && substr($1, 2, 1) != "i" { print $2 }' > "$R/etats_incomplets.txt"
  while read -r p; do [ -n "$(fichier_deb "$p")" ] && echo "$p"; done < "$R/etats_incomplets.txt" >> "$R/a_reinstaller.txt"
  sort -u -o "$R/a_reinstaller.txt" "$R/a_reinstaller.txt"
  ecr "n_incomplets=$(grep -c . "$R/etats_incomplets.txt")"
  ecr "n_signales=$(grep -c . "$R/signales.tsv")"
  ecr "n_vides=$(compter 2 vide)"; ecr "n_absents=$(compter 2 absent)"; ecr "n_tronques=$(compter 2 tronque)"
  ecr "n_gardes=$(compter 5 garder)"; ecr "n_paquets=$(grep -c . "$R/a_reinstaller.txt")"
  ecr "n_abimes=$(awk -F'\t' '$5 != "garder"' "$R/signales.tsv" | grep -c .)"
  ecr "n_differents=$(awk -F'\t' '$5 != "garder" && $2 == "different"' "$R/signales.tsv" | grep -c .)"
  hors=$(( $(compter 5 hors_depot) + $(compter 5 inconnu) ))
  ecr "n_hors_depot=$hors"
  if [ ! -s "$R/a_reinstaller.txt" ]; then
    [ "$hors" = 0 ] || fin 7 "$hors fichier(s) signale(s) dans des paquets absents du depot"
    fin 0 "aucun fichier abime"
  fi
  # Fichiers de configuration abimes : ranges dans /var/tmp/seance7/mis_de_cote (hors de /etc, ou un
  # dossier comme logrotate.d les lirait encore), pour que dpkg remette ceux du paquet.
  awk -F'\t' '$5 == "restaurer" && $2 != "absent" { print $1 }' "$R/signales.tsv" \
    | while IFS= read -r f; do mkdir -p "$R/mis_de_cote${f%/*}" && mv -f "$f" "$R/mis_de_cote$f"; done
  grep -q $'\trestaurer$' "$R/signales.tsv" && cm="-o Dpkg::Options::=--force-confmiss"
  ecr "etape=reinstallation"
  # shellcheck disable=SC2046,SC2086
  apt-get install --reinstall -s "${APT_OPTS[@]}" $cm $(cat "$R/a_reinstaller.txt") > "$R/plan.txt" 2>&1
  r=$(grep -E '^[0-9]+ upgraded, [0-9]+ newly installed, [0-9]+ reinstalled, [0-9]+ to remove' "$R/plan.txt")
  if ! echo "$r" | grep -qE '^0 upgraded, 0 newly installed, [0-9]+ reinstalled, 0 to remove'; then
    fin 4 "reinstallation refusee : apt voudrait aussi ajouter, changer ou retirer des paquets (voir plan.txt)"
  fi
  # shellcheck disable=SC2046,SC2086
  apt-get install --reinstall "${APT_OPTS[@]}" $cm -o APT::Status-Fd=3 $(cat "$R/a_reinstaller.txt") \
    3> "$R/apt_statut.txt" > "$R/reinstallation.log" 2>&1
  code=$?
  sync
  [ "$code" = 0 ] || fin 5 "apt-get install --reinstall en echec, code $code (voir reinstallation.log)"
  ecr "n_reinstalles=$(grep -c . "$R/a_reinstaller.txt")"
  ecr "etape=controle_final"
  # shellcheck disable=SC2046
  dpkg --verify $(cat "$R/a_reinstaller.txt") > "$R/verify_apres.txt" 2> "$R/verify_apres.err"
  cut -c13- "$R/verify_apres.txt" > "$R/chemins_apres.txt"
  awk -F'\t' -v OFS='\t' -v liste="$R/chemins_apres.txt" '
    BEGIN { while ((getline c < liste) > 0) encore[c] = 1 }
    $5 == "reinstaller" || $5 == "restaurer" {
      if (!($1 in encore)) r = "repare"
      else { cmd = "test -s \"" $1 "\""; r = (system(cmd) == 0) ? "modifie_par_le_paquet" : "encore_abime" }
      print $1, r }' "$R/signales.tsv" > "$R/resultat.tsv"
  ecr "n_repares=$(awk -F'\t' '$2 == "repare"' "$R/resultat.tsv" | grep -c .)"
  ecr "n_modifies=$(awk -F'\t' '$2 == "modifie_par_le_paquet"' "$R/resultat.tsv" | grep -c .)"
  r=$(awk -F'\t' '$2 == "encore_abime"' "$R/resultat.tsv" | grep -c .)
  ecr "n_restants=$r"
  [ "$r" = 0 ] || fin 6 "$r fichier(s) encore abime(s) apres reinstallation"
  [ "$hors" = 0 ] || fin 7 "$hors fichier(s) signale(s) dans des paquets absents du depot"
  fin 0 "fichiers repares"
}

# ------------------------------------------------ compte achour au numero du maitre
numero_libre() { local n=$1; while getent passwd "$n" > /dev/null || getent group "$n" > /dev/null; do n=$((n + 1)); done; echo "$n"; }
numero_inst() {  # nouveau numero de INST : celui de son groupe s'il a deja quitte G0, sinon le premier libre
  local g
  if [ "$(id -u "$INST")" != "$U0" ]; then id -u "$INST"; return; fi
  g=$(id -g "$INST")
  if [ "$g" != "$G0" ] && ! getent passwd "$g" > /dev/null; then echo "$g"; else numero_libre 1001; fi
}
sessions() { ps -eo ruid=,euid=,pid=,comm= | awk -v u="$1" '$1 == u || $2 == u { printf "%s%s(%s)", s, $4, $3; s = " " }'; }

attendre_libre() {  # $1 numero, $2 secondes : plus aucun processus avec ce numero (sessions fermees)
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

controles_achour() {  # avant de lancer : refuse tout ce qui n'est pas prevu
  local autres g0
  [ -n "$INST" ] || { echo "  ÉCHEC : compte d'installation inconnu pour $(hostname)"; return 2; }
  id "$INST" > /dev/null 2>&1 || { echo "  ÉCHEC : le compte $INST n'existe pas sur $(hostname)"; return 2; }
  autres=$(getent passwd | awk -F: -v u="$U0" -v a="$EQUIPE" -v i="$INST" '$3 == u && $1 != a && $1 != i { printf "%s ", $1 }')
  [ -z "$autres" ] || { echo "  ÉCHEC : le numéro $U0 appartient déjà à : $autres"; return 3; }
  g0=$(getent group "$G0" | cut -d: -f1)
  case "$g0" in ""|"$EQUIPE"|"$INST") ;; *) echo "  ÉCHEC : le groupe numéro $G0 est déjà « $g0 »"; return 3 ;; esac
  if id "$EQUIPE" > /dev/null 2>&1 && [ "$(id -u "$EQUIPE")" != "$U0" ]; then
    echo "  ÉCHEC : $EQUIPE existe déjà avec le numéro $(id -u "$EQUIPE")"; return 3
  fi
  if sshd -T 2> /dev/null | grep -qiE '^(allowusers|allowgroups) '; then
    echo "  ÉCHEC : le serveur SSH n'accepte que certains comptes (AllowUsers ou AllowGroups)"; return 3
  fi
  [ -s "$D/$EQUIPE.pub" ] || { echo "  ÉCHEC : clé SSH du maître absente"; return 2; }
  return 0
}

mode_achour_lancer() {
  local E=$R/etat_achour.txt _
  controles_achour || exit $?
  if [ -s "$E" ] && ! grep -q '^code=' "$E" && en_vie "$(champ "$E" pid)"; then
    echo "  Changement déjà en cours sur $(hostname)."; exit 0
  fi
  if [ "$(id -u "$INST")" = "$U0" ]; then
    echo "  $INST a le numéro $U0 : il passera au numéro $(numero_inst) ; $EQUIPE prendra le $U0."
    echo "  Le changement se fait dès que la connexion se ferme."
  else
    echo "  $EQUIPE sera créé ou complété ($U0:$G0, sudo, clé du maître)."
  fi
  rm -f "$E"
  setsid nohup bash "$D/racine.sh" achour > "$R/achour.log" 2>&1 < /dev/null &
  for _ in $(seq 10); do [ -s "$E" ] && break; sleep 0.3; done
  [ -s "$E" ] || { echo "  Changement NON lancé sur $(hostname)."; exit 1; }
}

mode_achour() {
  local E=$R/etat_achour.txt N t0 k h="$D/prive/$EQUIPE.hash" cle
  ecr() { echo "$1" >> "$E"; }
  fin() { ecr "code=$1"; ecr "message=$2"; ecr "fin=$(date +%T)"; rm -f "$h"; sync; exit "$1"; }
  { echo "debut=$(date +%T)"; echo "pid=$$"; echo "inst=$INST"; } > "$E"; chmod 644 "$E"
  controles_achour > "$R/controles_achour.txt" 2>&1 || fin 2 "$(tr '\n' ' ' < "$R/controles_achour.txt")"
  N=$(numero_inst)
  ecr "n=$N"
  ecr "avant=$INST $(id -u "$INST"):$(id -g "$INST") $EQUIPE $(id -u "$EQUIPE" 2> /dev/null || echo -):$(id -g "$EQUIPE" 2> /dev/null || echo -)"
  # 1. Attendre que personne ne soit connecte avec le numero U0 (sessions de INST)
  if [ "$(id -u "$INST")" = "$U0" ]; then
    ecr "etape=attente"
    attendre_libre "$U0" 100 || fin 3 "sessions encore ouvertes avec le numero $U0 : $(sessions "$U0")"
  fi
  # 2. Groupes : celui de INST passe a N, achour prend G0
  ecr "etape=groupes"
  if [ "$(getent group "$G0" | cut -d: -f1)" = "$INST" ]; then
    groupmod -g "$N" "$INST" || fin 4 "groupmod $INST en echec"
  fi
  getent group "$EQUIPE" > /dev/null || groupadd -g "$G0" "$EQUIPE" || fin 4 "groupadd $EQUIPE en echec"
  # 3. Compte achour, numero U0 (partage un instant avec INST : l'acces par cle reste ouvert a tout moment)
  ecr "etape=compte"
  if ! id "$EQUIPE" > /dev/null 2>&1; then
    useradd -o -u "$U0" -g "$G0" -G sudo -m -s "$SHELL_EQ" -c "$GECOS_EQ" "$EQUIPE" || fin 5 "useradd $EQUIPE en echec"
  elif ! id -nG "$EQUIPE" | grep -qw sudo; then
    usermod -a -G sudo "$EQUIPE" || fin 5 "usermod -G sudo $EQUIPE en echec"
  fi
  # 4. Mot de passe d'achour (celui du maitre) et cle SSH du maitre
  if [ -s "$h" ]; then
    if chpasswd -e < "$h"; then ecr "mdp=copie"; else ecr "mdp=echec"; fi
  else
    ecr "mdp=absent"
  fi
  rm -f "$h"
  k="/home/$EQUIPE/.ssh"; cle=$(head -n 1 "$D/$EQUIPE.pub")
  install -d -m 700 -o "$U0" -g "$G0" "$k"
  grep -qxF -- "$cle" "$k/authorized_keys" 2> /dev/null || echo "$cle" >> "$k/authorized_keys"
  chown "$U0:$G0" "$k/authorized_keys"; chmod 600 "$k/authorized_keys"
  if [ -d /var/lib/sudo/lectured ]; then touch "/var/lib/sudo/lectured/$EQUIPE"; fi
  # 5. INST quitte le numero U0 (usermod refuse tant qu'une session utilise ce numero : on attend)
  ecr "etape=numero"
  if [ "$(id -u "$INST")" = "$U0" ]; then
    t0=$(date +%s)
    until usermod -u "$N" "$INST" 2> "$R/usermod.err"; do
      [ $(( $(date +%s) - t0 )) -ge 120 ] && fin 6 "usermod -u $N $INST en echec : $(tr '\n' ' ' < "$R/usermod.err")"
      attendre_libre "$U0" 20; sleep 1
    done
  fi
  # 6. Fichiers de INST restes au numero U0 ou au groupe G0
  find "/home/$INST" -xdev -uid "$U0" -exec chown -h "$N" {} + 2> /dev/null
  find "/home/$INST" -xdev -gid "$G0" -exec chgrp -h "$N" {} + 2> /dev/null
  for k in "/var/spool/cron/crontabs/$INST" "/var/mail/$INST"; do [ -e "$k" ] && chown "$N:$N" "$k"; done
  # 7. Controles
  ecr "apres=$INST $(id -u "$INST"):$(id -g "$INST") $EQUIPE $(id -u "$EQUIPE"):$(id -g "$EQUIPE")"
  if [ "$(id -u "$EQUIPE")" != "$U0" ] || [ "$(id -g "$EQUIPE")" != "$G0" ] || ! id -nG "$EQUIPE" | grep -qw sudo; then
    fin 7 "compte $EQUIPE incomplet"
  fi
  [ "$(getent passwd | awk -F: -v u="$U0" '$3 == u' | grep -c .)" = 1 ] || fin 7 "numero $U0 encore partage"
  fin 0 "$EQUIPE pret ($U0:$G0, sudo, cle du maitre) ; $INST passe a $N:$N"
}

# ------------------------------------------------ administration reservee a achour
mode_restreindre() {  # $1 = jeton donne par le maitre, pour reconnaitre ce passage
  local S=$R/restreindre.txt
  {
    echo "jeton=${1:-}"
    echo "date=$(date +%T)"
    echo "par=${SUDO_USER:-?}"
    echo "sudo_avant=$(getent group sudo | cut -d: -f4)"
  } > "$S"; chmod 644 "$S"
  if [ "${SUDO_USER:-}" != "$EQUIPE" ] || ! id -nG "$EQUIPE" | grep -qw sudo; then
    { echo "code=2"; echo "message=lancer avec le compte $EQUIPE, membre de sudo"; } >> "$S"; exit 2
  fi
  if [ -n "$INST" ] && id -nG "$INST" 2> /dev/null | grep -qw sudo; then gpasswd -d "$INST" sudo > /dev/null; fi
  {
    echo "sudo_apres=$(getent group sudo | cut -d: -f4)"
    echo "root=$(passwd -S root | awk '{ print $2 }')"
    echo "sudoers_d=$(for x in /etc/sudoers.d/*; do [ -e "$x" ] && [ "${x##*/}" != README ] && printf '%s ' "${x##*/}"; done)"
  } >> "$S"
  if [ "$(getent group sudo | cut -d: -f4)" = "$EQUIPE" ]; then
    { echo "code=0"; echo "message=administration reservee a $EQUIPE"; } >> "$S"
  else
    { echo "code=4"; echo "message=autres membres de sudo : $(getent group sudo | cut -d: -f4)"; } >> "$S"
  fi
}

case "${1:-}" in
  verif-lancer) mode_verif_lancer ;;
  verif) mode_verif ;;
  achour-lancer) mode_achour_lancer ;;
  achour) mode_achour ;;
  restreindre) mode_restreindre "${2:-}" ;;
  *) echo "usage : sudo bash racine.sh verif-lancer | achour-lancer | restreindre"; exit 1 ;;
esac
