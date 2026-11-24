#!/bin/bash
# =====================================================================
#  seance7.sh - Cluster de calcul de l'ESSAI, seance 7 (mardi 24 novembre 2026)
#
#  A lancer sur le MAITRE, avec le compte achour, dans un terminal ouvert
#  sur la cle USB « sarra » :
#      bash seance7.sh        menu des etapes
#      bash seance7.sh 3      une seule etape (ici la 3)
#
#  Chaque etape verifie son resultat et affiche REUSSI ou ECHEC.
#  Une etape peut etre relancee sans risque : ce qui est deja fait est saute.
#  La verification des fichiers (etape 1) continue seule sur les noeuds.
#  Resultats : dossier ~/seance7 du maitre, copie sur la cle USB a l'etape 7.
# =====================================================================

if [ -z "${BASH_VERSION:-}" ]; then echo "Lancer avec : bash seance7.sh"; exit 1; fi
set -u

VERSION="seance7.sh, version du 24 novembre 2026"
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TRAVAIL="$HOME/seance7"
JOURNAL="$TRAVAIL/journal_seance7.txt"
EQUIPE=achour                       # compte unique de l'équipe, le même sur les cinq postes
NOEUDS="noeud01 noeud02 noeud03 noeud04"
COUPES="noeud02 noeud03"            # coupure de courant pendant l'installation du 23 novembre
TEMOIN=noeud01                      # étape 5 : nœud témoin
CIBLE=noeud04                       # étape 5 : 745 retransmissions le 23 novembre
declare -A IP=([maitre]=172.20.0.1 [noeud01]=172.20.0.11 [noeud02]=172.20.0.12 [noeud03]=172.20.0.13 [noeud04]=172.20.0.14)
declare -A INSTALL=([noeud01]=amara [noeud02]=touati [noeud03]=maalla [noeud04]=bhouri)
declare -A NOMS=(
  [1]="noeud02, noeud03 : fichiers vérifiés"
  [2]="Compte achour sur les quatre nœuds"
  [3]="Contrôle des comptes (cinq postes)"
  [4]="Dépôt Git du projet (/srv/git)"
  [5]="Débit de noeud04 vers le maître"
  [6]="Administration réservée à achour"
  [7]="Bilan et copie sur la clé USB"
)
DEPOT_GIT=/srv/git/cluster-calcul-essai.git
BUNDLE=cluster-calcul-essai.bundle          # copie du dépôt GitHub, faite sur le Mac (git bundle)
GIT_NOM="Équipe cluster ESSAI"
GIT_COURRIEL="achour@maitre"
R_NOEUD=/var/tmp/seance7                    # relevés écrits par root sur les nœuds, lisibles par tous les comptes
SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=5)
FICHIERS_NOEUD=(racine.sh compte.conf "$EQUIPE.pub")
U0=""; G0=""                                # numéros d'achour sur le maître (lus au départ)

VERT=$'\033[32m'; ROUGE=$'\033[31m'; JAUNE=$'\033[33m'; GRAS=$'\033[1m'; FIN=$'\033[0m'

