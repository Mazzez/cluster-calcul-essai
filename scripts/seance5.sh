#!/bin/bash
# =====================================================================
#  seance5.sh - Cluster de calcul de l'ESSAI, seance 5 (mardi 17 novembre 2026)
#
#  A lancer sur le MAITRE, dans un terminal du bureau, avec le compte habituel :
#      bash seance5.sh        menu des etapes
#      bash seance5.sh 3      une seule etape (ici la 3)
#
#  Chaque etape verifie son resultat et affiche REUSSI ou ECHEC.
#  Une etape peut etre relancee sans risque : ce qui est deja fait est saute.
#  Resultats : dossier ~/seance5 du maitre, copie sur la cle USB a l'etape 7.
# =====================================================================

if [ -z "${BASH_VERSION:-}" ]; then echo "Lancer avec : bash seance5.sh"; exit 1; fi
set -u

VERSION="seance5.sh, version du 17 novembre 2026"
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TRAVAIL="$HOME/seance5"
JOURNAL="$TRAVAIL/journal_seance5.txt"
DEB="smartmontools_7.4-3_amd64.deb"
DEB_SHA256="99996d0c8d821409b490c7bb896584336d733abe232160cc81ac89d9f7ed39d1"
NOEUDS="noeud01 noeud02 noeud03 noeud04"
declare -A IP=([maitre]=172.20.0.1 [noeud01]=172.20.0.11 [noeud02]=172.20.0.12 [noeud03]=172.20.0.13 [noeud04]=172.20.0.14)
declare -A COMPTE=([noeud01]=amara [noeud02]=touati [noeud03]=maalla [noeud04]=bhouri)
declare -A NOMS=(
  [1]="Clavier français (maître)"
  [2]="Noms des postes sur le maître"
  [3]="Clé SSH du maître vers les nœuds"
  [4]="Nœuds : noms, smartmontools, disque"
  [5]="Relevés : chauffe, paquets, réseau"
  [6]="Maître : état du disque"
  [7]="Bilan et copie sur la clé USB"
)
SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=5)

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

# ---------------------------------------------------------------- contrôles
repond() { ping -c 1 -W 2 -q "$1" > /dev/null 2>&1; }
sudo_maitre() {  # demande le mot de passe du maître seulement s'il n'est plus en mémoire
  sudo -n true 2> /dev/null && return 0
  demande "Mot de passe de $(id -un) (le compte du maître) :"
  sudo -v
}
cle_ok() { ssh -n "${SSH_OPTS[@]}" "$1" true > /dev/null 2>&1; }
# Le serveur SSH des nœuds (OpenSSH 10) bloque un moment l'adresse qui accumule les échecs de
# connexion : on ne tente donc la clé que sur les nœuds où l'étape 3 l'a installée.
cle_marquee() { [ -f "$TRAVAIL/etat/cle_$1" ]; }
pret() {
  if ! cle_marquee "$1"; then
    echec "$1 : pas encore de connexion par clé"; conseil "faire d'abord l'étape 3 pour $1"; return 1
  fi
  if ! cle_ok "$1"; then
    echec "$1 : pas de réponse par SSH"; conseil "allumé ? câble branché au switch ? puis relancer l'étape"; return 1
  fi
}
nom_ok() { [ "$(getent hosts "$1" | awk '{print $1; exit}')" = "${IP[$1]}" ]; }
disque() { lsblk -dno NAME,TYPE,TRAN | awk '$2 == "disk" && $3 != "usb" && $1 !~ /^(zram|loop|ram)/ { print $1; exit }'; }

verifier_deb() {
  if [ ! -f "$KIT/$DEB" ]; then
    echec "fichier $DEB absent de la clé"
    conseil "le copier sur la clé, à côté de seance5.sh"; return 1
  fi
  if [ "$(sha256sum "$KIT/$DEB" | awk '{print $1}')" != "$DEB_SHA256" ]; then
    echec "fichier $DEB abîmé (empreinte différente)"
    conseil "recopier ce fichier sur la clé"; return 1
  fi
}

