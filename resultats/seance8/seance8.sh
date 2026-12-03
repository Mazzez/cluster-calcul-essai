#!/bin/bash
# =====================================================================
#  seance8.sh - Cluster de calcul de l'ESSAI, seance 8 (jeudi 3 decembre 2026)
#
#  A lancer sur le MAITRE, avec le compte achour, dans un terminal ouvert
#  sur la cle USB « sarra » :
#      bash seance8.sh        menu des etapes
#      bash seance8.sh 3      une seule etape (ici la 3)
#
#  Chaque etape verifie son resultat et affiche REUSSI ou ECHEC.
#  Une etape peut etre relancee sans risque : ce qui est deja fait est saute.
#  Tout passe par le compte achour, seul administrateur des cinq postes.
#  Personne ne doit ouvrir de session sur l'ecran d'un noeud pendant le script.
#  Resultats : dossier ~/seance8 du maitre, copie sur la cle USB a l'etape 7.
# =====================================================================

if [ -z "${BASH_VERSION:-}" ]; then echo "Lancer avec : bash seance8.sh"; exit 1; fi
set -u

VERSION="seance8.sh, version du 3 décembre 2026"
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TRAVAIL="$HOME/seance8"
JOURNAL="$TRAVAIL/journal_seance8.txt"
EQUIPE=achour                       # seul administrateur, même numéro (1000) sur les cinq postes
NOEUDS="noeud01 noeud02 noeud03 noeud04"
declare -A IP=([maitre]=172.20.0.1 [noeud01]=172.20.0.11 [noeud02]=172.20.0.12 [noeud03]=172.20.0.13 [noeud04]=172.20.0.14)
declare -A INSTALL=([noeud01]=amara [noeud02]=touati [noeud03]=maalla [noeud04]=bhouri)
declare -A NOMS=(
  [1]="Dépôt Git du maître à jour (bundle)"
  [2]="Comptes d'installation hors de /home"
  [3]="Partage NFS de /home et /srv/depot"
  [4]="Clé MUNGE commune"
  [5]="Slurm : configuration et essais"
  [6]="Débit et retransmissions (iperf3)"
  [7]="Bilan, commit Git, copie sur la clé"
)
DEPOT_GIT=/srv/git/cluster-calcul-essai.git
BUNDLE=cluster-calcul-essai.bundle          # copie du dépôt GitHub, faite sur le Mac (git bundle)
GIT_NOM="Équipe cluster ESSAI"
GIT_COURRIEL="achour@maitre"
D_NOEUD=/var/tmp/seance8                    # sur chaque nœud : fichiers de la séance, sur son propre disque
COMPTES=/srv/comptes                        # nouveaux dossiers des comptes d'installation, hors de /home
RESEAU=172.20.0.0/24
SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=5)
RES=""                                      # résumé de l'étape en cours, repris dans le bilan

VERT=$'\033[32m'; ROUGE=$'\033[31m'; JAUNE=$'\033[33m'; GRAS=$'\033[1m'; FIN=$'\033[0m'