# ---------------------------------------------------------------- affichage
note()    { echo "$(date +%T) $*" >> "$JOURNAL"; }
titre()   { printf '\n%s%s%s\n' "$GRAS" "$*" "$FIN"; note "===== $*"; }
info()    { printf '  %s\n' "$*"; note "        $*"; }
ok()      { printf '  %sRÉUSSI%s  %s\n' "$VERT" "$FIN" "$*"; note "REUSSI  $*"; }
echec()   { printf '  %sÉCHEC%s   %s\n' "$ROUGE" "$FIN" "$*"; note "ECHEC   $*"; }
attention() { printf '  %sATTENTION%s %s\n' "$JAUNE" "$FIN" "$*"; note "ATTENTION $*"; }
conseil() { printf '          %s-> %s%s\n' "$JAUNE" "$*" "$FIN"; note "        -> $*"; }
demande() { printf '\n  %s%s%s  (clavier du maître : %s)\n' "$GRAS" "$*" "$FIN" "$(clavier)"; note "        $*"; }
clavier() { local d; d=$(setxkbmap -query 2> /dev/null | awk '/^layout/ { print $2 }'); echo "${d:-?}"; }
etat()    { printf '%s\n' "$2" > "$TRAVAIL/etat/etape$1"; }
lire_etat() { if [ -s "$TRAVAIL/etat/etape$1" ]; then cat "$TRAVAIL/etat/etape$1"; else echo "à faire"; fi; }
pad()     { local s="$1" n="$2"; printf '%s%*s' "$s" $(( n > ${#s} ? n - ${#s} : 0 )) ''; }
pause()   { echo; read -r -p "  Photo de l'écran si besoin, puis Entrée pour revenir au menu... " _ || true; }
virgule() { echo "${1//./,}"; }
champ()   { awk -F= -v k="$2" '$1 == k { v = substr($0, length(k) + 2) } END { print v }' "$1" 2> /dev/null; }
duree_s() { local s=${1:-0}; [[ "$s" =~ ^[0-9]+$ ]] || s=0; if [ "$s" -ge 60 ]; then printf '%d min %02d s' $((s / 60)) $((s % 60)); else printf '%d s' "$s"; fi; }

ecrire() {  # $1 = fichier ; contenu lu sur l'entrée standard ; remplacé seulement s'il change
  local t; t=$(mktemp "$1.XXXXXX")
  cat > "$t"; chmod 644 "$t"
  if cmp -s "$t" "$1"; then rm -f "$t"; else mv -f "$t" "$1"; fi
}

# ---------------------------------------------------------------- connexions
# Le script donne toujours le compte (-l) : achour quand il existe sur le nœud,
# sinon le compte d'installation (amara, touati, maalla, bhouri), comme aux séances 5 et 6.
repond() { ping -c 1 -W 2 -q "$1" > /dev/null 2>&1; }
ssh_l()  { local n=$1 l=$2; shift 2; ssh -n "${SSH_OPTS[@]}" -l "$l" "$n" "$@"; }
cle_ok() { ssh_l "$1" "$2" true > /dev/null 2>&1; }
eq_entre() {  # $1 nœud : achour entre-t-il par clé ? Un refus est retenu 60 s : le serveur SSH du nœud
  # bloque un moment le maître après plusieurs refus rapprochés (« refuse les connexions pour un moment »).
  local f="$TRAVAIL/etat/sans_achour_$1" t
  t=$(cat "$f" 2> /dev/null || echo 0)
  [ $(( $(date +%s) - t )) -lt 60 ] && return 1
  if cle_ok "$1" "$EQUIPE"; then rm -f "$f"; return 0; fi
  date +%s > "$f"; return 1
}
compte_pour() {  # compte qui entre par clé sur le nœud : achour d'abord, sinon le compte d'installation
  if eq_entre "$1"; then echo "$EQUIPE"; elif cle_ok "$1" "${INSTALL[$1]}"; then echo "${INSTALL[$1]}"; else return 1; fi
}
admin_pour() {  # compte qui entre par clé, membre de sudo et avec un mot de passe : achour d'abord
  local l r
  for l in "$EQUIPE" "${INSTALL[$1]}"; do
    if [ "$l" = "$EQUIPE" ] && ! eq_entre "$1"; then continue; fi
    r=$(ssh_l "$1" "$l" 'echo " $(id -nG) "; passwd -S 2> /dev/null' 2> /dev/null) || continue
    if [[ "$r" == *" sudo "* ]] && [ "$(echo "$r" | awk 'NR == 2 { print $2 }')" = P ]; then echo "$l"; return 0; fi
  done
  return 1
}
texte_mdp() {  # $1 nœud, $2 compte
  if [ "$2" = "$EQUIPE" ]; then echo "$1 : mot de passe de $EQUIPE (le même que sur le maître) :"
  else echo "$1 : mot de passe de $2 (celui de $1) :"; fi
}
sudo_noeud() {  # $1 nœud, $2 compte, $3 commande : sudo, avec le mot de passe tapé au clavier
  demande "$(texte_mdp "$1" "$2")"
  ssh -q -t "${SSH_OPTS[@]}" -l "$2" "$1" "sudo $3"
}
sudo_maitre() {  # demande le mot de passe du maître seulement s'il n'est plus en mémoire
  sudo -n true 2> /dev/null && return 0
  demande "Mot de passe de $(id -un) (le compte du maître) :"
  sudo -v
}
envoyer() {  # $1 nœud, $2 compte : fichiers de la séance dans ~/seance7 de ce compte
  ssh_l "$1" "$2" 'mkdir -p seance7 && chmod 700 seance7' 2> /dev/null \
    && (cd "$TRAVAIL" && scp -q "${SSH_OPTS[@]}" "${FICHIERS_NOEUD[@]}" "$2@$1:seance7/") 2> /dev/null
}
sur_noeud() {  # $1 nœud, $2 script du maître : exécuté sur le nœud par le compte qui entre (sans sudo)
  local l; l=$(compte_pour "$1") || return 255
  cat "$TRAVAIL/compte.conf" "$2" | ssh "${SSH_OPTS[@]}" -l "$l" "$1" 'bash -s' 2> /dev/null
}
recuperer() {  # $1 nœud : copie sur le maître les relevés de la séance écrits sur le nœud
  local l; l=$(compte_pour "$1") || return 1
  mkdir -p "$TRAVAIL/noeuds/$1"
  scp -q -r "${SSH_OPTS[@]}" "$l@$1:$R_NOEUD/." "$TRAVAIL/noeuds/$1/" 2> /dev/null
}

trouver() {  # $1 = nom de fichier ou de dossier : à côté du script, ou sur une clé branchée
  local c
  for c in "$KIT/$1" "$KIT/../$1" /media/"$(id -un)"/*/"$1"; do
    if [ -e "$c" ]; then (cd "$(dirname "$c")" && echo "$(pwd)/$(basename "$c")"); return 0; fi
  done
  return 1
}

# ---------------------------------------------------------------- fichiers préparés
ecrire_compte_conf() {  # numéros d'achour lus sur le maître ; comptes d'installation des nœuds
  local nom x u g gecos rep sh n
  IFS=: read -r nom x u g gecos rep sh < <(getent passwd "$EQUIPE")
  U0=$u; G0=$g
  {
    echo "# seance 7 - compte de l'equipe (lu sur le maitre) et comptes d'installation des noeuds"
    printf 'EQUIPE=%q\nU0=%q\nG0=%q\nGECOS_EQ=%q\nSHELL_EQ=%q\n' "$EQUIPE" "$u" "$g" "$gecos" "$sh"
    for n in $NOEUDS; do printf 'INST_%s=%q\n' "$n" "${INSTALL[$n]}"; done
  } | ecrire "$TRAVAIL/compte.conf"
  if [ -s "$HOME/.ssh/id_ed25519.pub" ]; then ecrire "$TRAVAIL/$EQUIPE.pub" < "$HOME/.ssh/id_ed25519.pub"; fi
  : "$nom $x $rep"
}

ecrire_fichiers() {
  ecrire_compte_conf

  # Exécuté par root (sudo) sur les nœuds.
  ecrire "$TRAVAIL/racine.sh" << 'EOF'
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
EOF

  # État de la vérification des fichiers, sans droits d'administration (une ligne).
  ecrire "$TRAVAIL/etat_verif.sh" << 'EOF'
#!/bin/bash
# seance 7 - etat de la verification des fichiers de ce poste, en une ligne
R=/var/tmp/seance7; E=$R/etat_verif.txt
if [ ! -s "$E" ]; then echo "pas_lancee"; exit 0; fi
p=$(awk -F= '$1 == "pid" { p = $2 } END { print p }' "$E")
vivant=0
if [ -n "$p" ] && [ -r "/proc/$p/cmdline" ] && tr '\0' ' ' < "/proc/$p/cmdline" | grep -q racine.sh; then vivant=1; fi
pc=$(awk -F: '$1 == "pmstatus" { p = $3 } END { printf "%d", p }' "$R/apt_statut.txt" 2> /dev/null)
awk -F= -v vivant="$vivant" -v pc="${pc:-0}" -v maintenant="$(date +%s)" '
  { k = $1; v[k] = substr($0, length(k) + 2) }
  END {
    if ("code" in v) printf "fini %s %s %s %s\n", v["code"], v["debut"], v["fin"], v["message"]
    else if (vivant) printf "en_cours %s %d %d\n", v["etape"], pc, maintenant - v["t0"]
    else printf "interrompue %s\n", v["etape"]
  }' "$E"
EOF

  # Comptes du poste, sans droits d'administration : une valeur par ligne (précédé de compte.conf).
  ecrire "$TRAVAIL/controle.sh" << 'EOF'
# seance 7 - comptes de ce poste, sans droits d'administration (une valeur par ligne)
v="INST_$(hostname)"; INST="${!v:-}"
l() { printf '%s=%s\n' "$1" "$2"; }
l hote "$(hostname)"
l moi "$(id -un)"
if id "$EQUIPE" > /dev/null 2>&1; then
  l eq_uid "$(id -u "$EQUIPE")"; l eq_gid "$(id -g "$EQUIPE")"; l eq_groupes " $(id -nG "$EQUIPE") "
else
  l eq_uid absent
fi
if [ "$(id -un)" = "$EQUIPE" ]; then
  l eq_mdp "$(passwd -S 2> /dev/null | awk '{ print $2 }')"
  l eq_cle "$(grep -c 'ssh-' ~/.ssh/authorized_keys 2> /dev/null)"
fi
if [ -n "$INST" ] && id "$INST" > /dev/null 2>&1; then
  l inst "$INST"; l inst_uid "$(id -u "$INST")"; l inst_gid "$(id -g "$INST")"; l inst_groupes " $(id -nG "$INST") "
fi
l uid_u0 "$(getent passwd | awk -F: -v u="$U0" '$3 == u { printf "%s%s", s, $1; s = " " }')"
l gid_g0 "$(getent group | awk -F: -v g="$G0" '$3 == g { printf "%s%s", s, $1; s = " " }')"
l sudo "$(getent group sudo | cut -d: -f4 | tr ',' ' ')"
l comptes "$(getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 { printf "%s%s(%s:%s)", s, $1, $3, $4; s = " " }')"
EOF

  # Carte du réseau du cluster : vitesse, duplex, compteurs d'erreurs (une ligne).
  ecrire "$TRAVAIL/compteurs.sh" << 'EOF'
# seance 7 - carte du reseau du cluster : vitesse, duplex et compteurs d'erreurs, en une ligne
i=$(ip -o -4 addr show 2> /dev/null | awk '$4 ~ /^172\.20\.0\./ { print $2; exit }')
s=/sys/class/net/$i
printf 'carte=%s vitesse=%s duplex=%s' "${i:-?}" "$(cat "$s/speed" 2> /dev/null || echo '?')" "$(cat "$s/duplex" 2> /dev/null || echo '?')"
for k in rx_errors rx_crc_errors rx_frame_errors rx_dropped rx_missed_errors tx_errors tx_dropped tx_carrier_errors collisions; do
  printf ' %s=%s' "$k" "$(cat "$s/statistics/$k" 2> /dev/null || echo 0)"
done
echo
EOF
}

# ---------------------------------------------------------------- étape 1
etat_verif() {  # $1 nœud : pas_lancee | en_cours ETAPE POURCENT SECONDES | fini CODE DEBUT FIN MESSAGE | interrompue | injoignable
  local r; r=$(sur_noeud "$1" "$TRAVAIL/etat_verif.sh")
  if [ -n "$r" ]; then echo "$r"; elif repond "$1"; then echo "pas_lancee"; else echo "injoignable"; fi
}
court_verif() {  # forme courte, pour le suivi
  local e=$1
  case "$e" in
    "fini 0"*) echo "fini" ;;  fini*) echo "ÉCHEC" ;;
    "en_cours reinstallation"*) echo "réinstallation $(echo "$e" | cut -d' ' -f3) %" ;;
    "en_cours controle_final"*) echo "contrôle final" ;;
    en_cours*) echo "contrôle $(duree_s "$(echo "$e" | cut -d' ' -f4)")" ;;
    pas_lancee*) echo "—" ;;  interrompue*) echo "arrêtée" ;;  *) echo "absent" ;;
  esac
}
verif_en_cours() { local n; for n in $COUPES; do case "$(etat_verif "$n")" in en_cours*) return 0 ;; esac; done; return 1; }

suivi_verif() {  # une ligne toutes les 20 s, jusqu'à la fin, ou Entrée
  local n e ligne encore
  while :; do
    ligne=""; encore=0
    for n in $COUPES; do
      e=$(etat_verif "$n"); ligne="$ligne  $n $(pad "$(court_verif "$e")" 20)"
      case "$e" in en_cours*) encore=1 ;; esac
    done
    printf '  %s%s\n' "$(date +%H:%M:%S)" "$ligne"; note "        suivi :$ligne"
    [ "$encore" = 0 ] && break
    read -r -t 20 _ && { info "Retour au menu : la vérification continue sur les nœuds."; break; }
  done
}

etat_root() { case "$1" in L) echo "root verrouillé" ;; P) echo "root a un mot de passe" ;; NP) echo "root SANS mot de passe" ;; *) echo "root : état inconnu" ;; esac; }
pl() { local n=${1:-0}; [[ "$n" =~ ^[0-9]+$ ]] || n=0; if [ "$n" -le 1 ]; then echo "$n $2"; else echo "$n $3"; fi; }
resume_verif() {  # $1 = etat_verif.txt d'un nœud
  local f=$1 a p d x t=""
  a=$(champ "$f" n_abimes); p=$(champ "$f" n_paquets); d=$(duree_s "$(champ "$f" duree_verification)")
  if [ "${a:-0}" = 0 ]; then echo "dpkg --verify en $d : aucun fichier abîmé"; return; fi
  x=$(champ "$f" n_vides);      [ "${x:-0}" -gt 0 ] && t="$t${t:+, }$(pl "$x" vide vides)"
  x=$(champ "$f" n_absents);    [ "${x:-0}" -gt 0 ] && t="$t${t:+, }$(pl "$x" absent absents)"
  x=$(champ "$f" n_tronques);   [ "${x:-0}" -gt 0 ] && t="$t${t:+, }$(pl "$x" coupé coupés)"
  x=$(champ "$f" n_differents); [ "${x:-0}" -gt 0 ] && t="$t${t:+, }$(pl "$x" modifié modifiés)"
  printf 'dpkg --verify en %s : %s%s' "$d" "$(pl "$a" "fichier abîmé" "fichiers abîmés")" "${t:+ ($t)}"
  if [ "${p:-0}" -gt 0 ]; then
    printf ' ; %s depuis /srv/depot' "$(pl "$p" "paquet réinstallé" "paquets réinstallés")"
    if [ -n "$(champ "$f" n_repares)" ]; then
      printf ' ; contrôle final : %s' "$(pl "$(champ "$f" n_repares)" "fichier réparé" "fichiers réparés")"
      x=$(champ "$f" n_restants); [ "${x:-0}" -gt 0 ] && printf ', %s' "$(pl "$x" "encore abîmé" "encore abîmés")"
    fi
  fi
  echo
}

resultat_verif() {  # $1 nœud : affiche le résultat ; 0 si le nœud est vérifié et réparé
  local n=$1 e f g x m
  e=$(etat_verif "$n")
  case "$e" in
    injoignable) echec "$n : pas de réponse"; conseil "allumé ? câble branché au switch ? puis relancer l'étape 1"; return 1 ;;
    pas_lancee*) return 1 ;;   # déjà signalé au lancement
    en_cours*) info "$n : vérification en cours ($(court_verif "$e")) : relancer l'étape 1 pour la suivre"; return 1 ;;
    interrompue*) echec "$n : vérification arrêtée avant la fin (coupure ?)"; conseil "relancer l'étape 1 : tout est refait, sans risque"; return 1 ;;
  esac
  recuperer "$n"
  f="$TRAVAIL/noeuds/$n/etat_verif.txt"
  g=$(awk -F'\t' '$5 == "garder" { printf "%s%s", s, $1; s = ", " }' "$TRAVAIL/noeuds/$n/signales.tsv" 2> /dev/null)
  x=$(awk -F'\t' '$5 == "hors_depot" || $5 == "inconnu" { printf "%s%s (%s)", s, $1, $2; s = ", " }' "$TRAVAIL/noeuds/$n/signales.tsv" 2> /dev/null)
  m=$(awk -F'\t' '$2 == "modifie_par_le_paquet" { printf "%s%s", s, $1; s = ", " }' "$TRAVAIL/noeuds/$n/resultat.tsv" 2> /dev/null)
  if [ "$(champ "$f" unsafe_io)" != 0 ] && [ -n "$(champ "$f" unsafe_io)" ]; then
    attention "$n : une option unsafe-io est réglée dans la configuration de dpkg ou d'apt (voir seance7/noeuds/$n/unsafe_io.txt)"
  fi
  case "$e" in
    "fini 0"*)
      ok "$n : $(resume_verif "$f")"
      [ -n "$g" ] && info "         fichiers de configuration modifiés exprès, gardés : $g"
      [ -n "$m" ] && info "         modifiés par leur paquet à la réinstallation (normal) : $m"
      return 0 ;;
    "fini 2"*) echec "$n : dépôt /srv/depot abîmé (liste : seance7/noeuds/$n/verif_depot.txt)"; conseil "photo de l'écran ; m'envoyer la liste" ;;
    "fini 4"*) echec "$n : réinstallation refusée : apt voulait aussi changer d'autres paquets"; conseil "rien n'a été changé ; photo de l'écran, m'envoyer seance7/noeuds/$n/plan.txt" ;;
    "fini 5"*) echec "$n : réinstallation en échec"; conseil "relancer l'étape 1 ; si l'échec revient : photo, et seance7/noeuds/$n/reinstallation.log" ;;
    "fini 6"*) echec "$n : $(resume_verif "$f")"; conseil "relancer l'étape 1 ; si l'échec revient : m'envoyer seance7/noeuds/$n/resultat.tsv" ;;
    "fini 7"*) echec "$n : fichiers abîmés dans des paquets absents du dépôt local : $x"
               conseil "noter la liste ; ces paquets viennent de l'image DVD : à réinstaller plus tard" ;;
    *) echec "$n : $(echo "$e" | cut -d' ' -f5-)"; conseil "relancer l'étape 1" ;;
  esac
  return 1
}

etape1() {
  titre "Étape 1 — noeud02 et noeud03 : fichiers vérifiés (dpkg --verify)"
  local n e l bons=0
  for n in $COUPES; do
    e=$(etat_verif "$n")
    case "$e" in
      injoignable) continue ;;
      en_cours*) info "$n : vérification déjà en cours ($(court_verif "$e"))"; continue ;;
      "fini 0"*|"fini 7"*) continue ;;   # fait ; ou abîmés hors du dépôt : relancer ne changerait rien
    esac
    if ! l=$(admin_pour "$n"); then
      echec "$n : aucun compte administrateur n'entre par clé"; conseil "photo de l'écran"; continue
    fi
    if ! envoyer "$n" "$l"; then echec "$n : copie des fichiers de la séance impossible"; conseil "relancer l'étape 1"; continue; fi
    sudo_noeud "$n" "$l" "bash seance7/racine.sh verif-lancer"
    case "$(etat_verif "$n")" in
      en_cours*|fini*) ok "$n : vérification lancée" ;;
      *) echec "$n : vérification non lancée"
         conseil "mot de passe refusé ? relancer l'étape 1 ; s'il marche sur $n lui-même : choix 9, puis étape 1" ;;
    esac
  done
  if verif_en_cours; then
    info "dpkg --verify relit tous les fichiers installés (2 à 6 minutes sur ces disques), puis réinstalle ce qui est abîmé."
    info "Une ligne toutes les 20 s (Entrée : retour au menu ; la vérification continue) :"
    suivi_verif
  fi
  local revoir=""
  for n in $COUPES; do
    if resultat_verif "$n"; then bons=$((bons + 1)); else case "$(etat_verif "$n")" in "fini 7"*) revoir="$revoir $n" ;; esac; fi
  done
  if [ "$bons" = 2 ]; then etat 1 "fait"
  elif [ -n "$revoir" ] && [ $(( bons + $(echo $revoir | wc -w) )) = 2 ]; then etat 1 "fait, à revoir :$revoir"
  elif verif_en_cours; then etat 1 "en cours"
  else etat 1 "$bons nœuds sur 2"; fi
}

# ---------------------------------------------------------------- étape 2
controle_noeud() {  # $1 nœud, $2 compte imposé (facultatif) : valeurs du script controle.sh
  if [ -n "${2:-}" ]; then
    cat "$TRAVAIL/compte.conf" "$TRAVAIL/controle.sh" | ssh "${SSH_OPTS[@]}" -l "$2" "$1" 'bash -s' 2> /dev/null
  else
    sur_noeud "$1" "$TRAVAIL/controle.sh"
  fi
}
compte_complet() {  # $1 nœud : achour au numéro du maître, seul à ce numéro, sudo, mot de passe, entrée par clé
  local f="$TRAVAIL/comptes/controle_$1.txt"
  controle_noeud "$1" "$EQUIPE" > "$f" || return 1
  [ "$(champ "$f" eq_uid)" = "$U0" ] && [ "$(champ "$f" eq_gid)" = "$G0" ] && [ "$(champ "$f" uid_u0)" = "$EQUIPE" ] \
    && [[ "$(champ "$f" eq_groupes)" == *" sudo "* ]] && [ "$(champ "$f" eq_mdp)" = P ]
}

ecrire_mot_de_passe() {  # empreinte du mot de passe d'achour sur le maître (jamais le mot de passe lui-même)
  local h
  h=$(sudo getent shadow "$EQUIPE" | cut -d: -f2)
  case "$h" in ""|'!'*|'*'*) return 1 ;; esac
  ( umask 077; printf '%s:%s\n' "$EQUIPE" "$h" > "$TRAVAIL/prive/$EQUIPE.hash" )
}

maj_config_ssh() {  # ~/.ssh/config : nœuds où achour entre par clé ($@) sans « User », les autres gardent leur compte
  local f="$HOME/.ssh/config" t n
  [ -e "$f.avant-seance7" ] || cp -p "$f" "$f.avant-seance7" 2> /dev/null
  t=$(mktemp)
  awk '/^# >>> cluster ESSAI/ { saute = 1 } !saute { print } /^# <<< cluster ESSAI/ { saute = 0 }' "$f" 2> /dev/null > "$t"
  {
    echo "# >>> cluster ESSAI (seance 7)"
    for n in $NOEUDS; do [[ " $* " == *" $n "* ]] || printf 'Host %s\n    User %s\n' "$n" "${INSTALL[$n]}"; done
    echo "Host maitre $NOEUDS"
    echo "    StrictHostKeyChecking accept-new"
    echo "    ConnectTimeout 5"
    echo "# <<< cluster ESSAI (seance 7)"
  } >> "$t"
  install -m 600 "$t" "$f"; rm -f "$t"
}

afficher_achour() {  # $1 nœud : résultat du changement de compte ; 0 si réussi
  local n=$1 f="$TRAVAIL/comptes/etat_achour_$1.txt" code
  code=$(champ "$f" code)
  case "$code" in
    0) if [ "$(champ "$f" mdp)" = copie ]; then
         ok "$n : $EQUIPE ${U0}:${G0}, sudo, entre par clé ; ${INSTALL[$n]} passe au numéro $(champ "$f" n), garde sa clé"
       else
         ok "$n : $EQUIPE ${U0}:${G0}, sudo, entre par clé ; ${INSTALL[$n]} passe au numéro $(champ "$f" n)"
         attention "$n : mot de passe d'achour pas copié ($(champ "$f" mdp)) : relancer l'étape 2"
       fi
       return 0 ;;
    3) echec "$n : rien n'a changé : une session reste ouverte avec ${INSTALL[$n]} ($(champ "$f" message | sed 's/.*: //'))"
       conseil "sur l'écran de $n, fermer la session de ${INSTALL[$n]} (exit), puis relancer l'étape 2" ;;
    "") echec "$n : le changement n'a pas répondu à temps"; conseil "attendre une minute, puis relancer l'étape 2" ;;
    *) echec "$n : $(champ "$f" message)"; conseil "photo de l'écran ; relancer l'étape 2" ;;
  esac
  return 1
}

etape2() {
  titre "Étape 2 — Compte achour sur les quatre nœuds"
  if [ ! -s "$TRAVAIL/$EQUIPE.pub" ]; then
    echec "clé SSH du maître absente (~/.ssh/id_ed25519.pub)"; conseil "photo de l'écran"; etat 2 "échec"; return
  fi
  info "Sur le maître : $EQUIPE porte le numéro $U0 (groupe $G0). Il aura le même numéro sur chaque nœud."
  if ! sudo_maitre; then
    echec "mot de passe refusé"; conseil "relancer l'étape 2 ; si le mot de passe est sûr : choix 9 (autre clavier), puis étape 2"
    etat 2 "échec"; return
  fi
  if ! ecrire_mot_de_passe; then
    echec "mot de passe de $EQUIPE illisible sur le maître"; conseil "photo de l'écran"; etat 2 "échec"; return
  fi
  local n l rc lances="" reste r2 t0 bons=0 entrent=""
  for n in $NOEUDS; do
    if ! repond "$n"; then echec "$n ne répond pas"; conseil "allumé ? câble branché au switch ? puis relancer l'étape 2"; continue; fi
    if compte_complet "$n"; then ok "$n : déjà fait ($EQUIPE ${U0}:${G0}, sudo, entre par clé)"; bons=$((bons + 1)); continue; fi
    if ! l=$(admin_pour "$n"); then echec "$n : aucun compte administrateur n'entre par clé"; conseil "photo de l'écran"; continue; fi
    if ! envoyer "$n" "$l" || ! ssh_l "$n" "$l" 'mkdir -p seance7/prive && chmod 700 seance7/prive' \
       || ! scp -q -p "${SSH_OPTS[@]}" "$TRAVAIL/prive/$EQUIPE.hash" "$l@$n:seance7/prive/"; then
      echec "$n : copie des fichiers de la séance impossible"; conseil "relancer l'étape 2"; continue
    fi
    sudo_noeud "$n" "$l" "bash seance7/racine.sh achour-lancer"; rc=$?
    if [ "$rc" = 0 ]; then
      lances="$lances $n"; rm -f "$TRAVAIL/comptes/etat_achour_$n.txt"
    else
      ssh_l "$n" "$l" "rm -f seance7/prive/$EQUIPE.hash" 2> /dev/null
      case "$rc" in
        1) echec "$n : changement non lancé (mot de passe refusé ?)"
           conseil "relancer l'étape 2 ; s'il marche sur $n lui-même : choix 9, puis étape 2" ;;
        2|3) echec "$n : changement refusé par les contrôles (message ci-dessus)"; conseil "photo de l'écran ; rien n'a été changé" ;;
        *) echec "$n : connexion coupée ($rc)"; conseil "relancer l'étape 2" ;;
      esac
    fi
  done
  rm -f "$TRAVAIL/prive/$EQUIPE.hash"
  if [ -n "$lances" ]; then
    info "Le changement se fait sur chaque nœud dès que plus personne n'y est connecté (moins d'une minute)..."
    reste=$lances; t0=$(date +%s)
    while [ -n "$reste" ] && [ $(( $(date +%s) - t0 )) -lt 130 ]; do
      sleep 10; r2=""
      for n in $reste; do
        if ssh_l "$n" "$EQUIPE" "cat $R_NOEUD/etat_achour.txt" > "$TRAVAIL/comptes/etat_achour_$n.txt" 2> /dev/null \
           && grep -q '^code=' "$TRAVAIL/comptes/etat_achour_$n.txt"; then
          :
        elif [ $(( $(date +%s) - t0 )) -ge 110 ] && ssh_l "$n" "${INSTALL[$n]}" "cat $R_NOEUD/etat_achour.txt" \
               > "$TRAVAIL/comptes/etat_achour_$n.txt" 2> /dev/null && grep -q '^code=' "$TRAVAIL/comptes/etat_achour_$n.txt"; then
          :   # la tâche a abandonné (sessions ouvertes) : rien n'a changé, le compte d'installation entre toujours
        else
          r2="$r2 $n"
        fi
      done
      reste=$r2
    done
    for n in $reste; do  # pas de réponse d'achour : lire l'état avec le compte d'installation
      ssh_l "$n" "${INSTALL[$n]}" "cat $R_NOEUD/etat_achour.txt" > "$TRAVAIL/comptes/etat_achour_$n.txt" 2> /dev/null
    done
    for n in $lances; do
      if afficher_achour "$n" && compte_complet "$n"; then bons=$((bons + 1))
      elif [ "$(champ "$TRAVAIL/comptes/etat_achour_$n.txt" code)" = 0 ]; then
        echec "$n : contrôle d'achour en échec (voir seance7/comptes/controle_$n.txt)"; conseil "relancer l'étape 2"
      fi
    done
  fi
  rm -f "$TRAVAIL"/etat/sans_achour_*
  for n in $NOEUDS; do eq_entre "$n" && entrent="$entrent $n"; done
  # shellcheck disable=SC2086
  maj_config_ssh $entrent
  # shellcheck disable=SC2088  # texte affiché, pas un chemin
  info "~/.ssh/config du maître : « ssh noeudXX » entre avec achour là où il existe (ancien fichier : ~/.ssh/config.avant-seance7)."
  if [ "$bons" = 4 ]; then etat 2 "fait"; else etat 2 "$bons nœuds sur 4"; fi
}

# ---------------------------------------------------------------- étape 3
etape3() {
  titre "Étape 3 — Contrôle des comptes sur les cinq postes"
  local n f cle bons=0 ligne eq inst s=""
  bash -c "$(cat "$TRAVAIL/compte.conf" "$TRAVAIL/controle.sh")" > "$TRAVAIL/comptes/controle_maitre.txt" 2> /dev/null
  printf '          %-9s %-46s %s\n' "Poste" "achour (numéro:groupe)" "compte d'installation" | tee -a "$JOURNAL"
  for n in maitre $NOEUDS; do
    f="$TRAVAIL/comptes/controle_$n.txt"; cle=""
    if [ "$n" != maitre ]; then
      if controle_noeud "$n" "$EQUIPE" > "$f"; then cle="entre par clé"
      elif controle_noeud "$n" "${INSTALL[$n]}" > "$f"; then cle="N'ENTRE PAS par clé"
      else echec "$n : pas de réponse par SSH"; conseil "allumé ? câble branché au switch ?"; continue; fi
    fi
    eq="$(champ "$f" eq_uid):$(champ "$f" eq_gid)"
    [[ "$(champ "$f" eq_groupes)" == *" sudo "* ]] && eq="$eq, sudo"
    [ -n "$cle" ] && eq="$eq, $cle"
    [ "$(champ "$f" eq_mdp)" = P ] && eq="$eq, mot de passe"
    inst="—"
    if [ -n "$(champ "$f" inst)" ]; then
      inst="$(champ "$f" inst) $(champ "$f" inst_uid):$(champ "$f" inst_gid)"
      if [[ "$(champ "$f" inst_groupes)" == *" sudo "* ]]; then inst="$inst, sudo"; else inst="$inst, sans sudo"; fi
    fi
    ligne=$(printf '%-9s %-46s %s' "$n" "$eq" "$inst")
    if [ "$(champ "$f" eq_uid)" = "$U0" ] && [ "$(champ "$f" eq_gid)" = "$G0" ] && [ "$(champ "$f" uid_u0)" = "$EQUIPE" ] \
       && [[ "$eq" == *"sudo"* ]] && [[ "$eq" == *"mot de passe"* ]] && { [ "$n" = maitre ] || [ "$cle" = "entre par clé" ]; }; then
      ok "$ligne"; bons=$((bons + 1))
    else
      echec "$ligne"
      if [ "$(champ "$f" eq_uid)" = absent ]; then conseil "achour absent de $n : étape 2"
      elif [ "$(champ "$f" uid_u0)" != "$EQUIPE" ]; then conseil "numéro $U0 encore partagé ($(champ "$f" uid_u0)) : relancer l'étape 2"
      else conseil "relancer l'étape 2 pour $n"; fi
    fi
  done
  info "Administrateurs (groupe sudo) : $(for n in maitre $NOEUDS; do printf '%s%s %s' "${s:-}" "$n" "$(champ "$TRAVAIL/comptes/controle_$n.txt" sudo | sed 's/ /, /g')"; s=" ; "; done)"
  if [ "$bons" = 5 ]; then
    etat 3 "fait"; info "Le compte achour est le même sur les cinq postes : même numéro, même mot de passe, même clé."
  else
    etat 3 "$bons postes sur 5"
  fi
}

# ---------------------------------------------------------------- étape 4
copier_resultats() {  # $1 dossier source, $2 dossier du dépôt
  mkdir -p "$2"
  if command -v rsync > /dev/null; then
    rsync -rt --exclude='._*' --exclude='.DS_Store' --exclude='prive/' "$1/" "$2/"
  else
    cp -r "$1/." "$2/"; find "$2" \( -name '._*' -o -name .DS_Store \) -delete
  fi
}
memes_fichiers() {  # $1 source, $2 copie : chaque fichier de la source est dans la copie, identique
  diff -rq --exclude='._*' --exclude=.DS_Store --exclude=prive "$1" "$2" 2> /dev/null | grep -v "^Only in $2" | grep -q . && return 1
  return 0
}

etape4() {
  titre "Étape 4 — Dépôt Git du projet sur le maître ($DEPOT_GIT)"
  if ! command -v git > /dev/null; then echec "Git absent du maître"; conseil "photo de l'écran"; etat 4 "échec"; return; fi
  local b j r5 r6 tmp w n_avant n_apres h dossier src manque=0 n chemins
  if [ ! -d "$DEPOT_GIT" ]; then
    if ! b=$(trouver "$BUNDLE"); then
      echec "fichier $BUNDLE absent de la clé"
      conseil "sur le Mac : git bundle create (voir la fiche), copier le fichier à la racine de la clé, puis relancer l'étape 4"
      etat 4 "échec"; return
    fi
    if ! git ls-remote "$b" > "$TRAVAIL/git/refs_bundle.txt" 2>&1 || ! grep -q 'refs/heads/' "$TRAVAIL/git/refs_bundle.txt"; then
      echec "$BUNDLE illisible (copie incomplète ?)"; conseil "le refaire sur le Mac, puis relancer l'étape 4"; etat 4 "échec"; return
    fi
    if ! sudo_maitre; then echec "mot de passe refusé"; conseil "relancer l'étape 4"; etat 4 "échec"; return; fi
    if ! sudo install -d -o "$(id -un)" -g "$(id -gn)" -m 755 /srv/git; then
      echec "dossier /srv/git impossible à créer"; conseil "photo de l'écran"; etat 4 "échec"; return
    fi
    if ! git -c init.defaultBranch=main clone -q --bare "$b" "$DEPOT_GIT" >> "$JOURNAL" 2>&1; then
      rm -rf "$DEPOT_GIT"; echec "copie du dépôt GitHub impossible"; conseil "photo de l'écran"; etat 4 "échec"; return
    fi
    info "Dépôt créé à partir de $BUNDLE : $(git -C "$DEPOT_GIT" rev-list --count HEAD) commits de GitHub."
  else
    info "Dépôt déjà présent : $(git -C "$DEPOT_GIT" rev-list --count HEAD 2> /dev/null) commits."
  fi
  j=$(trouver journal_de_bord.md) || j=""
  r5=$(trouver resultats_seance5) || r5="$HOME/seance5"
  r6=$(trouver resultats_seance6) || r6="$HOME/seance6"
  tmp=$(mktemp -d); w="$tmp/travail"
  if ! git clone -q "$DEPOT_GIT" "$w" 2>> "$JOURNAL"; then
    rm -rf "$tmp"; echec "dépôt $DEPOT_GIT illisible"; conseil "photo de l'écran"; etat 4 "échec"; return
  fi
  n_avant=$(git -C "$w" rev-list --count HEAD)
  if [ -n "$j" ]; then
    mkdir -p "$w/documents"; cp "$j" "$w/documents/journal_de_bord.md"; info "Journal : $j"
  else
    attention "journal_de_bord.md absent de la clé : le journal du dépôt reste celui de GitHub"
  fi
  for n in 5 6; do
    if [ "$n" = 5 ]; then src=$r5; else src=$r6; fi
    if [ -d "$src" ] && [ -n "$(ls -A "$src" 2> /dev/null)" ]; then
      copier_resultats "$src" "$w/resultats/seance$n"; info "Résultats de la séance $n : $src ($(find "$src" -type f ! -name '._*' ! -name .DS_Store | wc -l) fichiers)"
    elif [ -d "$w/resultats/seance$n" ]; then
      info "Résultats de la séance $n : pas sur la clé, mais déjà dans le dépôt (resultats/seance$n, venu de GitHub)."
      if [ "$n" = 5 ]; then r5=""; else r6=""; fi
    else
      echec "résultats de la séance $n introuvables (resultats_seance$n sur la clé, ou ~/seance$n)"; manque=1
    fi
  done
  chemins=()
  [ -e "$w/documents/journal_de_bord.md" ] && chemins+=(documents/journal_de_bord.md)
  for n in 5 6; do [ -d "$w/resultats/seance$n" ] && chemins+=("resultats/seance$n"); done
  [ ${#chemins[@]} -gt 0 ] && git -C "$w" add -A -- "${chemins[@]}" 2>> "$JOURNAL"
  if git -C "$w" diff --cached --quiet; then
    info "Rien de nouveau : le dépôt contient déjà ces fichiers."
  elif ! git -C "$w" -c user.name="$GIT_NOM" -c user.email="$GIT_COURRIEL" commit -q \
         -m "Séance 7 : journal de bord et résultats des séances 5 et 6" \
         -m "Versés sur le maître le $(date '+%d/%m/%Y à %H:%M') par seance7.sh, depuis la clé USB « sarra »." 2>> "$JOURNAL" \
       || ! git -C "$w" push -q origin HEAD 2>> "$JOURNAL"; then
    rm -rf "$tmp"; echec "commit ou envoi vers $DEPOT_GIT impossible"; conseil "photo de l'écran"; etat 4 "échec"; return
  fi
  # Contrôles : ce qui est dans le dépôt est identique aux fichiers de la clé
  rm -rf "$w"; git clone -q "$DEPOT_GIT" "$w" 2>> "$JOURNAL"
  n_apres=$(git -C "$w" rev-list --count HEAD 2> /dev/null)
  h=$(git -C "$DEPOT_GIT" log -1 --format='%h du %ad : %s' --date=format:'%d/%m/%Y %H:%M' 2> /dev/null)
  if [ -n "$j" ] && ! cmp -s "$j" "$w/documents/journal_de_bord.md"; then manque=1; echec "journal différent dans le dépôt"; fi
  for n in 5 6; do
    if [ "$n" = 5 ]; then src=$r5; else src=$r6; fi
    dossier="$w/resultats/seance$n"
    if [ -n "$src" ] && [ -d "$src" ] && ! memes_fichiers "$src" "$dossier"; then manque=1; echec "resultats/seance$n différent de $src"; fi
  done
  if ! git -C "$DEPOT_GIT" fsck --no-progress > "$TRAVAIL/git/fsck.txt" 2>&1; then manque=1; echec "git fsck signale un problème (seance7/git/fsck.txt)"; fi
  git -C "$DEPOT_GIT" bundle create "$TRAVAIL/git/cluster-calcul-essai_maitre.bundle" --all > /dev/null 2>> "$JOURNAL"
  git -C "$w" ls-files | awk -F/ '{ print $1 "/" $2 }' | sort | uniq -c | sort -rn | head -20 > "$TRAVAIL/git/contenu.txt"
  rm -rf "$tmp"
  if [ "$manque" = 0 ]; then
    ok "dépôt $DEPOT_GIT : $n_apres commits, dont $(pl $(( n_apres - n_avant )) nouveau nouveaux) ; dernier : $h"
    info "Fichier pour GitHub : seance7/git/cluster-calcul-essai_maitre.bundle (copié sur la clé à l'étape 7)."
    etat 4 "fait"
  else
    conseil "relancer l'étape 4 ; si l'échec revient : photo de l'écran"
    etat 4 "échec"
  fi
}

# ---------------------------------------------------------------- étape 5
SERVEURS=""
serveur_iperf() {  # $1 = port : un serveur iperf3 pour une seule mesure
  iperf3 -s -1 -p "$1" > "$TRAVAIL/reseau/serveur_$1.txt" 2>&1 &
  SERVEURS="$SERVEURS $!"
  local i; for i in $(seq 15); do ss -ltnH "sport = :$1" 2> /dev/null | grep -q . && return 0; sleep 0.2; done
  return 1
}
arreter_serveurs() { local p; for p in $SERVEURS; do kill "$p" 2> /dev/null; done; wait 2> /dev/null; SERVEURS=""; }
debit() {  # fichier JSON du client -> « Mbit/s reçus  retransmissions »
  python3 -I - "$1" 2> /dev/null << 'EOF' || echo "? ?"
import json, sys
e = json.load(open(sys.argv[1]))["end"]
print("%.1f %d" % (e["sum_received"]["bits_per_second"] / 1e6, e["sum_sent"].get("retransmits", 0)))
EOF
}
mesure() {  # $1 nœud, $2 fichier JSON : 10 s du nœud vers le maître ; affiche « Mbit/s retransmissions »
  local l; l=$(compte_pour "$1") || { echo "? ?"; return; }
  serveur_iperf 5201
  ssh_l "$1" "$l" "iperf3 -c ${IP[maitre]} -p 5201 -t 10 -J" > "$2" 2> "$2.err"
  arreter_serveurs
  debit "$2"
}
compteurs() {  # $1 = maitre ou nœud
  if [ "$1" = maitre ]; then bash "$TRAVAIL/compteurs.sh"; else sur_noeud "$1" "$TRAVAIL/compteurs.sh"; fi
}
ecart() {  # $1 ligne avant, $2 ligne après, $3 compteur : différence
  awk -v a="$1" -v b="$2" -v k="$3" 'BEGIN { n = split(a, x, " "); for (i = 1; i <= n; i++) { split(x[i], y, "="); va[y[1]] = y[2] }
    n = split(b, x, " "); for (i = 1; i <= n; i++) { split(x[i], y, "="); vb[y[1]] = y[2] }
    print vb[k] - va[k] }'
}
valeur() { echo "$1" | tr ' ' '\n' | awk -F= -v k="$2" '$1 == k { print $2 }'; }

etape5() {
  titre "Étape 5 — Débit de noeud04 vers le maître (iperf3)"
  if ! command -v iperf3 > /dev/null; then echec "iperf3 absent du maître"; conseil "photo de l'écran"; etat 5 "échec"; return; fi
  local n l note r i m_av m_ap c_av c_ap R="$TRAVAIL/reseau" h retr=0 sous=0 res=""
  for n in $TEMOIN $CIBLE; do
    if ! l=$(compte_pour "$n") || ! ssh_l "$n" "$l" 'command -v iperf3' > /dev/null 2>&1; then
      echec "$n : pas de réponse par SSH, ou iperf3 absent"; conseil "allumé ? câble branché au switch ? puis relancer l'étape 5"
      etat 5 "échec"; return
    fi
  done
  echo
  read -r -p "  Changement fait sur $CIBLE (câble, port du switch) ? Un mot pour le journal, ou Entrée si rien : " note || note=""
  note=${note:-aucun}
  h=$(date +%H%M%S)
  info "Changement noté : $note. Mesures de 10 s : $TEMOIN (témoin), puis 3 fois $CIBLE, vers le maître (environ 1 minute)..."
  m_av=$(compteurs maitre); c_av=$(compteurs "$CIBLE")
  r=$(mesure "$TEMOIN" "$R/iperf_${h}_$TEMOIN.json")
  echo "$(date +%T) $h $TEMOIN 1 $r $note" >> "$R/mesures.txt"
  info "$TEMOIN -> maître (témoin) : $(virgule "${r%% *}") Mbit/s, $(pl "${r##* }" retransmission retransmissions)"
  for i in 1 2 3; do
    r=$(mesure "$CIBLE" "$R/iperf_${h}_${CIBLE}_$i.json")
    echo "$(date +%T) $h $CIBLE $i $r $note" >> "$R/mesures.txt"
    info "$CIBLE -> maître, mesure $i : $(virgule "${r%% *}") Mbit/s, $(pl "${r##* }" retransmission retransmissions)"
    res="$res${res:+ ; }$(virgule "${r%% *}") Mbit/s, ${r##* } retr."
    case "${r##* }" in ''|*[!0-9]*) ;; *) retr=$((retr + ${r##* })) ;; esac
    awk -v d="${r%% *}" 'BEGIN { exit !(d == "?" || d + 0 < 90) }' && sous=$((sous + 1))
  done
  m_ap=$(compteurs maitre); c_ap=$(compteurs "$CIBLE")
  { echo "$h avant maitre $m_av"; echo "$h apres maitre $m_ap"; echo "$h avant $CIBLE $c_av"; echo "$h apres $CIBLE $c_ap"; } >> "$R/compteurs.txt"
  info "Cartes réseau : maître $(valeur "$m_ap" carte) $(valeur "$m_ap" vitesse) Mbit/s $(valeur "$m_ap" duplex) ; $CIBLE $(valeur "$c_ap" carte) $(valeur "$c_ap" vitesse) Mbit/s $(valeur "$c_ap" duplex)"
  info "Erreurs pendant les mesures : maître, en réception $(ecart "$m_av" "$m_ap" rx_errors) (dont CRC $(ecart "$m_av" "$m_ap" rx_crc_errors)), perdus $(ecart "$m_av" "$m_ap" rx_dropped) ; $CIBLE, en envoi $(ecart "$c_av" "$c_ap" tx_errors), collisions $(ecart "$c_av" "$c_ap" collisions)"
  echo "$h $note : $res" >> "$R/resume_noeud04.txt"
  if [ "$sous" = 0 ]; then ok "$CIBLE -> maître : 3 mesures sur 3 à 90 Mbit/s ou plus (FC1)"
  else echec "$CIBLE -> maître : $sous mesure(s) sous 90 Mbit/s"; fi
  if [ "$retr" = 0 ]; then
    ok "aucune retransmission de $CIBLE vers le maître (745 le 23 novembre)"
    if [ "$sous" = 0 ]; then etat 5 "fait"; else etat 5 "sous 90 Mbit/s"; fi
  else
    attention "$(pl "$retr" retransmission retransmissions) en 3 mesures (745 en une mesure le 23 novembre)"
    conseil "changer le câble de $CIBLE, ou son port du switch, puis relancer l'étape 5 (le changement est noté)"
    etat 5 "$retr retransmissions"
  fi
  if [ "$(valeur "$c_ap" duplex)" = half ] || [ "$(valeur "$m_ap" duplex)" = half ]; then
    attention "une carte est en half-duplex : cause classique de retransmissions ; câble ou port à changer"
  fi
}

# ---------------------------------------------------------------- étape 6
etape6() {
  titre "Étape 6 — Administration réservée au compte achour"
  local r n f bons=0 m root jeton
  info "Sur chaque nœud : achour utilise sudo avec son mot de passe ; s'il y arrive, le compte d'installation perd sudo."
  info "Les comptes d'installation gardent leur clé et leur mot de passe, sans droits d'administration."
  read -r -p "  Retirer sudo à amara, touati, maalla et bhouri, nœud par nœud ? (o/n) " r || return
  if [ "$r" != o ] && [ "$r" != O ]; then info "Rien n'a été changé."; return; fi
  if sudo_maitre; then
    m=$(getent group sudo | cut -d: -f4); root=$(sudo passwd -S root 2> /dev/null | awk '{ print $2 }')
    echo "maitre sudo=$m root=$root" > "$TRAVAIL/comptes/administration_maitre.txt"
    if [ "$m" = "$EQUIPE" ]; then ok "maître : administrateurs : $m ; $(etat_root "$root")"; bons=$((bons + 1))
    else echec "maître : administrateurs : $m"; conseil "photo de l'écran"; fi
    [ "$root" != L ] && conseil "maître : $(etat_root "$root") : à décider ensemble (sudo passwd -l root le verrouille)"
  else
    echec "maître : mot de passe refusé"; conseil "relancer l'étape 6"
  fi
  for n in $NOEUDS; do
    f="$TRAVAIL/comptes/administration_$n.txt"
    if ! cle_ok "$n" "$EQUIPE"; then echec "$n : achour n'entre pas par clé : ${INSTALL[$n]} garde sudo"; conseil "étape 2 pour $n"; continue; fi
    if ! envoyer "$n" "$EQUIPE"; then echec "$n : copie des fichiers impossible"; conseil "relancer l'étape 6"; continue; fi
    jeton="$(date +%s)$RANDOM"
    sudo_noeud "$n" "$EQUIPE" "bash seance7/racine.sh restreindre $jeton"
    ssh_l "$n" "$EQUIPE" "cat $R_NOEUD/restreindre.txt" > "$f" 2> /dev/null
    if [ "$(champ "$f" jeton)" = "$jeton" ] && [ "$(champ "$f" code)" = 0 ] && [ "$(champ "$f" par)" = "$EQUIPE" ]; then
      ok "$n : sudo d'achour vérifié ; administrateurs : $(champ "$f" sudo_apres) (avant : $(champ "$f" sudo_avant)) ; $(etat_root "$(champ "$f" root)")"
      [ "$(champ "$f" root)" != L ] && conseil "$n : $(etat_root "$(champ "$f" root)") : à décider ensemble (sudo passwd -l root le verrouille)"
      [ -n "$(champ "$f" sudoers_d | tr -d ' ')" ] && attention "$n : règles sudo en plus dans /etc/sudoers.d : $(champ "$f" sudoers_d)"
      bons=$((bons + 1))
    else
      echec "$n : ${INSTALL[$n]} garde sudo (mot de passe d'achour refusé, ou contrôle en échec)"
      [ "$(champ "$f" jeton)" = "$jeton" ] && [ -n "$(champ "$f" message)" ] && info "         $(champ "$f" message)"
      conseil "relancer l'étape 6 ; s'il marche sur $n lui-même : choix 9, puis étape 6"
    fi
  done
  if [ "$bons" = 5 ]; then etat 6 "fait"; info "Pour la suite : seul achour administre, avec le même mot de passe sur les cinq postes."
  else etat 6 "$bons postes sur 5"; fi
}

# ---------------------------------------------------------------- étape 7
bilan() {
  local i p f c=""
  echo "BILAN - séance 7 du cluster - $(date '+%d/%m/%Y %H:%M')"
  for i in 1 2 3 4 5 6; do printf '  %s  %s %s\n' "$i" "$(pad "${NOMS[$i]}" 38)" "$(lire_etat "$i")"; done
  echo
  echo "Fichiers de noeud02 et noeud03 (dpkg --verify) :"
  for p in $COUPES; do
    f="$TRAVAIL/noeuds/$p/etat_verif.txt"
    case "$(champ "$f" code)" in
      0) printf '  %-8s %s\n' "$p" "$(resume_verif "$f")" ;;
      7) printf '  %-8s À REVOIR : %s ; dans des paquets absents du dépôt local : %s\n' "$p" "$(resume_verif "$f")" \
           "$(awk -F'\t' '$5 == "hors_depot" || $5 == "inconnu" { printf "%s%s (%s)", s, $1, $2; s = ", " }' "$TRAVAIL/noeuds/$p/signales.tsv" 2> /dev/null)" ;;
      "") printf '  %-8s pas vérifié\n' "$p" ;;
      *) printf '  %-8s ÉCHEC (code %s) : %s\n' "$p" "$(champ "$f" code)" "$(resume_verif "$f")" ;;
    esac
  done
  echo
  echo "Comptes (numéro:groupe) :"
  for p in maitre $NOEUDS; do
    f="$TRAVAIL/comptes/controle_$p.txt"
    if [ -s "$f" ]; then printf '  %-8s %s ; administrateurs : %s\n' "$p" "$(champ "$f" comptes | sed 's/(/ /g; s/)//g; s/ \([a-z]\)/ ; \1/g')" "$(champ "$f" sudo | sed 's/ /, /g')"
    else printf '  %-8s non contrôlé\n' "$p"; fi
  done
  for p in maitre $NOEUDS; do
    f="$TRAVAIL/comptes/administration_$p.txt"
    if [ "$p" = maitre ] && [ -s "$f" ]; then
      [ "$(sed 's/.*root=//' "$f")" = L ] && c="$c${c:+ ; }maitre fait" || c="$c${c:+ ; }maitre fait, root a un mot de passe"
    elif [ -s "$f" ] && [ "$(champ "$f" code)" = 0 ]; then
      [ "$(champ "$f" root)" = L ] && c="$c${c:+ ; }$p fait" || c="$c${c:+ ; }$p fait, root a un mot de passe"
    else c="$c${c:+ ; }$p PAS FAIT"; fi
  done
  echo "Administration réservée à achour (étape 6) : $c"
  [[ "$c" == *"PAS FAIT"* || "$c" == *"root a"* ]] || echo "  achour est le seul administrateur des cinq postes ; root est verrouillé partout."
  echo
  if [ -d "$DEPOT_GIT" ]; then
    echo "Dépôt Git : $DEPOT_GIT, $(git -C "$DEPOT_GIT" rev-list --count HEAD 2> /dev/null) commits ; dernier : $(git -C "$DEPOT_GIT" log -1 --format='%h %s' 2> /dev/null)"
  else
    echo "Dépôt Git : pas encore créé"
  fi
  echo
  echo "Débit de $CIBLE vers le maître (iperf3, 10 s par mesure) :"
  if [ -s "$TRAVAIL/reseau/mesures.txt" ]; then
    awk '{ m = $5; gsub(/\./, ",", m); printf "  %s  %-8s mesure %s : %s Mbit/s, %s retransmission%s ; changement : %s\n", $1, $3, $4, m, $6, ($6 + 0 > 1 ? "s" : ""), substr($0, index($0, $7)) }' "$TRAVAIL/reseau/mesures.txt"
  else
    echo "  pas encore mesuré (étape 5)"
  fi
}

etape7() {
  titre "Étape 7 — Bilan et copie sur la clé USB"
  local n dest="$KIT/resultats_seance7" n1 n2
  for n in $NOEUDS; do recuperer "$n" > /dev/null 2>&1; done
  bash -c "$(cat "$TRAVAIL/compte.conf" "$TRAVAIL/controle.sh")" > "$TRAVAIL/comptes/controle_maitre.txt" 2> /dev/null
  for n in $NOEUDS; do controle_noeud "$n" > "$TRAVAIL/comptes/controle_$n.txt.nouveau" \
    && mv -f "$TRAVAIL/comptes/controle_$n.txt.nouveau" "$TRAVAIL/comptes/controle_$n.txt"; rm -f "$TRAVAIL/comptes/controle_$n.txt.nouveau"; done
  bilan > "$TRAVAIL/bilan_seance7.txt"
  cat "$TRAVAIL/bilan_seance7.txt"
  echo
  cp "$KIT/seance7.sh" "$TRAVAIL/" 2> /dev/null
  if ! mkdir -p "$dest" 2> /dev/null || ! touch "$dest/.essai" 2> /dev/null; then
    echec "impossible d'écrire sur la clé"; conseil "clé protégée ou pleine ? les résultats restent dans ~/seance7"
    etat 7 "échec"; return
  fi
  rm -f "$dest/.essai"
  if command -v rsync > /dev/null; then
    rsync -rt --exclude='/prive/' "$TRAVAIL/" "$dest/" 2>> "$JOURNAL"
  else
    cp -r "$TRAVAIL/." "$dest/" 2>> "$JOURNAL"; rm -rf "$dest/prive"
  fi
  sync
  n1=$(find "$TRAVAIL" -type f ! -path "$TRAVAIL/prive/*" | wc -l); n2=$(find "$dest" -type f | wc -l)
  if [ "$n2" -ge "$n1" ]; then
    ok "$n1 fichiers copiés sur la clé, dossier resultats_seance7"
    info "Éjecter la clé dans le gestionnaire de fichiers avant de la retirer."
    etat 7 "fait"
  else
    echec "copie incomplète ($n2 fichiers sur $n1)"; conseil "copier le dossier ~/seance7 à la main"
    etat 7 "échec"
  fi
}

# ---------------------------------------------------------------- étape 8
etape8() {
  titre "Arrêter les quatre nœuds"
  local r n i l reste=""
  for n in $COUPES; do
    case "$(etat_verif "$n")" in
      en_cours*) printf '  %sAttention%s : vérification encore en cours sur %s.\n' "$JAUNE" "$FIN" "$n" ;;
    esac
  done
  read -r -p "  Arrêter noeud01 à noeud04 maintenant ? (o/n) " r || return
  [ "$r" = o ] || [ "$r" = O ] || return
  for n in $NOEUDS; do
    if ! repond "$n" && ! compte_pour "$n" > /dev/null; then info "$n : déjà arrêté ou injoignable"; continue; fi
    if ! l=$(admin_pour "$n"); then echec "$n : pas de compte administrateur joignable par clé"; conseil "l'arrêter sur place : sudo poweroff"; continue; fi
    demande "$(texte_mdp "$n" "$l")"
    ssh -q -t "${SSH_OPTS[@]}" -o ServerAliveInterval=2 -o ServerAliveCountMax=3 -l "$l" "$n" 'sudo poweroff' 2> /dev/null
  done
  info "Vérification de l'arrêt (jusqu'à 45 secondes)..."
  for i in 1 2 3 4 5 6 7 8 9; do
    sleep 5; reste=""
    for n in $NOEUDS; do repond "$n" && reste="$reste $n"; done
    [ -z "$reste" ] && break
  done
  for n in $NOEUDS; do
    if [[ " $reste " == *" $n "* ]]; then echec "$n répond encore"; conseil "l'arrêter sur place : sudo poweroff"
    else ok "$n arrêté"; fi
  done
  [ -d "$KIT/resultats_seance7" ] && cp "$JOURNAL" "$KIT/resultats_seance7/" 2> /dev/null && sync
  info "Pour finir : éjecter la clé USB, puis arrêter le maître avec  sudo poweroff"
}

# ---------------------------------------------------------------- choix 9
etape9() {
  titre "Clavier du maître : changer de disposition"
  if [ -z "${DISPLAY:-}" ] || ! command -v setxkbmap > /dev/null; then
    echec "pas de session graphique"; return
  fi
  local avant; avant=$(clavier)
  if [ "$avant" = fr ]; then setxkbmap us; else setxkbmap fr; fi
  info "Disposition du clavier du maître : $avant -> $(clavier)"
  info "Sert quand un mot de passe est refusé alors qu'il marche sur le poste lui-même."
  if [ "$(clavier)" = us ]; then
    info "En us, sur ce clavier : a et q, z et w échangés ; m sur la touche « , » ; chiffres sans Maj."
  fi
  info "Le choix 9 remet le clavier français."
}

# ---------------------------------------------------------------- menu
couleur_etat() {
  case "$1" in
    fait) printf '%s%s%s' "$VERT" "$1" "$FIN" ;;
    échec*) printf '%s%s%s' "$ROUGE" "$1" "$FIN" ;;
    "à faire") printf '%s' "$1" ;;
    *) printf '%s%s%s' "$JAUNE" "$1" "$FIN" ;;
  esac
}

lancer() {
  case "$1" in
    1|'&') etape1 ;;  2|'é') etape2 ;;  3|'"') etape3 ;;  4|"'") etape4 ;;
    5|'(') etape5 ;;  6|'-') etape6 ;;  7|'è') etape7 ;;  8|'_') etape8 ;;  9|'ç') etape9 ;;
    *) return 1 ;;
  esac
}

menu() {
  local i choix
  while true; do
    clear
    printf '%sCluster ESSAI - séance 7 - maître - %s%s\n\n' "$GRAS" "$(date '+%d/%m/%Y %H:%M:%S')" "$FIN"
    for i in 1 2 3 4 5 6 7; do printf '  %s  %s %s\n' "$i" "$(pad "${NOMS[$i]}" 38)" "$(couleur_etat "$(lire_etat "$i")")"; done
    printf '  8  Arrêter les quatre nœuds\n  9  Clavier du maître : passer de fr à us, ou de us à fr (maintenant : %s)\n  0  Quitter\n\n' "$(clavier)"
    read -r -p "  Numéro de l'étape, puis Entrée : " choix || { echo; exit 0; }
    case "$choix" in
      0|'à'|q|Q) exit 0 ;;
      *) lancer "$choix" && pause ;;
    esac
  done
}

# ---------------------------------------------------------------- départ
if [ "$(id -u)" = 0 ]; then echo "Lancer sans sudo :  bash seance7.sh"; exit 1; fi
if [ "$(hostname)" != maitre ]; then echo "Ce script se lance sur le maître (ce poste s'appelle $(hostname))."; exit 1; fi
if [ "$(id -un)" != "$EQUIPE" ]; then echo "Ce script se lance avec le compte $EQUIPE (session ouverte : $(id -un))."; exit 1; fi
mkdir -p "$TRAVAIL/etat" "$TRAVAIL/noeuds" "$TRAVAIL/comptes" "$TRAVAIL/git" "$TRAVAIL/reseau"
mkdir -p "$TRAVAIL/prive" && chmod 700 "$TRAVAIL/prive"
ecrire_fichiers
note "Lancement : $VERSION, depuis $KIT"
trap 'printf "\n  (interrompu)\n"' INT

if [ $# -gt 0 ]; then
  lancer "$1" || { echo "Étape inconnue : $1 (de 1 à 9)"; exit 1; }
else
  menu
fi