# Résumé d'une sortie de « smartctl -i -H -A » (suivie de la ligne code_smartctl=N).
resume_smart() {
  awk '
    /overall-health/  { sante = $NF }
    /^code_smartctl=/ { split($0, c, "="); code = c[2] }
    $1 ~ /^[0-9]+$/ && NF >= 10 { brut[$1] = $10 }
    END {
      if (sante == "") { printf "illisible (code smartctl %s, voir le fichier)", code; exit }
      alerte = (sante != "PASSED")
      if ((5 in brut) && brut[5] + 0 > 0) alerte = 1
      if ((197 in brut) && brut[197] + 0 > 0) alerte = 1
      if ((198 in brut) && brut[198] + 0 > 0) alerte = 1
      printf "%s %s", (alerte ? "A SURVEILLER :" : "bon état :"), sante
      if (9 in brut)   printf ", %s h de marche", brut[9]
      if (5 in brut)   printf ", réalloués %s", brut[5]
      if (197 in brut) printf ", en attente %s", brut[197]
      if (198 in brut) printf ", illisibles %s", brut[198]
      if (199 in brut) printf ", erreurs CRC %s", brut[199]
      if (194 in brut) printf ", %s °C", brut[194]
      else if (190 in brut) printf ", %s °C", brut[190]
    }' "$1"
}

# ---------------------------------------------------------------- fichiers préparés
ecrire_fichiers() {
  cat > "$TRAVAIL/hosts.cluster" << 'EOF'
# /etc/hosts - identique sur les cinq postes du cluster (seance 5, 17/11/2026)
127.0.0.1	localhost

# Reseau du cluster : 172.20.0.0/24
172.20.0.1	maitre
172.20.0.11	noeud01
172.20.0.12	noeud02
172.20.0.13	noeud03
172.20.0.14	noeud04

# The following lines are desirable for IPv6 capable hosts
::1     localhost ip6-localhost ip6-loopback
ff02::1 ip6-allnodes
ff02::2 ip6-allrouters
EOF

  # Exécuté par sudo sur chaque nœud (étape 4).
  cat > "$TRAVAIL/racine.sh" << 'EOF'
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
EOF

  # Inventaire d'un poste, sans droits d'administration (étape 5).
  cat > "$TRAVAIL/inventaire.sh" << 'EOF'
echo "== Poste : $(hostname)    $(date '+%F %T')"
echo "== Debian $(cat /etc/debian_version)    noyau $(uname -r)"
echo "== Compte : $(id)"
echo "== Clavier (/etc/default/keyboard)"
grep -E '^XKB' /etc/default/keyboard 2>/dev/null
echo "== Sources de paquets (apt)"
grep -hEv '^[[:space:]]*(#|$)' /etc/apt/sources.list /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources 2>/dev/null
echo "== Memoire"
free -h
echo "== Disque"
lsblk -o NAME,MODEL,SIZE,TYPE,MOUNTPOINT
echo "== Reseau"
ip -br addr
for f in /sys/class/net/en*/speed; do echo "$f : $(cat "$f" 2>/dev/null)"; done
echo "== Heure"
timedatectl 2>/dev/null | head -7
echo "== Paquets installes : $(dpkg-query -W -f='${Status}\n' 2>/dev/null | grep -c '^install ok installed')"
EOF

  cat > "$TRAVAIL/paquets.sh" << 'EOF'
dpkg-query -W -f='${Status}\t${Package}\t${Version}\t${Architecture}\n' | awk -F'\t' '$1 == "install ok installed" { print $2 "\t" $3 "\t" $4 }'
EOF
}