# ---------------------------------------------------------------- affichage
note()    { echo "$(date +%T) $*" >> "$JOURNAL"; }
resume()  { [ -n "$RES" ] && echo "$*" >> "$RES"; return 0; }
titre()   { printf '\n%s%s%s\n' "$GRAS" "$*" "$FIN"; note "===== $*"; }
info()    { printf '  %s\n' "$*"; note "        $*"; }
ok()      { printf '  %sRÉUSSI%s  %s\n' "$VERT" "$FIN" "$*"; note "REUSSI  $*"; resume "  réussi  $*"; }
echec()   { printf '  %sÉCHEC%s   %s\n' "$ROUGE" "$FIN" "$*"; note "ECHEC   $*"; resume "  ÉCHEC   $*"; }
attention() { printf '  %sATTENTION%s %s\n' "$JAUNE" "$FIN" "$*"; note "ATTENTION $*"; resume "  attention $*"; }
conseil() { printf '          %s-> %s%s\n' "$JAUNE" "$*" "$FIN"; note "        -> $*"; }
demande() { printf '\n  %s%s%s  (clavier du maître : %s)\n' "$GRAS" "$*" "$FIN" "$(clavier)"; note "        $*"; }
clavier() { local d; d=$(setxkbmap -query 2> /dev/null | awk '/^layout/ { print $2 }'); echo "${d:-?}"; }
etat()    { printf '%s\n' "$2" > "$TRAVAIL/etat/etape$1"; }
lire_etat() { if [ -s "$TRAVAIL/etat/etape$1" ]; then cat "$TRAVAIL/etat/etape$1"; else echo "à faire"; fi; }
debut_etape() { RES="$TRAVAIL/etat/resume$1.txt"; : > "$RES"; }
pad()     { local s="$1" n="$2"; printf '%s%*s' "$s" $(( n > ${#s} ? n - ${#s} : 0 )) ''; }
pause()   { echo; read -r -p "  Photo de l'écran si besoin, puis Entrée pour revenir au menu... " _ || true; }
virgule() { echo "${1//./,}"; }
champ()   { awk -F= -v k="$2" '$1 == k { v = substr($0, length(k) + 2) } END { print v }' "$1" 2> /dev/null; }
pl() { local n=${1:-0}; [[ "$n" =~ ^[0-9]+$ ]] || n=0; if [ "$n" -le 1 ]; then echo "$n $2"; else echo "$n $3"; fi; }

ecrire() {  # $1 = fichier ; contenu lu sur l'entrée standard ; remplacé seulement s'il change
  local t; t=$(mktemp "$1.XXXXXX")
  cat > "$t"; chmod 644 "$t"
  if cmp -s "$t" "$1"; then rm -f "$t"; else mv -f "$t" "$1"; fi
}

# ---------------------------------------------------------------- connexions
# Toujours avec achour : la clé du maître entre sur chaque nœud, sudo demande le mot de passe d'achour.
repond() { ping -c 1 -W 2 -q "$1" > /dev/null 2>&1; }
ssh_l()  { local n=$1 l=$2; shift 2; ssh -n "${SSH_OPTS[@]}" -l "$l" "$n" "$@"; }
cle_ok() { ssh_l "$1" "$2" true > /dev/null 2>&1; }
sudo_noeud() {  # $1 nœud, $2 commande : sudo avec achour, mot de passe tapé au clavier
  demande "$1 : mot de passe de $EQUIPE (le même que sur le maître) :"
  ssh -q -t "${SSH_OPTS[@]}" -l "$EQUIPE" "$1" "cd / && sudo $2"
}
sudo_maitre() {  # demande le mot de passe du maître seulement s'il n'est plus en mémoire
  sudo -n true 2> /dev/null && return 0
  demande "Mot de passe de $(id -un) (le compte du maître) :"
  sudo -v
}
envoyer() {  # $1 nœud, puis fichiers en plus : copiés dans /var/tmp/seance8 du nœud (son disque, hors du partage)
  local n=$1; shift
  ssh_l "$n" "$EQUIPE" "mkdir -p $D_NOEUD && chmod 700 $D_NOEUD && mkdir -p -m 700 $D_NOEUD/prive" 2> /dev/null \
    && (cd "$TRAVAIL" && scp -q "${SSH_OPTS[@]}" racine.sh seance.conf "$EQUIPE.pub" "$@" "$EQUIPE@$n:$D_NOEUD/") 2> /dev/null
}
effacer() { ssh_l "$1" "$EQUIPE" "rm -f $D_NOEUD/$2" 2> /dev/null; }   # ancien relevé, avant de relancer
releve() {  # $1 nœud, $2 relevé écrit par racine.sh : copié dans ~/seance8/noeuds/<nœud>/ ; affiche son code
  mkdir -p "$TRAVAIL/noeuds/$1"
  ssh_l "$1" "$EQUIPE" "cat $D_NOEUD/$2" > "$TRAVAIL/noeuds/$1/$2" 2> /dev/null
  champ "$TRAVAIL/noeuds/$1/$2" code
}
message() { champ "$TRAVAIL/noeuds/$1/$2" message; }
joignable() {  # $1 nœud : répond et achour entre par clé ; sinon message et conseil
  if ! repond "$1"; then echec "$1 ne répond pas"; conseil "allumé ? câble branché au switch ? puis relancer l'étape"; return 1; fi
  if ! cle_ok "$1" "$EQUIPE"; then echec "$1 : achour n'entre pas par clé"; conseil "attendre une minute, puis relancer l'étape ; sinon photo de l'écran"; return 1; fi
}
mdp_refuse() { echec "$1 : pas de résultat (mot de passe refusé ?)"; conseil "relancer l'étape ; s'il marche sur $1 lui-même : choix 9, puis l'étape"; }

trouver() {  # $1 = nom de fichier ou de dossier : à côté du script, ou sur une clé branchée
  local c
  for c in "$KIT/$1" "$KIT/../$1" /media/"$(id -un)"/*/"$1"; do
    if [ -e "$c" ]; then (cd "$(dirname "$c")" && echo "$(pwd)/$(basename "$c")"); return 0; fi
  done
  return 1
}

# ---------------------------------------------------------------- fichiers préparés
ecrire_fichiers() {
  local n
  {
    echo "# seance 8 - valeurs lues sur le maitre"
    printf 'EQUIPE=%q\nHOME_EQ=%q\nCOMPTES=%q\nIP_MAITRE=%q\n' "$EQUIPE" "$HOME" "$COMPTES" "${IP[maitre]}"
    for n in $NOEUDS; do printf 'INST_%s=%q\n' "$n" "${INSTALL[$n]}"; done
  } | ecrire "$TRAVAIL/seance.conf"
  if [ -s "$HOME/.ssh/id_ed25519.pub" ]; then ecrire "$TRAVAIL/$EQUIPE.pub" < "$HOME/.ssh/id_ed25519.pub"; fi

  # Exécuté par root (sudo) sur les nœuds, depuis /var/tmp/seance8.
  ecrire "$TRAVAIL/racine.sh" << 'EOF'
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
EOF

  # Carte du réseau du cluster : vitesse, duplex, compteurs d'erreurs (une ligne).
  ecrire "$TRAVAIL/compteurs.sh" << 'EOF'
# seance 8 - carte du reseau du cluster : vitesse, duplex et compteurs d'erreurs, en une ligne
i=$(ip -o -4 addr show 2> /dev/null | awk '$4 ~ /^172\.20\.0\./ { print $2; exit }')
s=/sys/class/net/$i
printf 'carte=%s vitesse=%s duplex=%s' "${i:-?}" "$(cat "$s/speed" 2> /dev/null || echo '?')" "$(cat "$s/duplex" 2> /dev/null || echo '?')"
for k in rx_errors rx_crc_errors rx_dropped tx_errors tx_dropped collisions; do
  printf ' %s=%s' "$k" "$(cat "$s/statistics/$k" 2> /dev/null || echo 0)"
done
echo
EOF
}

# ---------------------------------------------------------------- étape 1
etape1() {
  titre "Étape 1 — Dépôt Git du maître : mise à jour depuis GitHub (bundle), sans fusion"
  debut_etape 1
  local b cible avant apres n
  if ! command -v git > /dev/null || [ ! -d "$DEPOT_GIT" ]; then
    echec "dépôt $DEPOT_GIT absent"; conseil "photo de l'écran"; etat 1 "échec"; return
  fi
  if ! b=$(trouver "$BUNDLE"); then
    echec "$BUNDLE absent de la clé"; conseil "sur le Mac : commandes de la fiche, puis relancer l'étape 1"; etat 1 "échec"; return
  fi
  if ! git -C "$DEPOT_GIT" bundle verify "$b" > "$TRAVAIL/git/verify.txt" 2>&1; then
    echec "$BUNDLE illisible ou incomplet"; conseil "le refaire sur le Mac, puis relancer l'étape 1"; etat 1 "échec"; return
  fi
  cible=$(git ls-remote "$b" refs/heads/main 2> /dev/null | cut -f1)
  avant=$(git -C "$DEPOT_GIT" rev-parse refs/heads/main 2> /dev/null)
  if [ -z "$cible" ] || [ -z "$avant" ]; then echec "branche main introuvable"; conseil "photo de l'écran"; etat 1 "échec"; return; fi
  if [ "$cible" != "$avant" ]; then
    if ! git -C "$DEPOT_GIT" fetch -q "$b" main 2>> "$JOURNAL"; then
      echec "lecture de $BUNDLE impossible"; conseil "photo de l'écran"; etat 1 "échec"; return
    fi
    if ! git -C "$DEPOT_GIT" merge-base --is-ancestor "$avant" "$cible"; then
      if git -C "$DEPOT_GIT" merge-base --is-ancestor "$cible" "$avant"; then
        echec "$BUNDLE est plus ancien que le dépôt du maître (${cible:0:7})"; conseil "sur le Mac : git pull, puis refaire le bundle"
      else
        echec "historiques différents : mise à jour sans fusion impossible"; conseil "ne rien forcer ; photo de l'écran"
      fi
      etat 1 "échec"; return
    fi
    if ! git -C "$DEPOT_GIT" update-ref -m "seance8 : avance rapide depuis $BUNDLE" refs/heads/main "$cible" "$avant"; then
      echec "mise à jour de main impossible"; conseil "photo de l'écran"; etat 1 "échec"; return
    fi
  fi
  apres=$(git -C "$DEPOT_GIT" rev-parse refs/heads/main)
  n=$(git -C "$DEPOT_GIT" rev-list --count main)
  git -C "$DEPOT_GIT" log --oneline -8 main > "$TRAVAIL/git/log_apres_etape1.txt" 2>&1
  if ! git -C "$DEPOT_GIT" fsck --no-progress > "$TRAVAIL/git/fsck.txt" 2>&1; then
    echec "git fsck signale un problème (seance8/git/fsck.txt)"; conseil "photo de l'écran"; etat 1 "échec"; return
  fi
  if [ "$apres" != "$cible" ]; then echec "main n'est pas au commit du bundle"; etat 1 "échec"; return; fi
  if [ "$avant" = "$cible" ]; then
    ok "déjà à jour : ${apres:0:7}, $n commits"
  else
    ok "mis à jour sans fusion : ${avant:0:7} -> ${apres:0:7}, $n commits ; dernier : $(git -C "$DEPOT_GIT" log -1 --format=%s main)"
  fi
  etat 1 "fait"
}

# ---------------------------------------------------------------- étape 2
etape2() {
  titre "Étape 2 — Comptes d'installation hors de /home ; clé du maître pour le partage"
  debut_etape 2
  local n l c h a cle bons=0
  # a. Maître : après le partage, les nœuds liront le ~/.ssh/authorized_keys d'achour du maître.
  cle=$(head -n 1 "$HOME/.ssh/id_ed25519.pub" 2> /dev/null)
  if [ -z "$cle" ]; then echec "clé SSH du maître absente (~/.ssh/id_ed25519.pub)"; conseil "photo de l'écran"; etat 2 "échec"; return; fi
  a="$HOME/.ssh/authorized_keys"
  if grep -qxF -- "$cle" "$a" 2> /dev/null; then
    info "Maître : la clé du maître est déjà dans ~/.ssh/authorized_keys d'achour."
  else
    if [ -e "$a" ] && [ ! -e "$a.avant-seance8" ]; then cp -p "$a" "$a.avant-seance8"; fi
    echo "$cle" >> "$a"; info "Maître : clé du maître ajoutée à ~/.ssh/authorized_keys d'achour."
  fi
  chmod 700 "$HOME/.ssh"; chmod 600 "$a"; chmod go-w "$HOME"
  if ssh_l maitre "$EQUIPE" true > /dev/null 2>&1; then
    ok "maître : achour entre par clé sur le maître lui-même (fichier que liront les nœuds)"
  else
    ssh -v -n "${SSH_OPTS[@]}" -l "$EQUIPE" maitre true > "$TRAVAIL/comptes/ssh_maitre.txt" 2>&1
    echec "maître : achour n'entre pas par clé sur le maître (seance8/comptes/ssh_maitre.txt)"
    conseil "photo de l'écran ; ne pas faire l'étape 3"; etat 2 "échec"; return
  fi
  # b. Nœuds : le dossier du compte d'installation, avec sa clé, passe dans /srv/comptes.
  for n in $NOEUDS; do
    l=${INSTALL[$n]}
    joignable "$n" || continue
    h=$(ssh_l "$n" "$EQUIPE" "getent passwd $l | cut -d: -f6" 2> /dev/null)
    if [ "$h" = "$COMPTES/$l" ] && cle_ok "$n" "$l"; then ok "$n : déjà fait ($l dans $h, entre par clé)"; bons=$((bons + 1)); continue; fi
    if ! envoyer "$n"; then echec "$n : copie des fichiers de la séance impossible"; conseil "relancer l'étape 2"; continue; fi
    effacer "$n" comptes.txt
    sudo_noeud "$n" "bash $D_NOEUD/racine.sh comptes"
    c=$(releve "$n" comptes.txt)
    case "$c" in
      0) if cle_ok "$n" "$l"; then ok "$n : $l dans $COMPTES/$l, entre toujours par clé (accès de secours)"; bons=$((bons + 1))
         else echec "$n : $l déplacé, mais n'entre plus par clé"; conseil "photo de l'écran ; achour reste l'accès normal"; fi ;;
      4) echec "$n : rien n'a changé : une session reste ouverte avec $l"; conseil "sur l'écran de $n, taper exit, puis relancer l'étape 2" ;;
      "") mdp_refuse "$n" ;;
      *) echec "$n : $(message "$n" comptes.txt)"; conseil "photo de l'écran" ;;
    esac
  done
  if [ "$bons" = 4 ]; then etat 2 "fait"; else etat 2 "$bons nœuds sur 4"; fi
}

# ---------------------------------------------------------------- étape 3
fs2() {  # nœuds donnés : chacun lit le fichier témoin du maître et écrit le sien (FS2 : mêmes fichiers, mêmes droits)
  local n lu t ref bons=0
  rm -f "$TRAVAIL"/nfs/ecrit_par_*.txt "$TRAVAIL/nfs/fs2.txt"
  printf 'Témoin écrit sur le maître le %s.\n' "$(date '+%d/%m/%Y %H:%M:%S')" > "$TRAVAIL/nfs/temoin.txt"
  chmod 640 "$TRAVAIL/nfs/temoin.txt"
  ref="$(sha256sum < "$TRAVAIL/nfs/temoin.txt" | cut -c1-16) $(stat -c '%U:%G %a' "$TRAVAIL/nfs/temoin.txt")"
  echo "maitre $ref" >> "$TRAVAIL/nfs/fs2.txt"
  for n in "$@"; do
    # shellcheck disable=SC2016  # variables du nœud
    lu=$(ssh_l "$n" "$EQUIPE" 'f=$HOME/seance8/nfs/temoin.txt; echo "$(sha256sum < "$f" | cut -c1-16) $(stat -c "%U:%G %a" "$f")"; echo "Écrit par $(hostname) le $(date +%T)." > "$HOME/seance8/nfs/ecrit_par_$(hostname).txt"' 2> /dev/null)
    t=$(stat -c '%U:%G %a' "$TRAVAIL/nfs/ecrit_par_$n.txt" 2> /dev/null)
    echo "$n lu=$lu ecrit=$t" >> "$TRAVAIL/nfs/fs2.txt"
    if [ "$lu" = "$ref" ] && [ "${t%% *}" = "$EQUIPE:$(id -gn)" ]; then bons=$((bons + 1))
    else echec "$n : témoin lu « ${lu:-rien} » ; fichier écrit sur le partage : ${t:-absent}"; fi
  done
  if [ "$bons" = "$#" ]; then ok "FS2 : $bons nœuds lisent le témoin du maître (même contenu, $EQUIPE, droits ${ref##* }) ; leurs fichiers sont sur le maître"; return 0; fi
  return 1
}

etape3() {
  titre "Étape 3 — Partage NFS : /home (lecture et écriture) et /srv/depot (lecture seule)"
  debut_etape 3
  local n c jeton emp bons=0 liste=""
  if [ "$(lire_etat 2)" != fait ]; then
    echec "étape 2 pas terminée : les dossiers des comptes d'installation seraient cachés"; conseil "faire l'étape 2 d'abord"; return
  fi
  if ! sudo_maitre; then echec "mot de passe refusé"; conseil "relancer l'étape 3"; etat 3 "échec"; return; fi
  # a. Maître : serveur NFS
  ecrire "$TRAVAIL/nfs/cluster.exports" << EOF
# cluster ESSAI (seance 8) : partages NFS pour les noeuds du reseau $RESEAU
/home       $RESEAU(rw,sync,no_subtree_check,root_squash)
/srv/depot  $RESEAU(ro,sync,no_subtree_check,root_squash)
EOF
  sudo install -d -m 755 /etc/exports.d && sudo install -m 644 "$TRAVAIL/nfs/cluster.exports" /etc/exports.d/cluster.exports
  sudo systemctl enable nfs-server > /dev/null 2>&1
  sudo systemctl restart nfs-server 2>> "$JOURNAL"
  sudo exportfs -ra 2>> "$JOURNAL"
  sudo exportfs -v > "$TRAVAIL/nfs/exportfs_maitre.txt" 2>&1
  if grep -q '^/home' "$TRAVAIL/nfs/exportfs_maitre.txt" && grep -q '^/srv/depot' "$TRAVAIL/nfs/exportfs_maitre.txt" \
     && systemctl is-active -q nfs-server; then
    ok "maître : serveur NFS actif ; /home et /srv/depot partagés pour $RESEAU"
  else
    echec "maître : partages absents (seance8/nfs/exportfs_maitre.txt)"; conseil "photo de l'écran"; etat 3 "échec"; return
  fi
  jeton=$(od -An -N8 -tx8 /dev/urandom | tr -d ' \n')
  printf '%s\n' "$jeton" > "$TRAVAIL/nfs/jeton"; chmod 644 "$TRAVAIL/nfs/jeton"
  emp=$(sha256sum /srv/depot/SHA256SUMS 2> /dev/null | cut -d' ' -f1)
  if [ -z "$emp" ]; then echec "/srv/depot/SHA256SUMS absent du maître"; conseil "photo de l'écran"; etat 3 "échec"; return; fi
  # b. Nœuds : /home et /srv/depot du maître, montés au premier accès
  for n in $NOEUDS; do
    joignable "$n" || continue
    # shellcheck disable=SC2016  # variables du nœud
    if [ "$(ssh_l "$n" "$EQUIPE" 'cat "$HOME/seance8/nfs/jeton"; stat -f -c %T /srv/depot/SHA256SUMS' 2> /dev/null | tr '\n' ' ')" = "$jeton nfs " ]; then
      ok "$n : déjà fait (/home et /srv/depot du maître)"; bons=$((bons + 1)); liste="$liste $n"; continue
    fi
    if ! envoyer "$n"; then echec "$n : copie des fichiers de la séance impossible"; conseil "relancer l'étape 3"; continue; fi
    effacer "$n" nfs.txt
    sudo_noeud "$n" "bash $D_NOEUD/racine.sh nfs $jeton $emp"
    c=$(releve "$n" nfs.txt)
    case "$c" in
      0) if cle_ok "$n" "$EQUIPE"; then
           ok "$n : /home et /srv/depot du maître ; achour entre par clé"; bons=$((bons + 1)); liste="$liste $n"
         else
           echec "$n : partages en place, mais achour n'entre plus par clé"; conseil "photo de l'écran ; retour en arrière : voir la fiche"
         fi ;;
      2) echec "$n : $(message "$n" nfs.txt)"; conseil "faire l'étape 2 d'abord" ;;
      3) echec "$n : le maître ne répond pas sur le port NFS"; conseil "photo de l'écran" ;;
      "") mdp_refuse "$n" ;;
      *) echec "$n : $(message "$n" nfs.txt)"; conseil "rien n'est resté : $n garde ses dossiers locaux ; photo de l'écran" ;;
    esac
  done
  # c. FS2 : mêmes fichiers et mêmes droits sur chaque nœud
  # shellcheck disable=SC2086
  if [ -n "$liste" ] && fs2 $liste && [ "$bons" = 4 ]; then
    etat 3 "fait"; info "Arrêter toujours les nœuds avant le maître : ils lisent /home sur lui."
  else
    etat 3 "$bons nœuds sur 4"
  fi
}

# ---------------------------------------------------------------- étape 4
croise() {  # $1 nœud : un message MUNGE du maître est lu par le nœud, et un message du nœud par le maître
  munge -n 2> /dev/null | ssh "${SSH_OPTS[@]}" -l "$EQUIPE" "$1" unmunge > "$TRAVAIL/munge/vers_$1.txt" 2>&1 \
    && ssh_l "$1" "$EQUIPE" 'munge -n' 2> /dev/null | unmunge > "$TRAVAIL/munge/depuis_$1.txt" 2>&1
}

etape4() {
  titre "Étape 4 — Clé MUNGE du maître sur les quatre nœuds"
  debut_etape 4
  local n c emp bons=0
  if ! sudo_maitre; then echec "mot de passe refusé"; conseil "relancer l'étape 4"; etat 4 "échec"; return; fi
  if ! systemctl is-active -q munge; then sudo systemctl restart munge; sleep 1; fi
  emp=$(sudo sha256sum /etc/munge/munge.key 2> /dev/null | cut -d' ' -f1)
  if [ -z "$emp" ] || ! systemctl is-active -q munge; then
    echec "maître : munge inactif ou clé illisible"; conseil "photo de l'écran"; etat 4 "échec"; return
  fi
  info "Clé MUNGE du maître : empreinte ${emp:0:16}"
  for n in $NOEUDS; do
    joignable "$n" || continue
    if croise "$n"; then ok "$n : déjà fait (même clé : le maître et $n se reconnaissent)"; bons=$((bons + 1)); continue; fi
    ( umask 077; sudo cat /etc/munge/munge.key > "$TRAVAIL/prive/munge.key" )
    if ! envoyer "$n" || ! scp -q "${SSH_OPTS[@]}" "$TRAVAIL/prive/munge.key" "$EQUIPE@$n:$D_NOEUD/prive/munge.key" 2> /dev/null; then
      echec "$n : copie de la clé impossible"; conseil "relancer l'étape 4"; rm -f "$TRAVAIL/prive/munge.key"; continue
    fi
    effacer "$n" munge.txt
    sudo_noeud "$n" "bash $D_NOEUD/racine.sh munge $emp"
    effacer "$n" prive/munge.key
    c=$(releve "$n" munge.txt)
    if [ "$c" = 0 ] && croise "$n"; then
      ok "$n : clé du maître installée ; munge actif ; le maître et $n se reconnaissent"; bons=$((bons + 1))
    elif [ "$c" = 0 ]; then
      echec "$n : clé installée, mais l'essai croisé échoue (seance8/munge/)"; conseil "heure du nœud ? photo de l'écran"
    elif [ -z "$c" ]; then mdp_refuse "$n"
    else echec "$n : $(message "$n" munge.txt)"; conseil "photo de l'écran ; relancer l'étape 4"; fi
  done
  rm -f "$TRAVAIL/prive/munge.key"
  if [ "$bons" = 4 ]; then etat 4 "fait"; else etat 4 "$bons nœuds sur 4"; fi
}

# ---------------------------------------------------------------- étape 5
ecrire_slurm() {  # $1 = cgroup (limite de mémoire, FS3) ou simple
  {
    echo "# slurm.conf - cluster de calcul de l'ESSAI (seance 8, $(date '+%d/%m/%Y'))"
    echo "# Identique sur les cinq postes ; ecrit par seance8.sh. Materiel lu par « slurmd -C » sur chaque noeud."
    echo "ClusterName=essai"
    echo "SlurmctldHost=maitre"
    echo "SlurmUser=slurm"
    echo "AuthType=auth/munge"
    echo "MpiDefault=none"
    echo "ReturnToService=2"
    echo "SchedulerType=sched/backfill"
    echo "SelectType=select/cons_tres"
    if [ "$1" = cgroup ]; then
      echo "SelectTypeParameters=CR_CPU_Memory"
      echo "DefMemPerCPU=400"
      echo "ProctrackType=proctrack/cgroup"
      echo "TaskPlugin=task/cgroup,task/affinity"
    else
      echo "SelectTypeParameters=CR_CPU"
      echo "ProctrackType=proctrack/linuxproc"
      echo "TaskPlugin=task/none"
    fi
    echo "StateSaveLocation=/var/lib/slurm/slurmctld"
    echo "SlurmdSpoolDir=/var/lib/slurm/slurmd"
    echo "SlurmctldPidFile=/run/slurmctld/slurmctld.pid"
    echo "SlurmdPidFile=/run/slurm/slurmd.pid"
    echo "SlurmctldLogFile=/var/log/slurm/slurmctld.log"
    echo "SlurmdLogFile=/var/log/slurm/slurmd.log"
    echo "JobAcctGatherType=jobacct_gather/none"
    echo "AccountingStorageType=accounting_storage/none"
    echo "#"
    echo "# Noeuds : memoire arrondie a la centaine de Mio inferieure"
    cat "$TRAVAIL/slurm/noeuds.conf"
    echo "PartitionName=calcul Nodes=${NOEUDS// /,} Default=YES MaxTime=INFINITE State=UP"
  } | ecrire "$TRAVAIL/slurm/slurm.conf"
  if [ "$1" = cgroup ]; then
    printf '%s\n' "# cgroup.conf - cluster de calcul de l'ESSAI (seance 8) : memoire et coeurs de chaque tache (FS3)" \
      "CgroupPlugin=autodetect" "IgnoreSystemdOnFailure=yes" "ConstrainCores=yes" "ConstrainRAMSpace=yes" | ecrire "$TRAVAIL/slurm/cgroup.conf"
  else
    printf '%s\n' "# cgroup.conf - cluster de calcul de l'ESSAI (seance 8) : configuration simple, sans cgroups" \
      "CgroupPlugin=disabled" | ecrire "$TRAVAIL/slurm/cgroup.conf"
  fi
}

installer_maitre() {  # slurm.conf et cgroup.conf du maître ; anciens fichiers gardés une fois
  local f
  sudo install -d -m 755 /etc/slurm
  for f in slurm.conf cgroup.conf; do
    if [ -s "$TRAVAIL/slurm/$f" ]; then
      if ! sudo cmp -s "$TRAVAIL/slurm/$f" "/etc/slurm/$f"; then
        if sudo test -e "/etc/slurm/$f" && ! sudo test -e "/etc/slurm/$f.avant-seance8"; then sudo cp -p "/etc/slurm/$f" "/etc/slurm/$f.avant-seance8"; fi
        sudo install -m 644 "$TRAVAIL/slurm/$f" "/etc/slurm/$f"
      fi
    elif sudo test -e "/etc/slurm/$f"; then
      sudo mv -f "/etc/slurm/$f" "/etc/slurm/$f.retire-seance8"
    fi
  done
}

disponibles() { sinfo -h -N -o '%N %t' 2> /dev/null | awk '$2 ~ /^(idle|mix|alloc)$/ { print $1 }' | sort -u | tr '\n' ' '; }

essais_slurm() {  # $1 = mode ; dans ~/seance8/slurm/essais, dossier partagé
  local d="$TRAVAIL/slurm/essais" r t0 t total m
  mkdir -p "$d"; rm -f "$d"/*.txt
  cd "$d" || return 1
  # a. Une tâche sur chaque nœud
  t0=$(date +%s)
  r=$(timeout 120 srun -N4 -n4 -t 2 hostname 2> "$d/essai1.err" | sort | tr '\n' ' ')
  t=$(( $(date +%s) - t0 ))
  echo "$r" > "$d/essai1.txt"
  if [ "$r" = "noeud01 noeud02 noeud03 noeud04 " ]; then ok "srun sur 4 nœuds (1 tâche chacun) : noeud01 à noeud04 répondent, en $t s"
  else echec "srun sur 4 nœuds : ${r:-rien} ($(head -c 150 "$d/essai1.err" | tr '\n' ' '))"; cd "$TRAVAIL" || true; return 1; fi
  # b. Tous les processeurs en même temps
  total=$(sinfo -h -o %C 2> /dev/null | awk -F/ '{ print $4 }')
  r=$(timeout 120 srun -N4 -n"${total:-16}" -t 2 hostname 2> "$d/essai2.err" | sort | uniq -c | awk '{ printf "%s%s %s", s, $2, $1; s = ", " }')
  echo "$r" > "$d/essai2.txt"
  if [ "$(echo "$r" | grep -o '[0-9]*$' | head -1)" != "" ]; then ok "${total:-16} tâches en même temps : $r"
  else echec "${total:-16} tâches en même temps : échec ($(head -c 150 "$d/essai2.err" | tr '\n' ' '))"; fi
  # c. Les tâches écrivent dans le dossier partagé (FS2)
  # shellcheck disable=SC2016  # variables des nœuds
  timeout 120 srun -N4 -n4 -t 2 bash -c 'echo "$(hostname) $(id -un) $(pwd)" > "partage_$(hostname).txt"' 2> "$d/essai3.err"
  r=$(cat "$d"/partage_noeud0*.txt 2> /dev/null | awk '{ print $1 }' | sort | tr '\n' ' ')
  if [ "$r" = "noeud01 noeud02 noeud03 noeud04 " ]; then ok "chaque tâche écrit dans ~/seance8/slurm/essais : 4 fichiers visibles sur le maître"
  else echec "fichiers écrits par les tâches : ${r:-aucun}"; fi
  # d. Limite de mémoire (FS3) : 100 Mo sous la limite, puis 300 Mo avec une limite de 100 Mo, sur noeud02 (HP)
  if [ "$1" = cgroup ]; then
    r=$(timeout 120 srun -n1 -w noeud02 --mem=300M -t 2 python3 -c 'x = b"a" * (100 * 1024 * 1024); print("termine")' 2> "$d/essai4a.err")
    if [ "$r" = termine ]; then ok "noeud02 : tâche de 100 Mo, limite de 300 Mo : terminée normalement"
    else echec "noeud02 : tâche de 100 Mo, limite de 300 Mo : ${r:-arrêtée} ($(head -c 150 "$d/essai4a.err" | tr '\n' ' '))"; fi
    r=$(timeout 120 srun -n1 -w noeud02 --mem=100M -t 2 python3 -c 'x = b"a" * (300 * 1024 * 1024); print("termine")' 2> "$d/essai4b.err")
    m=$(grep -ciE 'oom|out of memory' "$d/essai4b.err")
    sleep 2
    if [ "$r" != termine ] && [ "${m:-0}" -gt 0 ] && [[ " $(disponibles)" == *" noeud02 "* ]]; then
      ok "FS3 : tâche de 300 Mo avec une limite de 100 Mo arrêtée (mémoire dépassée) ; noeud02 reste disponible"
    else
      echec "FS3 : tâche de 300 Mo avec une limite de 100 Mo : ${r:-arrêtée} ; messages : $(head -c 150 "$d/essai4b.err" | tr '\n' ' ')"
    fi
  else
    attention "FS3 non mesuré : configuration simple, sans limite de mémoire"
  fi
  cd "$TRAVAIL" || true
}

etape5() {
  titre "Étape 5 — Slurm : configuration commune, services et essais"
  debut_etape 5
  local n f l c uid0 diff="" mode=cgroup r i dispo bons=0
  [ -e "$TRAVAIL/etat/slurm_simple" ] && mode=simple
  if [ "$mode" = cgroup ] && [ -e "$TRAVAIL/etat/slurm_echec_cgroup" ]; then
    echo
    read -r -p "  slurmd n'a pas démarré avec la limite de mémoire. Passer à la configuration simple, sans limite ? (o/n) " r || return
    if [ "$r" = o ] || [ "$r" = O ]; then mode=simple; touch "$TRAVAIL/etat/slurm_simple"; fi
  fi
  [ "$(lire_etat 4)" = fait ] || attention "étape 4 pas terminée : Slurm a besoin de la même clé MUNGE partout"
  [ "$(lire_etat 3)" = fait ] || attention "étape 3 pas terminée : les essais écrivent dans le dossier partagé"
  if ! sudo_maitre; then echec "mot de passe refusé"; conseil "relancer l'étape 5"; etat 5 "échec"; return; fi
  # a. Matériel de chaque nœud (slurmd -C) et numéro du compte slurm
  uid0=$(id -u slurm 2> /dev/null)
  : > "$TRAVAIL/slurm/noeuds.conf"
  for n in $NOEUDS; do
    joignable "$n" || { etat 5 "échec"; return; }
    f="$TRAVAIL/slurm/materiel_$n.txt"
    # shellcheck disable=SC2016  # variables du nœud
    ssh_l "$n" "$EQUIPE" 'echo "uid=$(id -u slurm 2> /dev/null)"; echo "dbus=$(systemctl is-active dbus 2> /dev/null)"; /usr/sbin/slurmd -C 2> /dev/null | head -n 1' > "$f" 2> /dev/null
    l=$(grep '^NodeName=' "$f")
    if [ -z "$l" ]; then echec "$n : « slurmd -C » ne donne pas le matériel"; conseil "photo de l'écran"; etat 5 "échec"; return; fi
    [ "$(champ "$f" uid)" = "$uid0" ] || diff="$diff $n($(champ "$f" uid))"
    echo "$l" | awk '{ for (i = 1; i <= NF; i++) if ($i ~ /^RealMemory=/) { split($i, a, "="); $i = "RealMemory=" int(a[2] / 100) * 100 } print }' >> "$TRAVAIL/slurm/noeuds.conf"
  done
  if [ -n "$diff" ]; then echec "compte slurm : numéro $uid0 sur le maître, autre numéro sur :$diff"; conseil "photo de l'écran"; etat 5 "échec"; return; fi
  ecrire_slurm "$mode"
  info "Configuration ($mode) : seance8/slurm/slurm.conf ; nœuds :"
  sed 's/^/          /' "$TRAVAIL/slurm/noeuds.conf" | tee -a "$JOURNAL"
  # b. Maître : slurmctld
  installer_maitre
  sudo systemctl enable slurmctld > /dev/null 2>&1
  sudo systemctl restart slurmctld 2>> "$JOURNAL"
  for i in $(seq 15); do scontrol ping 2> /dev/null | grep -q 'is UP' && break; sleep 1; done
  if scontrol ping 2> /dev/null | grep -q 'is UP'; then
    ok "maître : slurmctld actif"
  else
    sudo journalctl -u slurmctld -n 40 --no-pager > "$TRAVAIL/slurm/slurmctld_journal.txt" 2>&1
    sudo tail -n 40 /var/log/slurm/slurmctld.log > "$TRAVAIL/slurm/slurmctld_log.txt" 2>&1
    echec "maître : slurmctld ne démarre pas : $(grep -hiE 'error|fatal' "$TRAVAIL"/slurm/slurmctld_*.txt | tail -n 2 | tr '\n' ' ' | cut -c1-200)"
    conseil "photo de l'écran ; m'envoyer seance8/slurm/"; etat 5 "échec"; return
  fi
  # c. Nœuds : slurmd
  for n in $NOEUDS; do
    ssh_l "$n" "$EQUIPE" "rm -f $D_NOEUD/slurm.conf $D_NOEUD/cgroup.conf" 2> /dev/null
    if ! envoyer "$n" slurm/slurm.conf slurm/cgroup.conf; then
      echec "$n : copie de la configuration impossible"; conseil "relancer l'étape 5"; continue
    fi
    effacer "$n" slurm.txt
    sudo_noeud "$n" "bash $D_NOEUD/racine.sh slurm"
    c=$(releve "$n" slurm.txt)
    case "$c" in
      0) ok "$n : configuration installée, slurmd actif"; bons=$((bons + 1)) ;;
      "") mdp_refuse "$n" ;;
      *) echec "$n : $(message "$n" slurm.txt)"
         ssh_l "$n" "$EQUIPE" "cat $D_NOEUD/slurmd_journal.txt $D_NOEUD/slurmd_log.txt" > "$TRAVAIL/noeuds/$n/slurmd_erreurs.txt" 2> /dev/null
         if [ "$mode" = cgroup ]; then touch "$TRAVAIL/etat/slurm_echec_cgroup"; conseil "photo ; relancer l'étape 5 : elle proposera la configuration simple"
         else conseil "photo de l'écran ; m'envoyer seance8/noeuds/$n/slurmd_erreurs.txt"; fi ;;
    esac
  done
  # d. Nœuds disponibles dans Slurm
  info "Attente des nœuds dans Slurm (jusqu'à 60 s)..."
  for i in $(seq 12); do
    dispo=$(disponibles)
    [ "$dispo" = "noeud01 noeud02 noeud03 noeud04 " ] && break
    if [ "$i" = 6 ]; then
      for n in $NOEUDS; do
        case "$(sinfo -h -n "$n" -o %t 2> /dev/null)" in down|drain|drng|drained) sudo scontrol update NodeName="$n" State=RESUME 2>> "$JOURNAL" ;; esac
      done
    fi
    sleep 5
  done
  sinfo -N -l > "$TRAVAIL/slurm/sinfo.txt" 2>&1; sinfo -R > "$TRAVAIL/slurm/raisons.txt" 2>&1
  scontrol show nodes > "$TRAVAIL/slurm/noeuds_slurm.txt" 2>&1
  info "État dans Slurm : $(sinfo -h -N -o '%N:%t' 2> /dev/null | sort -u | tr '\n' ' ')"
  if [ "$dispo" != "noeud01 noeud02 noeud03 noeud04 " ]; then
    echec "nœuds disponibles : ${dispo:-aucun} ; raisons : $(sinfo -h -R -o '%n %E' 2> /dev/null | tr '\n' ';' | cut -c1-200)"
    conseil "photo de l'écran ; m'envoyer seance8/slurm/"; etat 5 "$bons nœuds sur 4"; return
  fi
  ok "les quatre nœuds sont disponibles (partition calcul, $(sinfo -h -o %C | awk -F/ '{ print $4 }') processeurs)"
  # e. Essais
  if essais_slurm "$mode" && [ "$bons" = 4 ] && ! grep -q 'ÉCHEC' "$RES"; then
    if [ "$mode" = cgroup ]; then etat 5 "fait"; else etat 5 "fait, sans limite de mémoire"; fi
  else
    etat 5 "essais à revoir"
  fi
}

# ---------------------------------------------------------------- étape 6
SERVEURS=""
serveur_iperf() {  # $1 port, $2 fichier JSON : un serveur iperf3 pour une seule mesure
  iperf3 -s -1 -p "$1" -J > "$2" 2> "$2.err" &
  SERVEURS="$SERVEURS $!"
  local i; for i in $(seq 15); do ss -ltnH "sport = :$1" 2> /dev/null | grep -q . && return 0; sleep 0.2; done
  return 1
}
arreter_serveurs() {  # le serveur finit seul après la mesure ; arrêté au bout de 10 s s'il attend encore
  local p i
  for p in $SERVEURS; do
    for i in $(seq 20); do kill -0 "$p" 2> /dev/null || break; sleep 0.5; done
    kill "$p" 2> /dev/null; wait "$p" 2> /dev/null
  done
  SERVEURS=""
}
debit() {  # fichier JSON de l'émetteur -> « Mbit/s reçus  retransmissions »
  python3 -I - "$1" 2> /dev/null << 'EOF' || echo "? ?"
import json, sys
e = json.load(open(sys.argv[1]))["end"]
print("%.1f %d" % (e["sum_received"]["bits_per_second"] / 1e6, e["sum_sent"].get("retransmits", 0)))
EOF
}
mesure() {  # $1 nœud, $2 vers|depuis (le maître), $3 préfixe des fichiers : affiche « Mbit/s retransmissions »
  local o=""
  [ "$2" = depuis ] && o="-R"
  serveur_iperf 5201 "$3_serveur.json"
  ssh_l "$1" "$EQUIPE" "iperf3 -c ${IP[maitre]} -p 5201 -t 10 $o -J" > "$3_client.json" 2> "$3_client.err"
  arreter_serveurs
  # Le client reçoit aussi les retransmissions de l'émetteur : le nœud (vers), ou le maître (depuis, -R).
  debit "$3_client.json"
}
compteurs() { if [ "$1" = maitre ]; then bash "$TRAVAIL/compteurs.sh"; else ssh "${SSH_OPTS[@]}" -l "$EQUIPE" "$1" 'bash -s' < "$TRAVAIL/compteurs.sh" 2> /dev/null; fi; }
ecart() {  # $1 ligne avant, $2 ligne après, $3 compteur : différence
  awk -v a="$1" -v b="$2" -v k="$3" 'BEGIN { n = split(a, x, " "); for (i = 1; i <= n; i++) { split(x[i], y, "="); va[y[1]] = y[2] }
    n = split(b, x, " "); for (i = 1; i <= n; i++) { split(x[i], y, "="); vb[y[1]] = y[2] }
    print vb[k] - va[k] }'
}

etape6() {
  titre "Étape 6 — Débit et retransmissions des quatre nœuds (iperf3, 10 s par mesure)"
  debut_etape 6
  local n note h R="$TRAVAIL/reseau" r1 r2 e sous=0 a_voir="" ok_n=0
  local -A AV AP
  if ! command -v iperf3 > /dev/null; then echec "iperf3 absent du maître"; conseil "photo de l'écran"; etat 6 "échec"; return; fi
  for n in $NOEUDS; do joignable "$n" || { etat 6 "échec"; return; }; done
  pkill -u "$(id -u)" -x iperf3 2> /dev/null   # serveur resté d'un essai interrompu
  echo
  read -r -p "  Changement fait (câble, port du switch) ? Un mot pour le journal, ou Entrée si rien : " note || note=""
  note=${note:-aucun}
  h=$(date +%H%M%S)
  info "Changement noté : $note. Pour chaque nœud : nœud -> maître, puis maître -> nœud (environ 2 minutes)..."
  for n in maitre $NOEUDS; do AV[$n]=$(compteurs "$n"); done
  for n in $NOEUDS; do
    r1=$(mesure "$n" vers "$R/${h}_${n}_vers")
    r2=$(mesure "$n" depuis "$R/${h}_${n}_depuis")
    echo "$(date +%T) $h $n ${r1// / } ${r2// / } $note" >> "$R/mesures.txt"
    info "$n -> maître : $(virgule "${r1%% *}") Mbit/s, $(pl "${r1##* }" retransmission retransmissions) ; maître -> $n : $(virgule "${r2%% *}") Mbit/s, $(pl "${r2##* }" retransmission retransmissions)"
    awk -v a="${r1%% *}" -v b="${r2%% *}" 'BEGIN { exit !(a == "?" || b == "?" || a + 0 < 90 || b + 0 < 90) }' && sous=$((sous + 1))
  done
  for n in maitre $NOEUDS; do AP[$n]=$(compteurs "$n"); echo "$h $n avant ${AV[$n]}" >> "$R/compteurs.txt"; echo "$h $n apres ${AP[$n]}" >> "$R/compteurs.txt"; done
  for n in maitre $NOEUDS; do
    e=$(( $(ecart "${AV[$n]}" "${AP[$n]}" rx_errors) + $(ecart "${AV[$n]}" "${AP[$n]}" tx_errors) + $(ecart "${AV[$n]}" "${AP[$n]}" collisions) ))
    info "$(pad "$n" 8) carte $(echo "${AP[$n]}" | tr ' ' '\n' | awk -F= '$1 == "vitesse" || $1 == "duplex" { printf "%s ", $2 }'); erreurs pendant les mesures : $e (CRC $(ecart "${AV[$n]}" "${AP[$n]}" rx_crc_errors))"
    if [ "$e" != 0 ]; then a_voir="$a_voir $n"; fi
    [[ "${AP[$n]}" == *"duplex=half"* ]] && a_voir="$a_voir $n(half-duplex)"
  done
  if [ "$sous" = 0 ]; then ok "8 mesures sur 8 à 90 Mbit/s ou plus (FC1)"; ok_n=1; else echec "$sous nœud(s) sous 90 Mbit/s"; fi
  # Un nœud est à surveiller s'il a des retransmissions dans ses deux mesures, ou si une carte compte des erreurs.
  r1=$(awk -v h="$h" '$2 == h && $5 > 0 && $7 > 0 { printf "%s%s", s, $3; s = " " }' "$R/mesures.txt")
  if [ -n "$r1" ]; then attention "retransmissions dans les deux sens pour : $r1 ; à comparer avec les séances 6 et 7"; fi
  if [ -n "$a_voir" ]; then attention "carte avec erreurs :$a_voir ; changer le câble ou le port de ce poste, puis relancer l'étape 6"
  else ok "aucune erreur sur les cartes réseau des cinq postes pendant les mesures"; fi
  if [ "$ok_n" = 1 ] && [ -z "$a_voir" ]; then etat 6 "fait"; else etat 6 "à revoir"; fi
}

# ---------------------------------------------------------------- étape 7
bilan() {
  local i f
  echo "BILAN - séance 8 du cluster - $(date '+%d/%m/%Y %H:%M')"
  for i in 1 2 3 4 5 6; do printf '  %s  %s %s\n' "$i" "$(pad "${NOMS[$i]}" 38)" "$(lire_etat "$i")"; done
  for i in 1 2 3 4 5 6; do
    f="$TRAVAIL/etat/resume$i.txt"
    [ -s "$f" ] || continue
    echo; echo "Étape $i — ${NOMS[$i]} :"; cat "$f"
  done
  echo
  if [ -s "$TRAVAIL/slurm/noeuds.conf" ]; then echo "Nœuds dans slurm.conf :"; sed 's/^/  /' "$TRAVAIL/slurm/noeuds.conf"; fi
  if [ -s "$TRAVAIL/reseau/mesures.txt" ]; then
    echo; echo "Mesures iperf3 (heure, nœud, vers le maître : Mbit/s retr., depuis le maître : Mbit/s retr., changement) :"
    awk '{ printf "  %s  %-8s %s Mbit/s %s retr. ; %s Mbit/s %s retr. ; %s\n", $1, $3, $4, $5, $6, $7, substr($0, index($0, $8)) }' "$TRAVAIL/reseau/mesures.txt"
  fi
}

commit_git() {  # journal de la clé et ~/seance8 versés dans le dépôt du maître, puis fichier de retour pour GitHub
  local j tmp w n_avant n_apres x
  if [ "$(lire_etat 1)" != fait ]; then
    echec "commit non fait : le dépôt du maître n'a pas été mis à jour (étape 1)"; conseil "faire l'étape 1, puis relancer l'étape 7"; return 1
  fi
  j=$(trouver journal_de_bord.md) || j=""
  tmp=$(mktemp -d); w="$tmp/travail"
  if ! git clone -q "$DEPOT_GIT" "$w" 2>> "$JOURNAL"; then rm -rf "$tmp"; echec "dépôt $DEPOT_GIT illisible"; return 1; fi
  n_avant=$(git -C "$w" rev-list --count HEAD)
  if [ -n "$j" ]; then mkdir -p "$w/documents"; install -m 644 "$j" "$w/documents/journal_de_bord.md"
  else attention "journal_de_bord.md absent de la clé : seul le dossier de la séance est versé"; fi
  mkdir -p "$w/resultats/seance8"
  # Droits forcés : les fichiers venus de la clé (FAT) arriveraient exécutables (100755).
  rsync -rt --delete --chmod=F644,D755 --exclude='/prive/' --exclude='*.bundle' --exclude='._*' --exclude='.DS_Store' \
    "$TRAVAIL/" "$w/resultats/seance8/" 2>> "$JOURNAL"
  git -C "$w" add -A -- resultats/seance8 2>> "$JOURNAL"
  [ -e "$w/documents/journal_de_bord.md" ] && git -C "$w" add -- documents/journal_de_bord.md 2>> "$JOURNAL"
  x=$(git -C "$w" ls-files -s -- resultats/seance8 documents/journal_de_bord.md | awk '$1 != "100644" { print $4 }' | head -n 3 | tr '\n' ' ')
  if [ -n "$x" ]; then rm -rf "$tmp"; echec "fichiers pas en 644 : $x"; conseil "photo de l'écran"; return 1; fi
  if git -C "$w" diff --cached --quiet; then
    info "Rien de nouveau pour le dépôt."
  elif ! git -C "$w" -c user.name="$GIT_NOM" -c user.email="$GIT_COURRIEL" commit -q \
         -m "Séance 8 : journal de bord et résultats de la séance" \
         -m "Versés sur le maître le $(date '+%d/%m/%Y à %H:%M') par seance8.sh, depuis ~/seance8 et la clé USB « sarra »." 2>> "$JOURNAL" \
       || ! git -C "$w" push -q origin HEAD:main 2>> "$JOURNAL"; then
    rm -rf "$tmp"; echec "commit ou envoi vers $DEPOT_GIT impossible"; conseil "photo de l'écran"; return 1
  fi
  rm -rf "$tmp"
  n_apres=$(git -C "$DEPOT_GIT" rev-list --count main)
  if ! git -C "$DEPOT_GIT" fsck --no-progress > "$TRAVAIL/git/fsck_etape7.txt" 2>&1; then echec "git fsck signale un problème"; return 1; fi
  git -C "$DEPOT_GIT" bundle create "$TRAVAIL/git/cluster-calcul-essai_maitre.bundle" --all > /dev/null 2>> "$JOURNAL"
  ok "dépôt : $n_apres commits, dont $(pl $(( n_apres - n_avant )) nouveau nouveaux) ; dernier : $(git -C "$DEPOT_GIT" log -1 --format='%h %s' main)"
  info "Fichier pour GitHub : resultats_seance8/git/cluster-calcul-essai_maitre.bundle (sur la clé)."
}

etape7() {
  titre "Étape 7 — Bilan, commit Git sur le maître, copie sur la clé USB"
  local n dest="$KIT/resultats_seance8" n1 n2 g=0
  for n in $NOEUDS; do
    mkdir -p "$TRAVAIL/noeuds/$n"
    scp -q "${SSH_OPTS[@]}" "$EQUIPE@$n:$D_NOEUD/*.txt" "$TRAVAIL/noeuds/$n/" 2> /dev/null
    ssh_l "$n" "$EQUIPE" "getent passwd | awk -F: '\$3 >= 1000 && \$3 < 60000 { print \$1, \$3, \$6 }'; grep -A3 'cluster ESSAI' /etc/fstab; findmnt -n -o TARGET,SOURCE,FSTYPE -t nfs,nfs4" \
      > "$TRAVAIL/noeuds/$n/etat_final.txt" 2> /dev/null
  done
  cp "$KIT/seance8.sh" "$TRAVAIL/" 2> /dev/null
  bilan > "$TRAVAIL/bilan_seance8.txt"
  cat "$TRAVAIL/bilan_seance8.txt"
  echo
  RES=""
  commit_git && g=1
  if ! mkdir -p "$dest" 2> /dev/null || ! touch "$dest/.essai" 2> /dev/null; then
    echec "impossible d'écrire sur la clé"; conseil "clé protégée ou pleine ? les résultats restent dans ~/seance8"
    etat 7 "échec"; return
  fi
  rm -f "$dest/.essai"
  rsync -rt --exclude='/prive/' "$TRAVAIL/" "$dest/" 2>> "$JOURNAL"
  sync
  n1=$(find "$TRAVAIL" -type f ! -path "$TRAVAIL/prive/*" | wc -l); n2=$(find "$dest" -type f | wc -l)
  if [ "$n2" -ge "$n1" ]; then
    ok "$n1 fichiers copiés sur la clé, dossier resultats_seance8"
    if [ "$g" = 1 ]; then etat 7 "fait"; else etat 7 "copié, commit à refaire"; fi
  else
    echec "copie incomplète ($n2 fichiers sur $n1)"; conseil "copier le dossier ~/seance8 à la main"; etat 7 "échec"
  fi
}

# ---------------------------------------------------------------- étape 8
etape8() {
  titre "Arrêter les quatre nœuds (toujours avant le maître)"
  local r n i reste=""
  read -r -p "  Arrêter noeud01 à noeud04 maintenant ? (o/n) " r || return
  [ "$r" = o ] || [ "$r" = O ] || return
  for n in $NOEUDS; do
    if ! repond "$n" && ! cle_ok "$n" "$EQUIPE"; then info "$n : déjà arrêté ou injoignable"; continue; fi
    demande "$n : mot de passe de $EQUIPE (le même que sur le maître) :"
    ssh -q -t "${SSH_OPTS[@]}" -o ServerAliveInterval=2 -o ServerAliveCountMax=3 -l "$EQUIPE" "$n" 'sudo poweroff' 2> /dev/null
  done
  info "Vérification de l'arrêt (jusqu'à 60 secondes)..."
  for i in $(seq 12); do
    sleep 5; reste=""
    for n in $NOEUDS; do repond "$n" && reste="$reste $n"; done
    [ -z "$reste" ] && break
  done
  for n in $NOEUDS; do
    if [[ " $reste " == *" $n "* ]]; then echec "$n répond encore"; conseil "l'arrêter sur place : sudo poweroff"
    else ok "$n arrêté"; fi
  done
  [ -d "$KIT/resultats_seance8" ] && cp "$JOURNAL" "$KIT/resultats_seance8/" 2> /dev/null && sync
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
  RES=""
}

menu() {
  local i choix
  while true; do
    clear
    printf '%sCluster ESSAI - séance 8 - maître - %s%s\n' "$GRAS" "$(date '+%d/%m/%Y %H:%M:%S')" "$FIN"
    printf '%sPersonne ne doit ouvrir de session sur l'"'"'écran d'"'"'un nœud pendant le script.%s\n\n' "$JAUNE" "$FIN"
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
if [ "$(id -u)" = 0 ]; then echo "Lancer sans sudo :  bash seance8.sh"; exit 1; fi
if [ "$(hostname)" != maitre ]; then echo "Ce script se lance sur le maître (ce poste s'appelle $(hostname))."; exit 1; fi
if [ "$(id -un)" != "$EQUIPE" ]; then echo "Ce script se lance avec le compte $EQUIPE (session ouverte : $(id -un))."; exit 1; fi
mkdir -p "$TRAVAIL/etat" "$TRAVAIL/noeuds" "$TRAVAIL/comptes" "$TRAVAIL/nfs" "$TRAVAIL/munge" "$TRAVAIL/slurm" "$TRAVAIL/reseau" "$TRAVAIL/git"
mkdir -p "$TRAVAIL/prive" && chmod 700 "$TRAVAIL/prive"
ecrire_fichiers
note "Lancement : $VERSION, depuis $KIT"
trap 'printf "\n  (interrompu)\n"' INT

if [ $# -gt 0 ]; then
  lancer "$1" || { echo "Étape inconnue : $1 (de 1 à 9)"; exit 1; }
else
  menu
fi
