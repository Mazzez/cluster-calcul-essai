#!/bin/bash
# =====================================================================
#  seance6.sh - Cluster de calcul de l'ESSAI, seance 6 (lundi 23 novembre 2026)
#
#  A lancer sur le MAITRE, dans un terminal du bureau, avec le compte habituel,
#  depuis la cle USB qui porte le dossier kit_depot :
#      bash seance6.sh        menu des etapes
#      bash seance6.sh 3      une seule etape (ici la 3)
#
#  Chaque etape verifie son resultat et affiche REUSSI ou ECHEC.
#  Une etape peut etre relancee sans risque : ce qui est deja fait est saute.
#  Les installations continuent seules, meme si l'on revient au menu.
#  Resultats : dossier ~/seance6 du maitre, copie sur la cle USB a l'etape 7.
# =====================================================================

if [ -z "${BASH_VERSION:-}" ]; then echo "Lancer avec : bash seance6.sh"; exit 1; fi
set -u

VERSION="seance6.sh, version du 22 novembre 2026"
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TRAVAIL="$HOME/seance6"
JOURNAL="$TRAVAIL/journal_seance6.txt"
NOEUDS="noeud01 noeud02 noeud03 noeud04"
declare -A IP=([maitre]=172.20.0.1 [noeud01]=172.20.0.11 [noeud02]=172.20.0.12 [noeud03]=172.20.0.13 [noeud04]=172.20.0.14)
declare -A COMPTE=([noeud01]=amara [noeud02]=touati [noeud03]=maalla [noeud04]=bhouri)
declare -A NOMS=(
  [1]="Maître : heure, dépôt local, chrony"
  [2]="Nœuds : copie du dépôt, installation"
  [3]="Maître : installation des logiciels"
  [4]="Logiciels des cinq postes"
  [5]="Heure commune (chrony)"
  [6]="Débit du réseau (iperf3)"
  [7]="Bilan et copie sur la clé USB"
)
SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=5)

# Logiciels à installer : les listes qui ont servi à calculer le dépôt local (kit du 22 novembre)
P_COMMUNS="chrony munge slurm-client rsync iperf3 stress-ng lm-sensors smartmontools r-base-core r-recommended r-cran-foreach r-cran-doparallel r-cran-future r-cran-future.apply python3-numpy python3-scipy python3-pandas python3-sklearn python3-joblib jags r-cran-rjags python3-dask python3-distributed octave"
P_MAITRE="nfs-kernel-server slurmctld ansible git parallel jupyter-notebook r-cran-irkernel jupyter-client jupyter-nbconvert"
P_NOEUDS="nfs-common slurmd"
FICHIERS_NOEUD=(racine.sh etat.sh verifier.sh paquets.conf depot.sources chrony_noeud.sources SHA256SUMS.maitre)

VERT=$'\033[32m'; ROUGE=$'\033[31m'; JAUNE=$'\033[33m'; GRAS=$'\033[1m'; FIN=$'\033[0m'