# ---------------------------------------------------------------- étape 1
etape1() {
  titre "Étape 1 — Clavier français sur le maître"
  if [ -z "${DISPLAY:-}" ] || ! command -v setxkbmap > /dev/null; then
    echec "pas de session graphique"
    conseil "lancer le script dans un terminal du bureau Xfce"
    etat 1 "échec"; return
  fi
  setxkbmap fr
  mkdir -p "$HOME/.config/autostart"
  cat > "$HOME/.config/autostart/clavier-fr.desktop" << 'EOF'
[Desktop Entry]
Type=Application
Name=Clavier francais
Comment=Disposition francaise a chaque ouverture de session (seance 5)
Exec=setxkbmap fr
X-GNOME-Autostart-enabled=true
EOF
  local d
  d=$(setxkbmap -query 2>/dev/null | awk '/^layout/ { print $2 }')
  if [ "$d" = fr ] && [ -s "$HOME/.config/autostart/clavier-fr.desktop" ]; then
    ok "clavier français, maintenant et à chaque ouverture de session"
    info "L'écran de connexion ne change pas : le mot de passe s'y tape comme avant."
    info "Dans le menu, les touches des chiffres marchent avec ou sans Maj."
    etat 1 "fait"
  else
    echec "disposition actuelle : ${d:-inconnue}"
    etat 1 "échec"
  fi
}

# ---------------------------------------------------------------- étape 2
etape2() {
  titre "Étape 2 — Noms des postes sur le maître (/etc/hosts)"
  if cmp -s /etc/hosts "$TRAVAIL/hosts.cluster"; then
    info "/etc/hosts est déjà à jour."
  else
    if ! sudo_maitre; then
      echec "mot de passe refusé"; conseil "relancer l'étape 2 ; si le mot de passe est sûr : choix 9 (autre clavier), puis étape 2"; etat 2 "échec"; return
    fi
    [ -e /etc/hosts.avant-seance5 ] || sudo cp -p /etc/hosts /etc/hosts.avant-seance5
    sudo install -m 644 -o root -g root "$TRAVAIL/hosts.cluster" /etc/hosts
    info "/etc/hosts remplacé ; ancien fichier gardé : /etc/hosts.avant-seance5"
  fi
  if ! nom_ok maitre || ! nom_ok noeud01; then
    echec "les noms des postes ne sont pas reconnus"; etat 2 "échec"; return
  fi
  local n p reussis=0
  for n in $NOEUDS; do
    p=$(ping -c 3 -W 2 -q "$n" 2>/dev/null | grep -o '[0-9.]*% packet loss' | cut -d% -f1)
    if [ "${p:-100}" = 0 ]; then
      ok "ping $n (${IP[$n]}) : 0 % de pertes"; reussis=$((reussis + 1))
    else
      echec "ping $n (${IP[$n]}) : ${p:-100} % de pertes"
      conseil "$n est-il allumé et branché au switch ? puis relancer l'étape 2"
    fi
  done
  if [ "$reussis" = 4 ]; then etat 2 "fait"; else etat 2 "$reussis nœuds sur 4"; fi
}

# ---------------------------------------------------------------- étape 3
etape3() {
  titre "Étape 3 — Clé SSH du maître vers les nœuds"
  if ! nom_ok noeud01; then
    echec "les noms des postes ne sont pas encore connus"; conseil "faire d'abord l'étape 2"
    etat 3 "échec"; return
  fi
  mkdir -p -m 700 "$HOME/.ssh"
  if [ ! -f "$HOME/.ssh/id_ed25519" ]; then
    ssh-keygen -q -t ed25519 -N '' -C "$(id -un)@$(hostname) (cluster)" -f "$HOME/.ssh/id_ed25519"
    info "Clé créée : ~/.ssh/id_ed25519"
  else
    info "Clé déjà présente : ~/.ssh/id_ed25519"
  fi
  if ! grep -q '>>> cluster ESSAI' "$HOME/.ssh/config" 2>/dev/null; then
    {
      echo "# >>> cluster ESSAI (seance 5)"
      for n in $NOEUDS; do printf 'Host %s\n    User %s\n' "$n" "${COMPTE[$n]}"; done
      echo "Host maitre $NOEUDS"
      echo "    StrictHostKeyChecking accept-new"
      echo "    ConnectTimeout 5"
      echo "# <<< cluster ESSAI (seance 5)"
    } >> "$HOME/.ssh/config"
    chmod 600 "$HOME/.ssh/config"
    info "Comptes des nœuds enregistrés dans ~/.ssh/config : il suffit de taper  ssh noeud01"
  fi
  local n h reussis=0 L="$TRAVAIL/ssh-copy-id.txt"
  for n in $NOEUDS; do
    if ! repond "$n"; then
      echec "$n ne répond pas"; conseil "allumé ? câble branché au switch ? puis relancer l'étape 3"; continue
    fi
    if cle_marquee "$n" && cle_ok "$n"; then
      ok "ssh $n : déjà fait (compte ${COMPTE[$n]})"; reussis=$((reussis + 1)); continue
    fi
    rm -f "$TRAVAIL/etat/cle_$n"
    demande "$n : mot de passe du compte ${COMPTE[$n]} (celui qu'on tape sur $n) :"
    echo "== $(date +%T) $n" >> "$L"
    if ssh-copy-id -f -o PubkeyAuthentication=no -i "$HOME/.ssh/id_ed25519.pub" "$n" >> "$L" 2>&1 && cle_ok "$n"; then
      h=$(ssh -n "${SSH_OPTS[@]}" "$n" hostname 2>/dev/null)
      if [ "$h" = "$n" ]; then
        touch "$TRAVAIL/etat/cle_$n"
        ok "ssh $n : connexion sans mot de passe (compte ${COMPTE[$n]})"; reussis=$((reussis + 1))
      else
        echec "l'adresse ${IP[$n]} répond avec le nom « $h », et non $n"
        conseil "vérifier l'adresse fixe de ce poste"
      fi
    elif tail -n 4 "$L" | grep -q -E 'Connection reset|kex_exchange_identification'; then
      echec "$n refuse les connexions pour un moment (protection après des essais refusés)"
      conseil "attendre une minute sans rien tenter vers $n, puis relancer l'étape 3"
    else
      echec "$n : la clé n'est pas installée"
      conseil "mot de passe de ${COMPTE[$n]} refusé ? relancer l'étape 3 ; s'il marche sur $n lui-même : choix 9 (autre clavier), puis étape 3"
    fi
  done
  if [ "$reussis" = 4 ]; then etat 3 "fait"; else etat 3 "$reussis nœuds sur 4"; fi
}

# ---------------------------------------------------------------- étape 4
verif_noeud() {  # sans mot de passe : /etc/hosts à jour, smartmontools présent, nom « maitre » joignable
  ssh -n "${SSH_OPTS[@]}" "$1" 'cmp -s /etc/hosts seance5/hosts.cluster && echo noms;
      dpkg -s smartmontools > /dev/null 2>&1 && echo smart;
      ping -c 2 -W 2 -q maitre > /dev/null 2>&1 && echo maitre' 2>/dev/null
}

etape4() {
  titre "Étape 4 — Nœuds : noms des postes, smartmontools et état du disque"
  verifier_deb || { etat 4 "échec"; return; }
  local n v reussis=0
  for n in $NOEUDS; do
    pret "$n" || continue
    v=$(verif_noeud "$n")
    if [[ "$v" == *noms* && "$v" == *smart* && "$v" == *maitre* ]] \
       && grep -q 'overall-health' "$TRAVAIL/smart/smart_$n.txt" 2>/dev/null; then
      ok "$n : déjà fait ; disque $(resume_smart "$TRAVAIL/smart/smart_$n.txt")"; reussis=$((reussis + 1)); continue
    fi
    if ! ssh -n "${SSH_OPTS[@]}" "$n" 'mkdir -p seance5' \
       || ! scp -q "${SSH_OPTS[@]}" "$TRAVAIL/hosts.cluster" "$TRAVAIL/racine.sh" "$KIT/$DEB" "$n:seance5/"; then
      echec "$n : copie des fichiers impossible"; continue
    fi
    demande "$n : mot de passe de ${COMPTE[$n]} pour sudo (celui qu'on tape sur $n) :"
    ssh -q -t "${SSH_OPTS[@]}" "$n" 'sudo bash seance5/racine.sh'
    v=$(verif_noeud "$n")
    scp -q "${SSH_OPTS[@]}" "$n:seance5/*.txt" "$TRAVAIL/smart/" 2>/dev/null
    if [[ "$v" == *noms* && "$v" == *maitre* ]]; then
      ok "$n : /etc/hosts identique ; ping maitre depuis $n réussi"
    else
      echec "$n : /etc/hosts non remplacé"; conseil "mot de passe refusé ? relancer l'étape 4 ; s'il marche sur $n lui-même : choix 9, puis étape 4"; continue
    fi
    if [[ "$v" != *smart* ]]; then
      echec "$n : smartmontools non installé"; conseil "relancer l'étape 4"
    elif grep -q 'overall-health' "$TRAVAIL/smart/smart_$n.txt" 2>/dev/null; then
      ok "$n : disque $(resume_smart "$TRAVAIL/smart/smart_$n.txt")"; reussis=$((reussis + 1))
    else
      echec "$n : disque non relevé (voir smart/smart_$n.txt)"; conseil "noter le message, puis passer à la suite"
    fi
  done
  if [ "$reussis" = 4 ]; then etat 4 "fait"; else etat 4 "$reussis nœuds sur 4"; fi
}