# ---------------------------------------------------------------- affichage
note()    { echo "$(date +%T) $*" >> "$JOURNAL"; }
titre()   { printf '\n%s%s%s\n' "$GRAS" "$*" "$FIN"; note "===== $*"; }
info()    { printf '  %s\n' "$*"; note "        $*"; }
ok()      { printf '  %sRÉUSSI%s  %s\n' "$VERT" "$FIN" "$*"; note "REUSSI  $*"; }
echec()   { printf '  %sÉCHEC%s   %s\n' "$ROUGE" "$FIN" "$*"; note "ECHEC   $*"; }
conseil() { printf '          %s-> %s%s\n' "$JAUNE" "$*" "$FIN"; note "        -> $*"; }
demande() { printf '\n  %s%s%s  (clavier du maître : %s)\n' "$GRAS" "$*" "$FIN" "$(clavier)"; note "        $*"; }
clavier() { local d; d=$(setxkbmap -query 2>/dev/null | awk '/^layout/ { print $2 }'); echo "${d:-?}"; }
etat()    { printf '%s\n' "$2" > "$TRAVAIL/etat/etape$1"; }
lire_etat() { if [ -s "$TRAVAIL/etat/etape$1" ]; then cat "$TRAVAIL/etat/etape$1"; else echo "à faire"; fi; }
pad()     { local s="$1" n="$2"; printf '%s%*s' "$s" $(( n > ${#s} ? n - ${#s} : 0 )) ''; }
pause()   { echo; read -r -p "  Photo de l'écran si besoin, puis Entrée pour revenir au menu... " _ || true; }
virgule() { echo "${1//./,}"; }

# ---------------------------------------------------------------- contrôles
repond() { ping -c 1 -W 2 -q "$1" > /dev/null 2>&1; }
allume() { repond "$1" || cle_ok "$1"; }
sudo_maitre() {  # demande le mot de passe du maître seulement s'il n'est plus en mémoire
  sudo -n true 2> /dev/null && return 0
  demande "Mot de passe de $(id -un) (le compte du maître) :"
  sudo -v
}
cle_ok() { ssh -n "${SSH_OPTS[@]}" "$1" true > /dev/null 2>&1; }

ecrire() {  # $1 = fichier ; contenu lu sur l'entrée standard ; remplacé seulement s'il change
  local t; t=$(mktemp "$1.XXXXXX")
  cat > "$t"; chmod 644 "$t"
  if cmp -s "$t" "$1"; then rm -f "$t"; else mv -f "$t" "$1"; fi
}

trouver_depot() {  # dossier depot de la clé USB : à côté du script, ou sur une clé branchée
  local c
  for c in "$KIT/kit_depot/depot" "$KIT/depot" "$KIT/../kit_depot/depot" /media/"$(id -un)"/*/kit_depot/depot; do
    if [ -s "$c/SHA256SUMS" ] && [ -s "$c/Packages" ]; then (cd "$c" && pwd); return 0; fi
  done
  return 1
}

# État de l'installation d'un poste, en une ligne (script etat.sh) :
#   pas_lancee | en_cours POURCENT ETAPE | fini CODE DEBUT FIN MESSAGE | interrompue ETAPE | injoignable
etat_installation() {
  if [ "$1" = maitre ]; then bash "$TRAVAIL/etat.sh"; return; fi
  ssh -n "${SSH_OPTS[@]}" "$1" 'bash seance6/etat.sh 2> /dev/null || echo pas_lancee' 2> /dev/null || echo injoignable
}
court() {  # forme courte d'un état, pour le suivi
  case "$1" in
    "fini 0"*) echo "fini" ;;  fini*) echo "ÉCHEC" ;;  en_cours*) echo "$(echo "$1" | cut -d' ' -f2) %" ;;
    pas_lancee*) echo "—" ;;  interrompue*) echo "arrêtée" ;;  *) echo "absent" ;;
  esac
}
duree() {  # $1 $2 = heures HH:MM:SS ; affiche la durée
  awk -v a="$1" -v b="$2" 'BEGIN { split(a, x, ":"); split(b, y, ":");
    d = (y[1] * 3600 + y[2] * 60 + y[3]) - (x[1] * 3600 + x[2] * 60 + x[3]); if (d < 0) d += 86400;
    printf "%d min %02d s", d / 60, d % 60 }'
}
champ() { awk -F= -v k="$2" '$1 == k { v = substr($0, length(k) + 2) } END { print v }' "$1" 2> /dev/null; }
resume_installation() {  # $1 = fichier etat_installation.txt
  local f=$1 a b
  a=$(champ "$f" paquets_avant); b=$(champ "$f" paquets_apres)
  printf '%s à %s (%s) ; %s paquets ajoutés, %s au total' "$(champ "$f" debut)" "$(champ "$f" fin)" \
    "$(duree "$(champ "$f" debut)" "$(champ "$f" fin)")" "$(( ${b:-0} - ${a:-0} ))" "${b:-?}"
}

# Suivi des installations : une ligne toutes les 20 secondes, jusqu'à la fin, ou Entrée.
suivi() {  # $1 = maitre (attendre le maître) ou noeuds (attendre les nœuds)
  local p e ligne attendre
  while :; do
    ligne=""; attendre=0
    for p in maitre $NOEUDS; do
      e=$(etat_installation "$p")
      ligne="$ligne  $p $(pad "$(court "$e")" 6)"
      case "$1:$p:$e" in maitre:maitre:en_cours*|noeuds:noeud*:en_cours*) attendre=1 ;; esac
    done
    printf '  %s%s\n' "$(date +%H:%M:%S)" "$ligne"; note "        suivi :$ligne"
    [ "$attendre" = 0 ] && break
    read -r -t 20 _ && { info "Retour au menu : les installations continuent."; break; }
  done
}

# Écart de l'horloge d'un nœud sur celle du maître, en secondes (connexion SSH déjà ouverte)
ecart_horloge() {
  local s="$TRAVAIL/heure/ssh-$1" t0 r t1
  ssh -fN -M -S "$s" "${SSH_OPTS[@]}" "$1" 2> /dev/null || return 1
  t0=$(date +%s%N); r=$(ssh -n -S "$s" "$1" 'date +%s%N' 2> /dev/null); t1=$(date +%s%N)
  ssh -S "$s" -O exit "$1" > /dev/null 2>&1
  [[ "$r" =~ ^[0-9]+$ ]] || return 1
  awk -v d="$(( r - (t0 + t1) / 2 ))" -v e="$(( (t1 - t0) / 2 ))" 'BEGIN { printf "%+.3f %.3f\n", d / 1e9, e / 1e9 }'
}
mesurer_ecarts() {  # $1 = avant | apres
  local n r
  for n in $NOEUDS; do
    [ "$1" = avant ] && [ -s "$TRAVAIL/heure/ecart_avant_$n" ] && continue
    r=$(ecart_horloge "$n") && echo "$r" > "$TRAVAIL/heure/ecart_$1_$n"
  done
}

# ---------------------------------------------------------------- fichiers préparés
ecrire_fichiers() {
  ecrire "$TRAVAIL/paquets.conf" << EOF
# Listes de paquets du dépôt local (séance 6)
P_COMMUNS="$P_COMMUNS"
P_MAITRE="$P_MAITRE"
P_NOEUDS="$P_NOEUDS"
EOF

  ecrire "$TRAVAIL/depot.sources" << 'EOF'
# Dépôt local du cluster (séance 6) : paquets Debian 13.8 copiés depuis la clé USB
Types: deb
URIs: file:/srv/depot
Suites: ./
Trusted: yes
Check-Date: no
EOF

  ecrire "$TRAVAIL/chrony_maitre.conf" << 'EOF'
# Cluster ESSAI (seance 6) : le maitre donne l'heure aux noeuds, sans source exterieure
local stratum 10
allow 172.20.0.0/24
EOF

  ecrire "$TRAVAIL/chrony_noeud.sources" << 'EOF'
# Cluster ESSAI (seance 6) : heure prise sur le maitre (172.20.0.1)
server 172.20.0.1 iburst minpoll 4 maxpoll 6
EOF

  # Exécuté par sudo, sur le maître et sur les nœuds.
  ecrire "$TRAVAIL/racine.sh" << 'EOF'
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
EOF

  # État de l'installation, sans droits d'administration (une ligne).
  ecrire "$TRAVAIL/etat.sh" << 'EOF'
#!/bin/bash
# seance 6 - etat de l'installation de ce poste, en une ligne
D="$(cd "$(dirname "$0")" && pwd)"; E="$D/etat_installation.txt"
if [ ! -s "$E" ]; then echo "pas_lancee"; exit 0; fi
p=$(awk -F= '$1 == "pid" { p = $2 } END { print p }' "$E")
vivant=0
if [ -n "$p" ] && [ -r "/proc/$p/cmdline" ] && tr '\0' ' ' < "/proc/$p/cmdline" | grep -q racine.sh; then vivant=1; fi
pc=$(awk -F: '$1 == "pmstatus" { p = $3 } END { printf "%d", p }' "$D/apt_statut.txt" 2> /dev/null)
awk -F= -v vivant="$vivant" -v pc="${pc:-0}" '
  { k = $1; v[k] = substr($0, length(k) + 2) }
  END {
    if ("code" in v) printf "fini %s %s %s %s\n", v["code"], v["debut"], v["fin"], v["message"]
    else if (vivant) printf "en_cours %s %s\n", pc, v["etape"]
    else printf "interrompue %s\n", v["etape"]
  }' "$E"
EOF

  # Vérification des logiciels, sans droits d'administration : une ligne par contrôle.
  ecrire "$TRAVAIL/verifier.sh" << 'EOF'
#!/bin/bash
# seance 6 - verification des logiciels de ce poste : nom <tab> OK ou ECHEC <tab> detail
D="$(cd "$(dirname "$0")" && pwd)"; . "$D/paquets.conf"
ROLE=${1:-noeud}
export LC_ALL=C.UTF-8 PATH="$PATH:/usr/sbin:/sbin"
T="timeout 120"
res() { if [ "$1" = 0 ] && [ -n "$3" ]; then printf '%s\tOK\t%s\n' "$2" "$3"; else printf '%s\tECHEC\t%s\n' "$2" "${3:-absent ou en erreur}"; fi; }
if [ "$ROLE" = maitre ]; then PAQ="$P_COMMUNS $P_MAITRE"; else PAQ="$P_COMMUNS $P_NOEUDS"; fi
total=$(echo $PAQ | wc -w)
manque=$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' $PAQ 2>&1 | awk '$1 != "ii" { print $NF }' | tr '\n' ' ')
if [ -z "$manque" ]; then res 0 paquets "$total sur $total"; else res 1 paquets "manquent : $manque"; fi
v=$($T Rscript -e 'suppressMessages({library(foreach); library(doParallel); library(future.apply); library(rjags)}); cl <- parallel::makeCluster(2); registerDoParallel(cl); x <- foreach(i = 1:8, .combine = c) %dopar% sqrt(i); parallel::stopCluster(cl); stopifnot(length(x) == 8); cat(R.version$major, R.version$minor, sep = ".")' 2> /dev/null)
res $? R "$v"
v=$($T python3 -c 'import sys, numpy, scipy, pandas, sklearn, joblib, dask, distributed; import dask.array as da; assert int(da.ones(1000, chunks=100).sum().compute(scheduler="threads")) == 1000; print(sys.version.split()[0])' 2> /dev/null)
res $? Python "$v"
v=$($T python3 -c 'import sklearn, dask; print("scikit-learn", sklearn.__version__, "- Dask", dask.__version__)' 2> /dev/null)
res $? "Bibliothèques Python" "$v"
v=$(echo exit | $T jags 2>&1 | grep -o 'JAGS [0-9][0-9.]*' | head -n 1 | cut -d' ' -f2); res $? JAGS "$v"
v=$($T octave-cli -q -W --eval 'disp(version())' 2> /dev/null | tail -n 1); res $? Octave "$v"
v=$(dpkg-query -W -f='${Version}' slurm-client 2> /dev/null); command -v sinfo > /dev/null; res $? Slurm "${v%%-*}"
v=$($T munge --version 2>&1 | grep -o 'munge-[0-9.]*' | head -n 1); [ -n "$v" ]; res $? MUNGE "$v, service $(systemctl is-active munge 2> /dev/null)"
v=$($T chronyc -v 2> /dev/null | grep -o 'version [0-9.]*' | head -n 1); [ -n "$v" ]; res $? chrony "$v, service $(systemctl is-active chrony 2> /dev/null)"
v=$($T iperf3 --version 2> /dev/null | head -n 1 | cut -d' ' -f1,2); res $? iperf3 "$v"
v=$($T stress-ng --version 2> /dev/null | grep -o 'version [0-9.]*' | head -n 1); res $? stress-ng "$v"
v=$($T sensors -v 2> /dev/null | grep -o 'version [0-9.]*' | head -n 1); res $? lm-sensors "$v"
v=$($T smartctl --version 2> /dev/null | head -n 1 | cut -d' ' -f1,2); res $? smartmontools "$v"
v=$($T rsync --version 2> /dev/null | head -n 1 | grep -o 'version [0-9.]*' | head -n 1); res $? rsync "$v"
if [ "$ROLE" = maitre ]; then
  v=$($T slurmctld -V 2> /dev/null); res $? slurmctld "$v"
  v=$(dpkg-query -W -f='${Version}' nfs-kernel-server 2> /dev/null); [ -x /usr/sbin/exportfs ]; res $? "Serveur NFS" "$v"
  v=$($T ansible --version 2> /dev/null | head -n 1); res $? Ansible "$v"
  v=$($T git --version 2> /dev/null); res $? Git "$v"
  v=$($T parallel --version 2> /dev/null | head -n 1); res $? "GNU Parallel" "$v"
  v=$($T jupyter notebook --version 2> /dev/null | tail -n 1); res $? "Jupyter Notebook" "$v"
  k=$($T jupyter kernelspec list 2> /dev/null | awk 'NR > 1 { printf "%s%s", s, $1; s = " " }')
  [[ " $k " == *" python3 "* && " $k " == *" ir "* ]]; res $? "Noyaux Jupyter" "$k"
else
  v=$($T slurmd -V 2> /dev/null); res $? slurmd "$v"
  v=$($T mount.nfs -V 2>&1 | grep -o 'nfs-utils [0-9.]*' | head -n 1); res $? "Client NFS" "$v"
fi
EOF
}

# ---------------------------------------------------------------- étape 1
heure_maitre() {  # compare l'heure du maître avec un téléphone, et la règle si besoin
  local r h d cible
  printf '\n  Heure du maître : %s%s%s\n' "$GRAS" "$(date +%T)" "$FIN"
  read -r -p "  Avec un téléphone : l'écart dépasse-t-il 5 secondes ? (o/n, Entrée = n) " r || return 0
  if [ "$r" != o ] && [ "$r" != O ]; then note "        heure du maître jugée juste à 5 s près"; return 0; fi
  sudo_maitre || { echec "mot de passe refusé"; return 1; }
  echo "  Taper l'heure du téléphone avec 20 secondes d'avance (HH:MM:SS),"
  read -r -p "  puis Entrée au moment exact où le téléphone l'affiche : " h || return 1
  if ! [[ "$h" =~ ^([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$ ]]; then
    echec "« $h » : l'heure doit s'écrire HH:MM:SS, par exemple 13:42:20"; return 1
  fi
  cible="$(date +%F) $h"; d=$(( $(date -d "$cible" +%s) - $(date +%s) ))
  if [ "${d#-}" -gt 600 ]; then echec "écart de $d s, plus de 10 minutes : saisie probablement fausse"; return 1; fi
  if sudo timedatectl set-time "$cible" 2> /dev/null || sudo date -s "$cible" > /dev/null; then
    ok "heure du maître réglée : $(date +%T), soit $d s de correction"
    echo "$d" > "$TRAVAIL/heure/correction_maitre"
  else
    echec "heure non réglée"; return 1
  fi
}

serveur_temps_ok() {  # le maître sert l'heure (référence locale, strate 10) ; attend jusqu'à 10 s
  local i
  for i in 1 2 3 4 5 6 7 8 9 10; do
    LC_ALL=C chronyc -n tracking 2> /dev/null | grep -Eq '^Stratum +: 10$' && return 0
    sleep 1
  done
  return 1
}

etape1() {
  titre "Étape 1 — Maître : heure, dépôt local et chrony"
  if ! heure_maitre; then conseil "relancer l'étape 1"; etat 1 "échec"; return; fi
  local src n r
  if ! src=$(trouver_depot); then
    echec "dossier kit_depot/depot introuvable"
    conseil "brancher la clé « sarra », puis lancer le script depuis la clé, à côté du dossier kit_depot"
    etat 1 "échec"; return
  fi
  n=$(grep -c '\.deb$' "$src/SHA256SUMS")
  info "Dépôt trouvé sur la clé : $src ($n paquets)"
  if ! sudo_maitre; then
    echec "mot de passe refusé"; conseil "relancer l'étape 1 ; si le mot de passe est sûr : choix 9 (autre clavier), puis étape 1"
    etat 1 "échec"; return
  fi
  sudo bash "$TRAVAIL/racine.sh" depot "$src"; r=$?
  case "$r" in
    0) ok "dépôt dans /srv/depot : $n paquets vérifiés, déclaré à apt" ;;
    2) echec "$(grep -c 'FAILED' "$TRAVAIL/verif_depot.txt" 2> /dev/null) fichier(s) abîmé(s) ou absent(s) sur la clé (liste : seance6/verif_depot.txt)"
       conseil "sur le Mac : relancer  sh telecharger_depot.sh  dans kit_depot, puis l'étape 1"
       etat 1 "échec"; return ;;
    3|4) echec "apt ne lit pas le dépôt (voir seance6/apt_update.txt)"; conseil "photo de l'écran, puis relancer l'étape 1"
       etat 1 "échec"; return ;;
    *) echec "copie de la clé vers /srv/depot impossible"; conseil "clé bien branchée ? relancer l'étape 1"
       etat 1 "échec"; return ;;
  esac
  info "chrony : installation sur le maître et réglage en serveur de temps..."
  # shellcheck disable=SC2024  # le compte-rendu est écrit par le compte du maître, c'est voulu
  if sudo bash "$TRAVAIL/racine.sh" chrony-maitre > "$TRAVAIL/chrony_maitre.txt" 2>&1 && serveur_temps_ok; then
    ok "chrony actif : le maître donne l'heure au réseau 172.20.0.0/24"
    etat 1 "fait"
  else
    echec "chrony n'est pas actif sur le maître (voir seance6/chrony_maitre.txt)"; conseil "relancer l'étape 1"
    etat 1 "échec"
  fi
}

# ---------------------------------------------------------------- étape 2
copier_vers_noeuds() {  # fichiers de la séance et dépôt ; remplit PRETS avec les nœuds prêts
  PRETS=""
  local n i t0 code pids=() noms=()
  cp /srv/depot/SHA256SUMS "$TRAVAIL/SHA256SUMS.maitre"
  for n in "$@"; do
    if ! ssh -n "${SSH_OPTS[@]}" "$n" 'mkdir -p seance6' \
       || ! (cd "$TRAVAIL" && scp -q "${SSH_OPTS[@]}" "${FICHIERS_NOEUD[@]}" "$n:seance6/"); then
      echec "$n : copie des fichiers de la séance impossible"; conseil "relancer l'étape 2"; continue
    fi
    if ssh -n "${SSH_OPTS[@]}" "$n" 'cmp -s /srv/depot/SHA256SUMS seance6/SHA256SUMS.maitre && cd /srv/depot && sha256sum -c --quiet SHA256SUMS' > /dev/null 2>&1; then
      info "$n : dépôt déjà présent dans /srv/depot"; PRETS="$PRETS $n"; continue
    fi
    if ssh -n "${SSH_OPTS[@]}" "$n" 'cmp -s seance6/depot/SHA256SUMS seance6/SHA256SUMS.maitre && cd seance6/depot && sha256sum -c --quiet SHA256SUMS' > /dev/null 2>&1; then
      info "$n : dépôt déjà copié et vérifié"; PRETS="$PRETS $n"; continue
    fi
    ssh -n "${SSH_OPTS[@]}" "$n" 'rm -rf seance6/depot'
    ( scp -q -r "${SSH_OPTS[@]}" /srv/depot "$n:seance6/" > "$TRAVAIL/copie/copie_$n.txt" 2>&1
      echo $? > "$TRAVAIL/copie/code_$n" ) &
    pids+=($!); noms+=("$n")
  done
  [ ${#pids[@]} -eq 0 ] && return
  t0=$(date +%s)
  info "Copie du dépôt ($(du -sm /srv/depot | cut -f1) Mo) vers ${#pids[@]} nœud(s) en même temps, environ $(( 30 * ${#pids[@]} )) secondes..."
  while :; do
    code=0; for i in "${pids[@]}"; do kill -0 "$i" 2> /dev/null && code=1; done
    [ "$code" = 0 ] && break
    sleep 5; [ $(( ($(date +%s) - t0) % 30 )) -lt 5 ] && info "... copie en cours depuis $(( $(date +%s) - t0 )) s"
  done
  wait
  info "Copie terminée en $(( $(date +%s) - t0 )) s ; vérification des empreintes sur chaque nœud..."
  for n in "${noms[@]}"; do
    code=$(cat "$TRAVAIL/copie/code_$n" 2> /dev/null)
    if [ "$code" = 0 ] && ssh -n "${SSH_OPTS[@]}" "$n" 'cd seance6/depot && sha256sum -c --quiet SHA256SUMS' > "$TRAVAIL/copie/verif_$n.txt" 2>&1; then
      ok "$n : dépôt copié, empreintes vérifiées"; PRETS="$PRETS $n"
    else
      echec "$n : copie du dépôt incomplète ou abîmée (voir seance6/copie/)"; conseil "relancer l'étape 2"
    fi
  done
}

etape2() {
  titre "Étape 2 — Nœuds : copie du dépôt et installation"
  if [ ! -s /srv/depot/SHA256SUMS ] || [ ! -s /etc/apt/sources.list.d/depot.sources ]; then
    echec "le dépôt n'est pas encore sur le maître"; conseil "faire d'abord l'étape 1"; etat 2 "échec"; return
  fi
  local n e a_copier="" pris=0
  mesurer_ecarts avant
  for n in $NOEUDS; do
    if ! cle_ok "$n"; then echec "$n : pas de réponse par SSH"; conseil "allumé ? câble branché au switch ? puis relancer l'étape 2"; continue; fi
    e=$(etat_installation "$n")
    case "$e" in
      "fini 0"*) ok "$n : déjà installé"; pris=$((pris + 1)); continue ;;
      en_cours*) ok "$n : installation déjà en cours ($(court "$e"))"; pris=$((pris + 1)); continue ;;
    esac
    a_copier="$a_copier $n"
  done
  PRETS=""
  # shellcheck disable=SC2086
  [ -n "$a_copier" ] && copier_vers_noeuds $a_copier
  for n in $PRETS; do
    demande "$n : mot de passe de ${COMPTE[$n]} pour sudo (celui qu'on tape sur $n) :"
    ssh -q -t "${SSH_OPTS[@]}" "$n" 'sudo bash seance6/racine.sh lancer noeud'
    e=$(etat_installation "$n")
    case "$e" in
      en_cours*|"fini 0"*) ok "$n : installation lancée"; pris=$((pris + 1)) ;;
      *) echec "$n : installation non lancée"
         conseil "mot de passe refusé ? relancer l'étape 2 ; s'il marche sur $n lui-même : choix 9, puis étape 2" ;;
    esac
  done
  if [ "$pris" = 4 ]; then
    etat 2 "fait"; info "Les nœuds installent seuls, environ 10 minutes. Passer à l'étape 3."
  else
    etat 2 "$pris nœuds sur 4"
  fi
}

# ---------------------------------------------------------------- étape 3
etape3() {
  titre "Étape 3 — Maître : installation des logiciels"
  if [ ! -s /etc/apt/sources.list.d/depot.sources ]; then
    echec "le dépôt n'est pas encore déclaré sur le maître"; conseil "faire d'abord l'étape 1"; etat 3 "échec"; return
  fi
  local e; e=$(etat_installation maitre)
  case "$e" in
    "fini 0"*) ;;
    en_cours*) info "Installation déjà en cours sur le maître." ;;
    *) if ! sudo_maitre; then
         echec "mot de passe refusé"; conseil "relancer l'étape 3 ; si le mot de passe est sûr : choix 9, puis étape 3"
         etat 3 "échec"; return
       fi
       sudo bash "$TRAVAIL/racine.sh" lancer maitre ;;
  esac
  info "Avancement des cinq postes, une ligne toutes les 20 s (Entrée : retour au menu, l'installation continue) :"
  suivi maitre
  e=$(etat_installation maitre)
  case "$e" in
    "fini 0"*) ok "maître : $(resume_installation "$TRAVAIL/etat_installation.txt")"; etat 3 "fait" ;;
    fini*) echec "maître : $(echo "$e" | cut -d' ' -f5-)"; conseil "photo de l'écran ; relancer l'étape 3"; etat 3 "échec" ;;
    en_cours*) info "L'installation du maître continue : relancer l'étape 3 pour la suivre."; etat 3 "en cours" ;;
    *) echec "maître : installation non lancée ($e)"; conseil "relancer l'étape 3"; etat 3 "échec" ;;
  esac
}

# ---------------------------------------------------------------- étape 4
recuperer_noeuds() {  # copie sur le maître les relevés de la séance restés sur chaque nœud
  local n
  for n in $NOEUDS; do
    mkdir -p "$TRAVAIL/noeuds/$n"
    scp -q "${SSH_OPTS[@]}" "$n:seance6/*.txt" "$n:seance6/*.log" "$n:seance6/*.tsv" "$TRAVAIL/noeuds/$n/" 2> /dev/null
  done
}

afficher_verif() {  # $1 = poste ; résumé de son fichier de vérification
  local f="$TRAVAIL/logiciels/verif_$1.tsv" nb nok ko cles
  nb=$(grep -c . "$f" 2> /dev/null); nok=$(grep -c $'\tOK\t' "$f" 2> /dev/null)
  cles=$(awk -F'\t' '$1 == "R" || $1 == "Python" || $1 == "JAGS" || $1 == "Octave" || $1 == "Slurm" { printf "%s%s %s", s, $1, $3; s = " ; " }' "$f" )
  if [ "${nb:-0}" -gt 0 ] && [ "$nok" = "$nb" ]; then
    ok "$(pad "$1" 8) $nok contrôles sur $nb : $cles"; return 0
  fi
  ko=$(awk -F'\t' '$2 != "OK" { printf "%s%s", s, $1; s = ", " }' "$f" 2> /dev/null)
  echec "$(pad "$1" 8) ${nok:-0} contrôles sur ${nb:-0} ; en échec : ${ko:-tout}"; conseil "détail : seance6/logiciels/verif_$1.tsv"
  return 1
}

etape4() {
  titre "Étape 4 — Logiciels des cinq postes"
  local n e attendre=0 prets="" bons=0 pids=()
  for n in $NOEUDS; do case "$(etat_installation "$n")" in en_cours*) attendre=1 ;; esac; done
  if [ "$attendre" = 1 ]; then
    info "Attente de la fin des installations des nœuds (Entrée : retour au menu) :"; suivi noeuds
  fi
  recuperer_noeuds
  for n in $NOEUDS; do
    e=$(etat_installation "$n")
    case "$e" in
      "fini 0"*) prets="$prets $n" ;;
      injoignable) echec "$n : pas de réponse par SSH"; conseil "allumé ? câble branché ? puis relancer l'étape 4" ;;
      fini*) echec "$n : installation en échec : $(echo "$e" | cut -d' ' -f5-)"; conseil "relancer l'étape 2 (seul $n sera repris)" ;;
      *) echec "$n : installation pas terminée ($(court "$e"))"; conseil "étape 2 pour $n, ou attendre puis relancer l'étape 4" ;;
    esac
  done
  case "$(etat_installation maitre)" in
    "fini 0"*) prets="maitre $prets" ;;
    *) echec "maitre : installation pas terminée"; conseil "étape 3" ;;
  esac
  [ -z "$prets" ] && { etat 4 "échec"; return; }
  info "Contrôle des logiciels sur chaque poste, en même temps (environ 30 secondes)..."
  for n in $prets; do
    if [ "$n" = maitre ]; then
      bash "$TRAVAIL/verifier.sh" maitre > "$TRAVAIL/logiciels/verif_maitre.tsv" 2>&1 &
    else
      ssh -n "${SSH_OPTS[@]}" "$n" 'bash seance6/verifier.sh noeud' > "$TRAVAIL/logiciels/verif_$n.tsv" 2>&1 &
    fi
    pids+=($!)
  done
  wait "${pids[@]}"
  for n in $prets; do afficher_verif "$n" && bons=$((bons + 1)); done
  if [ "$bons" = 5 ]; then etat 4 "fait"; else etat 4 "$bons postes sur 5"; fi
}

# ---------------------------------------------------------------- étape 5
synchro_noeud() {  # nœud synchronisé sur le maître ? affiche l'écart estimé par chrony, en ms
  ssh -n "${SSH_OPTS[@]}" "$1" 'LC_ALL=C chronyc -n tracking' 2> /dev/null | awk '
    /^Reference ID/ { ref = $0 }  /^Leap status/ { leap = $4 }
    /^System time/ { v = $4 * 1000; if ($6 == "slow") v = -v }
    END { if (ref ~ /\(172\.20\.0\.1\)/ && leap == "Normal") printf "%+.3f\n", v; else exit 1 }'
}

etape5() {
  titre "Étape 5 — Heure commune (chrony)"
  if ! command -v chronyc > /dev/null || ! serveur_temps_ok; then
    echec "le maître ne donne pas encore l'heure"; conseil "faire d'abord l'étape 1"; etat 5 "échec"; return
  fi
  ok "maître : serveur de temps actif (référence locale, strate 10)"
  local n r t0 reste bons=0
  rm -f "$TRAVAIL"/heure/synchro_*
  info "Synchronisation des nœuds sur le maître, 90 secondes au plus..."
  t0=$(date +%s)
  while :; do
    reste=""
    for n in $NOEUDS; do
      [ -s "$TRAVAIL/heure/synchro_$n" ] && continue
      if r=$(synchro_noeud "$n"); then echo "$r" > "$TRAVAIL/heure/synchro_$n"; else reste="$reste $n"; fi
    done
    [ -z "$reste" ] && break
    [ $(( $(date +%s) - t0 )) -ge 90 ] && break
    sleep 5
  done
  mesurer_ecarts apres
  for n in $NOEUDS; do
    local avant=""
    [ -s "$TRAVAIL/heure/ecart_avant_$n" ] && avant="avant : $(virgule "$(awk '{ printf "%+.2f", $1 }' "$TRAVAIL/heure/ecart_avant_$n")") s ; "
    if [ -s "$TRAVAIL/heure/synchro_$n" ]; then
      ok "$(pad "$n" 8) ${avant}synchronisé, écart restant $(virgule "$(cat "$TRAVAIL/heure/synchro_$n")") ms"
      bons=$((bons + 1))
    else
      echec "$(pad "$n" 8) ${avant}pas synchronisé sur le maître"
      conseil "chrony installé sur $n (étape 4) ? sinon étape 2 pour $n, puis étape 5"
    fi
  done
  if [ "$bons" = 4 ]; then etat 5 "fait"; else etat 5 "$bons nœuds sur 4"; fi
}

# ---------------------------------------------------------------- étape 6
SERVEURS=""
serveur_iperf() {  # $1 = port : un serveur iperf3 pour une seule mesure
  iperf3 -s -1 -p "$1" > "$TRAVAIL/reseau/serveur_$1.txt" 2>&1 &
  SERVEURS="$SERVEURS $!"
  local i; for i in $(seq 15); do ss -ltnH "sport = :$1" 2> /dev/null | grep -q . && return 0; sleep 0.2; done
  return 1
}
arreter_serveurs() { local p; for p in $SERVEURS; do kill "$p" 2> /dev/null; done; wait 2> /dev/null; SERVEURS=""; }
client_iperf() {  # $1 = nœud, $2 = port, $3 = vers | depuis (le maître), $4 = fichier JSON
  local r=""; [ "$3" = depuis ] && r="-R"
  ssh -n "${SSH_OPTS[@]}" "$1" "iperf3 -c ${IP[maitre]} -p $2 -t 10 -J $r" > "$4" 2> "$4.err"
}
debit() {  # fichier JSON du client -> « Mbit/s reçus  retransmissions »
  python3 -I - "$1" 2> /dev/null << 'EOF' || echo "? ?"
import json, sys
e = json.load(open(sys.argv[1]))["end"]
print("%.1f %d" % (e["sum_received"]["bits_per_second"] / 1e6, e["sum_sent"].get("retransmits", 0)))
EOF
}

etape6() {
  titre "Étape 6 — Débit du réseau (iperf3)"
  if ! command -v iperf3 > /dev/null; then echec "iperf3 absent du maître"; conseil "faire d'abord l'étape 3"; etat 6 "échec"; return; fi
  local n actifs="" k=0 v d port tot sous=0 R="$TRAVAIL/reseau"
  for n in $NOEUDS; do
    if ! cle_ok "$n"; then echec "$n : pas de réponse par SSH"; conseil "allumé ? câble branché au switch ?"; continue; fi
    if ! ssh -n "${SSH_OPTS[@]}" "$n" 'command -v iperf3' > /dev/null 2>&1; then
      echec "$n : iperf3 absent"; conseil "étapes 2 et 4 pour $n"; continue
    fi
    actifs="$actifs $n"; k=$((k + 1))
  done
  [ "$k" = 0 ] && { etat 6 "échec"; return; }
  info "Mesures de 10 s : chaque nœud seul, dans les deux sens, puis les nœuds ensemble (environ $(( 25 * k + 25 )) secondes)..."
  : > "$R/resume_iperf.txt"
  for n in $actifs; do
    for d in vers depuis; do
      serveur_iperf 5201; client_iperf "$n" 5201 "$d" "$R/iperf_seul_${d}_$n.json"; arreter_serveurs
      echo "seul $n $d $(debit "$R/iperf_seul_${d}_$n.json")" >> "$R/resume_iperf.txt"
    done
    info "$n : vers le maître $(virgule "$(awk -v n="$n" '$1 == "seul" && $2 == n && $3 == "vers" { print $4 }' "$R/resume_iperf.txt")") Mbit/s, depuis le maître $(virgule "$(awk -v n="$n" '$1 == "seul" && $2 == n && $3 == "depuis" { print $4 }' "$R/resume_iperf.txt")") Mbit/s"
  done
  for d in vers depuis; do
    port=5201; for n in $actifs; do serveur_iperf "$port"; port=$((port + 1)); done
    port=5201; v=()
    for n in $actifs; do client_iperf "$n" "$port" "$d" "$R/iperf_ensemble_${d}_$n.json" & v+=($!); port=$((port + 1)); done
    wait "${v[@]}"; arreter_serveurs
    for n in $actifs; do echo "ensemble $n $d $(debit "$R/iperf_ensemble_${d}_$n.json")" >> "$R/resume_iperf.txt"; done
  done
  echo; tableau_iperf | tee -a "$JOURNAL"
  sous=$(awk '$1 == "seul" && ($4 == "?" || $4 + 0 < 90) { k++ } END { print k + 0 }' "$R/resume_iperf.txt")
  tot=$(awk '$1 == "seul" { k++ } END { print k + 0 }' "$R/resume_iperf.txt")
  if [ "$sous" = 0 ]; then ok "débit entre deux postes : $tot mesures sur $tot à 90 Mbit/s ou plus (FC1)"
  else echec "$sous mesure(s) sur $tot sous 90 Mbit/s"; conseil "noter les valeurs ; câble ou port du switch à changer ?"; fi
  if [ "$k" = 4 ] && [ "$sous" = 0 ]; then etat 6 "fait"; else etat 6 "$k nœuds, $sous sous 90"; fi
}

tableau_iperf() {
  awk '
    { m = $4; if (m != "?") m = sprintf("%.1f", m); gsub(/\./, ",", m) }
    $1 == "seul" { s[$2, $3] = m; if (!($2 in vu)) { vu[$2] = 1; o[++n] = $2 } }
    $1 == "ensemble" { e[$3] = e[$3] sprintf("%s%s %s", (e[$3] == "" ? "" : " ; "), $2, m); if ($4 != "?") t[$3] += $4 }
    END {
      if (n == 0) { print "  pas encore mesuré (étape 6)"; exit }
      printf "  Débit iperf3, 10 s par mesure (FC1 : 90 Mbit/s ou plus entre deux postes)\n"
      printf "  %-9s %s\n", "", "nœud -> maître     maître -> nœud"
      for (i = 1; i <= n; i++) printf "  %-9s %-19s%s\n", o[i], s[o[i], "vers"] " Mbit/s", s[o[i], "depuis"] " Mbit/s"
      split("vers depuis", sens, " ")
      for (j = 1; j <= 2; j++) if (sens[j] in e) {
        tt = sprintf("%.1f", t[sens[j]]); gsub(/\./, ",", tt)
        printf "  %s : %s Mbit/s au total (%s)\n", (sens[j] == "vers" ? "Nœuds ensemble vers le maître" : "Maître vers les nœuds ensemble"), tt, e[sens[j]]
      }
    }' "$TRAVAIL/reseau/resume_iperf.txt" 2> /dev/null || echo "  pas encore mesuré (étape 6)"
}

# ---------------------------------------------------------------- étape 7
bilan() {
  local i p f
  echo "BILAN - séance 6 du cluster - $(date '+%d/%m/%Y %H:%M')"
  for i in 1 2 3 4 5 6; do printf '  %s  %s %s\n' "$i" "$(pad "${NOMS[$i]}" 38)" "$(lire_etat "$i")"; done
  echo
  [ -s "$TRAVAIL/heure/correction_maitre" ] && echo "Heure du maître corrigée de $(cat "$TRAVAIL/heure/correction_maitre") s (téléphone)."
  echo "Installations (début, fin, durée, paquets) :"
  for p in maitre $NOEUDS; do
    if [ "$p" = maitre ]; then f="$TRAVAIL/etat_installation.txt"; else f="$TRAVAIL/noeuds/$p/etat_installation.txt"; fi
    if [ -s "$f" ] && [ "$(champ "$f" code)" = 0 ]; then printf '  %-8s %s\n' "$p" "$(resume_installation "$f")"
    elif [ -s "$f" ]; then printf '  %-8s pas terminée : %s\n' "$p" "$(champ "$f" message)"
    else printf '  %-8s pas de relevé\n' "$p"; fi
  done
  echo
  echo "Logiciels (contrôles réussis) :"
  for p in maitre $NOEUDS; do
    f="$TRAVAIL/logiciels/verif_$p.tsv"
    if [ -s "$f" ]; then printf '  %-8s %s sur %s%s\n' "$p" "$(grep -c $'\tOK\t' "$f")" "$(grep -c . "$f")" \
      "$(awk -F'\t' '$2 != "OK" { printf "%s%s", (k++ ? ", " : " ; en échec : "), $1 }' "$f")"
    else printf '  %-8s non contrôlé\n' "$p"; fi
  done
  echo
  echo "Heure des nœuds par rapport au maître :"
  for p in $NOEUDS; do
    printf '  %-8s avant chrony %s s ; ' "$p" "$(virgule "$(awk '{ printf "%+.2f", $1 }' "$TRAVAIL/heure/ecart_avant_$p" 2> /dev/null || echo ?)")"
    if [ -s "$TRAVAIL/heure/synchro_$p" ]; then
      printf 'synchronisé, écart restant %s ms (chrony)' "$(virgule "$(cat "$TRAVAIL/heure/synchro_$p")")"
      [ -s "$TRAVAIL/heure/ecart_apres_$p" ] && printf ', %s s (SSH)' "$(virgule "$(awk '{ printf "%+.3f", $1 }' "$TRAVAIL/heure/ecart_apres_$p")")"
      echo
    else echo "pas synchronisé"; fi
  done
  echo
  tableau_iperf
}

etape7() {
  titre "Étape 7 — Bilan et copie sur la clé USB"
  recuperer_noeuds
  bilan > "$TRAVAIL/bilan_seance6.txt"
  cat "$TRAVAIL/bilan_seance6.txt"
  echo
  cp "$KIT/seance6.sh" "$TRAVAIL/" 2> /dev/null
  LC_ALL=C chronyc -n tracking > "$TRAVAIL/heure/tracking_maitre.txt" 2>&1
  dpkg-query -W -f='${Package}\t${Version}\t${Architecture}\n' > "$TRAVAIL/paquets_maitre_apres.tsv" 2> /dev/null
  local dest="$KIT/resultats_seance6" n1 n2
  if ! mkdir -p "$dest" 2> /dev/null || ! touch "$dest/.essai" 2> /dev/null; then
    echec "impossible d'écrire sur la clé"; conseil "clé protégée ou pleine ? les résultats restent dans ~/seance6"
    etat 7 "échec"; return
  fi
  rm -f "$dest/.essai"
  cp -r "$TRAVAIL/." "$dest/" 2>> "$JOURNAL"
  sync
  n1=$(find "$TRAVAIL" -type f | wc -l); n2=$(find "$dest" -type f | wc -l)
  if [ "$n2" -ge "$n1" ]; then
    ok "$n1 fichiers copiés sur la clé, dossier resultats_seance6"
    info "Éjecter la clé dans le gestionnaire de fichiers avant de la retirer."
    etat 7 "fait"
  else
    echec "copie incomplète ($n2 fichiers sur $n1)"; conseil "copier le dossier ~/seance6 à la main"
    etat 7 "échec"
  fi
}

# ---------------------------------------------------------------- étape 8
etape8() {
  titre "Arrêter les quatre nœuds"
  local r n i reste=""
  for n in $NOEUDS; do
    case "$(etat_installation "$n")" in
      en_cours*) printf '  %sAttention%s : installation encore en cours sur %s.\n' "$JAUNE" "$FIN" "$n" ;;
    esac
  done
  read -r -p "  Arrêter noeud01 à noeud04 maintenant ? (o/n) " r || return
  [ "$r" = o ] || [ "$r" = O ] || return
  for n in $NOEUDS; do
    if ! allume "$n"; then info "$n : déjà arrêté ou injoignable"; continue; fi
    if ! cle_ok "$n"; then echec "$n : pas de connexion par clé"; conseil "l'arrêter sur place : sudo poweroff"; continue; fi
    demande "$n : mot de passe de ${COMPTE[$n]} pour sudo :"
    ssh -q -t "${SSH_OPTS[@]}" -o ServerAliveInterval=2 -o ServerAliveCountMax=3 "$n" 'sudo poweroff' 2> /dev/null
  done
  info "Vérification de l'arrêt (jusqu'à 45 secondes)..."
  for i in 1 2 3 4 5 6 7 8 9; do
    sleep 5; reste=""
    for n in $NOEUDS; do allume "$n" && reste="$reste $n"; done
    [ -z "$reste" ] && break
  done
  for n in $NOEUDS; do
    if [[ " $reste " == *" $n "* ]]; then echec "$n répond encore"; conseil "l'arrêter sur place : sudo poweroff"
    else ok "$n arrêté"; fi
  done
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
    printf '%sCluster ESSAI - séance 6 - maître - %s%s\n\n' "$GRAS" "$(date '+%d/%m/%Y %H:%M:%S')" "$FIN"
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
if [ "$(id -u)" = 0 ]; then echo "Lancer sans sudo :  bash seance6.sh"; exit 1; fi
if [ "$(hostname)" != maitre ]; then echo "Ce script se lance sur le maître (ce poste s'appelle $(hostname))."; exit 1; fi
mkdir -p "$TRAVAIL/etat" "$TRAVAIL/heure" "$TRAVAIL/copie" "$TRAVAIL/logiciels" "$TRAVAIL/noeuds" "$TRAVAIL/reseau"
ecrire_fichiers
note "Lancement : $VERSION, depuis $KIT"
trap 'printf "\n  (interrompu)\n"' INT

if [ $# -gt 0 ]; then
  lancer "$1" || { echo "Étape inconnue : $1 (de 1 à 9)"; exit 1; }
else
  menu
fi