# ---------------------------------------------------------------- étape 5
duree_ns() {  # $1 = nœud, $2 = octets envoyés par le nœud au maître ; affiche la durée en ns
  local t0 t1
  t0=$(date +%s%N)
  ssh -n "${SSH_OPTS[@]}" -o Compression=no "$1" "head -c $2 /dev/zero" > /dev/null 2>&1 || return 1
  t1=$(date +%s%N)
  echo $(( t1 - t0 ))
}
mbits() { awk -v o="$1" -v ns="$2" 'BEGIN { if (ns <= 0) print "?"; else printf "%.1f", o * 8000 / ns }'; }

etape5() {
  titre "Étape 5 — Relevés : chauffe du 9 novembre, inventaire, paquets, réseau"
  local n f k=0 actifs="" R="$TRAVAIL/reseau"
  bash "$TRAVAIL/inventaire.sh" > "$TRAVAIL/inventaire/inventaire_maitre.txt" 2>&1
  bash "$TRAVAIL/paquets.sh" > "$TRAVAIL/inventaire/paquets_maitre.tsv" 2>/dev/null
  for f in chauffe.log chauffre.log; do [ -f "$HOME/$f" ] && cp "$HOME/$f" "$TRAVAIL/chauffe/maitre_$f"; done
  ok "maitre : inventaire, $(wc -l < "$TRAVAIL/inventaire/paquets_maitre.tsv") paquets, chauffe : $(ls "$TRAVAIL/chauffe" | grep -c '^maitre_')"
  for n in $NOEUDS; do
    pret "$n" || continue
    ssh "${SSH_OPTS[@]}" "$n" bash -s < "$TRAVAIL/inventaire.sh" > "$TRAVAIL/inventaire/inventaire_$n.txt" 2>&1
    ssh "${SSH_OPTS[@]}" "$n" bash -s < "$TRAVAIL/paquets.sh" > "$TRAVAIL/inventaire/paquets_$n.tsv" 2>/dev/null
    for f in chauffe.log chauffre.log; do scp -q "${SSH_OPTS[@]}" "$n:$f" "$TRAVAIL/chauffe/${n}_$f" 2>/dev/null; done
    ok "$n : inventaire, $(wc -l < "$TRAVAIL/inventaire/paquets_$n.tsv") paquets, chauffe : $(ls "$TRAVAIL/chauffe" | grep -c "^${n}_")"
    actifs="$actifs $n"; k=$((k + 1))
  done
  if [ "$k" = 0 ]; then etat 5 "échec"; return; fi

  info "Latence : 100 pings vers chaque nœud, en même temps (20 secondes)..."
  for n in $actifs; do ping -c 100 -i 0.2 -q "$n" > "$R/ping_$n.txt" 2>&1 & done
  wait

  info "Débit apparent par SSH, nœud -> maître : 100 Mo par nœud, puis les nœuds ensemble (1 minute)..."
  declare -A base seul
  local d t0 t1 bmax=0 total=0
  for n in $actifs; do
    base[$n]=$(duree_ns "$n" 0) || base[$n]=0
    [ "${base[$n]}" -gt "$bmax" ] && bmax=${base[$n]}
    if d=$(duree_ns "$n" 100000000); then seul[$n]=$(mbits 100000000 $(( d - base[$n] ))); else seul[$n]="?"; fi
  done
  t0=$(date +%s%N)
  for n in $actifs; do
    ( if d=$(duree_ns "$n" 50000000); then echo "$d"; else echo 0; fi > "$R/duree_ensemble_$n" ) &
  done
  wait
  t1=$(date +%s%N)
  : > "$R/resume_reseau.txt"
  for n in $actifs; do
    local pertes rtt ens
    pertes=$(grep -o '[0-9.]*% packet loss' "$R/ping_$n.txt" | cut -d% -f1)
    rtt=$(awk -F' = ' '/^rtt/ { split($2, v, "/"); print v[1], v[2], v[3] }' "$R/ping_$n.txt")
    d=$(cat "$R/duree_ensemble_$n")
    if [ "$d" -gt 0 ]; then ens=$(mbits 50000000 $(( d - base[$n] ))); total=$((total + 50000000)); else ens="?"; fi
    echo "$n ${pertes:-?} ${rtt:-? ? ?} ${seul[$n]} $ens" >> "$R/resume_reseau.txt"
  done
  echo "ensemble $(mbits "$total" $(( t1 - t0 - bmax )))" >> "$R/resume_reseau.txt"
  echo
  tableau_reseau | tee -a "$JOURNAL"
  if [ "$k" = 4 ]; then etat 5 "fait"; else etat 5 "$k nœuds sur 4"; fi
}

tableau_reseau() {
  awk '
    $1 == "ensemble" { tot = $2; next }
    { printf "  %-8s pertes %s %%   latence min/moy/max %s / %s / %s ms   débit seul %s Mbit/s   ensemble %s Mbit/s\n", $1, $2, $3, $4, $5, $6, $7 }
    END { if (tot != "") printf "  Débit total vers le maître, nœuds ensemble : %s Mbit/s\n", tot }
  ' "$TRAVAIL/reseau/resume_reseau.txt"
}

# ---------------------------------------------------------------- étape 6
etape6() {
  titre "Étape 6 — Maître : état du disque (SMART)"
  if ! dpkg -s smartmontools > /dev/null 2>&1; then
    verifier_deb || { etat 6 "échec"; return; }
    if ! sudo_maitre; then
      echec "mot de passe refusé"; conseil "relancer l'étape 6"; etat 6 "échec"; return
    fi
    if ! sudo dpkg -i "$KIT/$DEB" > "$TRAVAIL/smart/dpkg_maitre.txt" 2>&1; then
      echec "installation de smartmontools impossible (voir smart/dpkg_maitre.txt)"; etat 6 "échec"; return
    fi
    info "smartmontools installé"
  fi
  local d; d=$(disque)
  if ! sudo_maitre; then
    echec "mot de passe refusé"; conseil "relancer l'étape 6"; etat 6 "échec"; return
  fi
  sudo smartctl -i -H -A "/dev/$d" > "$TRAVAIL/smart/smart_maitre.txt" 2>&1
  echo "code_smartctl=$?" >> "$TRAVAIL/smart/smart_maitre.txt"
  sudo smartctl -x "/dev/$d" > "$TRAVAIL/smart/smart_complet_maitre.txt" 2>&1
  if grep -q 'overall-health' "$TRAVAIL/smart/smart_maitre.txt"; then
    ok "maitre : disque $(resume_smart "$TRAVAIL/smart/smart_maitre.txt")"; etat 6 "fait"
  else
    echec "maitre : disque /dev/$d non relevé (voir smart/smart_maitre.txt)"; etat 6 "échec"
  fi
}

# ---------------------------------------------------------------- étape 7
bilan() {
  local i p
  echo "BILAN - séance 5 du cluster - $(date '+%d/%m/%Y %H:%M')"
  for i in 1 2 3 4 5 6; do printf '  %s  %s %s\n' "$i" "$(pad "${NOMS[$i]}" 38)" "$(lire_etat "$i")"; done
  echo
  echo "Réseau, depuis le maître (100 pings ; débit apparent par SSH, avant iperf3) :"
  if [ -s "$TRAVAIL/reseau/resume_reseau.txt" ]; then tableau_reseau; else echo "  pas encore mesuré (étape 5)"; fi
  echo
  echo "Disques (SMART) :"
  for p in maitre $NOEUDS; do
    if [ -s "$TRAVAIL/smart/smart_$p.txt" ]; then
      printf '  %-8s %s\n' "$p" "$(resume_smart "$TRAVAIL/smart/smart_$p.txt")"
    else
      printf '  %-8s non relevé\n' "$p"
    fi
  done
}

etape7() {
  titre "Étape 7 — Bilan et copie sur la clé USB"
  bilan > "$TRAVAIL/bilan_seance5.txt"
  cat "$TRAVAIL/bilan_seance5.txt"
  echo
  cp "$KIT/seance5.sh" "$TRAVAIL/" 2>/dev/null
  local dest="$KIT/resultats_seance5" n1 n2
  if ! mkdir -p "$dest" 2>/dev/null || ! touch "$dest/.essai" 2>/dev/null; then
    echec "impossible d'écrire sur la clé"; conseil "clé protégée ou pleine ? les résultats restent dans ~/seance5"
    etat 7 "échec"; return
  fi
  rm -f "$dest/.essai"
  cp -r "$TRAVAIL/." "$dest/" 2>> "$JOURNAL"
  sync
  n1=$(find "$TRAVAIL" -type f | wc -l); n2=$(find "$dest" -type f | wc -l)
  if [ "$n2" -ge "$n1" ]; then
    ok "$n1 fichiers copiés sur la clé, dossier resultats_seance5"
    info "Éjecter la clé dans le gestionnaire de fichiers avant de la retirer."
    etat 7 "fait"
  else
    echec "copie incomplète ($n2 fichiers sur $n1)"; conseil "copier le dossier ~/seance5 à la main"
    etat 7 "échec"
  fi
}

# ---------------------------------------------------------------- étape 8
etape8() {
  titre "Arrêter les quatre nœuds"
  local r n i reste
  read -r -p "  Arrêter noeud01 à noeud04 maintenant ? (o/n) " r || return
  [ "$r" = o ] || [ "$r" = O ] || return
  for n in $NOEUDS; do
    if ! repond "$n"; then info "$n : déjà arrêté ou injoignable"; continue; fi
    if ! cle_marquee "$n" || ! cle_ok "$n"; then
      echec "$n : pas de connexion par clé"; conseil "l'arrêter sur place : sudo poweroff"; continue
    fi
    demande "$n : mot de passe de ${COMPTE[$n]} pour sudo :"
    ssh -q -t "${SSH_OPTS[@]}" "$n" 'sudo poweroff' 2>/dev/null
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
  info "Le choix 1 remet le clavier français."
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
    printf '%sCluster ESSAI - séance 5 - maître - %s%s\n\n' "$GRAS" "$(date '+%d/%m/%Y %H:%M')" "$FIN"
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
if [ "$(id -u)" = 0 ]; then echo "Lancer sans sudo :  bash seance5.sh"; exit 1; fi
if [ "$(hostname)" != maitre ]; then echo "Ce script se lance sur le maître (ce poste s'appelle $(hostname))."; exit 1; fi
mkdir -p "$TRAVAIL/etat" "$TRAVAIL/smart" "$TRAVAIL/chauffe" "$TRAVAIL/inventaire" "$TRAVAIL/reseau"
ecrire_fichiers
note "Lancement : $VERSION, depuis $KIT"
trap 'printf "\n  (interrompu)\n"' INT

if [ $# -gt 0 ]; then
  lancer "$1" || { echo "Étape inconnue : $1 (de 1 à 9)"; exit 1; }
else
  menu
fi
