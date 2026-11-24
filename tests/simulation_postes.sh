#!/bin/bash
# simulation_postes.sh - postes simulés du cluster ESSAI, pour tester un script de séance avant le labo.
# Préparé le 23 novembre 2026 (après la séance 6). À lancer dans l'espace de travail de Claude (root).
#
# Ce que c'est : le maître et les 4 nœuds (Debian 13), chacun dans un dossier isolé (chroot) avec son
# adresse (172.20.0.1, .11 à .14) sur un switch simulé à 100 Mbit/s. Comptes, clé SSH du maître et
# ~/.ssh/config comme après la séance 5. Mot de passe de chaque compte : <compte>-mdp (achour-mdp…).
# Une seule simulation à la fois (les noms réseau sw, maitre, noeud01… sont fixes).
#
# 1. Construire (≈ 1 min ; besoin de deb.debian.org) :
#      bash simulation_postes.sh tout [DOSSIER]          # DOSSIER par défaut : /home/claude/sim
#    = installer (écrit les outils) + base (outils de l'hôte, image Debian 13) + depot (dépôt de test :
#    les paquets de seance6.sh absents de l'image, comme le vrai dépôt de la clé « sarra »).
#    Les chemins ci-dessous partent du DOSSIER.
# 2. Postes :  outils/postes.sh construire | demarrer | arreter | etat
#              outils/postes.sh entrer POSTE [commande]         ex. : entrer noeud02 su - touati
#              outils/postes.sh eteindre POSTE | allumer POSTE   (coupure de courant)
#              outils/postes.sh sauver NOM | restaurer NOM       (postes arrêtés d'abord)
# 3. Clé USB :  outils/preparer_essai.sh SCRIPT...
#    Dépôt de test dans /media/achour/sarra/kit_depot/depot, scripts à la racine de la clé, et pièges :
#    fichiers Mac (._*, .DS_Store) dans le dépôt, ancien paquet dans kit_depot/anciens.
#    Horloges fausses, si besoin : outils/decaler_horloges.sh [retirer]
#    (noeud01 +21,3 s et noeud02 -12 s, vus seulement par « date +%s%N » ; chrony ne les corrige pas).
# 4. Piloter le menu d'un script comme au labo (réponses et mots de passe sudo automatiques) :
#      SCRIPT=seance6.sh ETAPES="1 2 3" expect tests/piloter.exp tests/essai.log
#      tests/voir.sh tests/essai.log
#    Options : HEURE=o|n ; FAUX=compte (3 mauvais mots de passe) ; QUITTER_SUIVI=1.
#    Les questions reconnues sont celles de seance6.sh : en ajouter dans piloter.exp pour un autre script.
# 5. Coupure pendant une installation :  tests/couper.sh POSTE [POURCENT] [DOSSIER]
#      ex. : tests/couper.sh noeud03 30 seance6   (éteint noeud03 à 30 % ; ensuite : allumer noeud03)
#
# État laissé par la séance 6 (point de départ de la séance 7) : construire, demarrer,
# preparer_essai.sh seance6.sh (scripts/seance6.sh du projet), SCRIPT=seance6.sh ETAPES="1 2 3 4 5"
# (≈ 5 min), arreter, sauver apres6. Ensuite, pour chaque essai : arreter, restaurer apres6, demarrer.
#
# Limites : pas de systemd. systemctl simulé : seul chrony est géré (chronyd -x : il ne touche pas
# l'horloge) ; les autres services sont vus « inactive » (munge, slurmd…). Les paquets s'installent sans
# démarrer de service. « date -s » et timedatectl ne changent rien (trace : /var/log/date-sim.log) ;
# ne jamais lancer /usr/bin/date -s : l'horloge est celle de la machine de Claude. dpkg --verify signale
# /etc/pam.d/sshd et /etc/pam.d/login : modifiés par la simulation (pam_loginuid), pas sur les vrais postes.
set -u
ACTION=${1:-}
SIM=$(readlink -m "${2:-${SIM:-/home/claude/sim}}")

P_COMMUNS="chrony munge slurm-client rsync iperf3 stress-ng lm-sensors smartmontools r-base-core r-recommended r-cran-foreach r-cran-doparallel r-cran-future r-cran-future.apply python3-numpy python3-scipy python3-pandas python3-sklearn python3-joblib jags r-cran-rjags python3-dask python3-distributed octave"
P_MAITRE="nfs-kernel-server slurmctld ansible git parallel jupyter-notebook r-cran-irkernel jupyter-client jupyter-nbconvert"
P_NOEUDS="nfs-common slurmd"

ecrire() { mkdir -p "$(dirname "$SIM/$1")"; cat > "$SIM/$1"; chmod 755 "$SIM/$1"; }

installer() {
mkdir -p "$SIM/outils" "$SIM/tests" "$SIM/run"

ecrire outils/postes.sh << 'FIN_POSTES'
#!/bin/bash
# postes.sh - cinq postes Debian 13 simulés (maître + 4 nœuds) sur un switch à 100 Mbit/s
#   construire | demarrer | arreter | etat | entrer POSTE [cmd...] | eteindre POSTE | allumer POSTE
#   sauver NOM | restaurer NOM   (postes arrêtés ; fichier sauvegardes/NOM.tar.zst)
set -u
S=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd); P=$S/postes; O=$S/outils; RUN=$S/run
mkdir -p "$RUN"
POSTES="maitre noeud01 noeud02 noeud03 noeud04"
declare -A IP=([maitre]=172.20.0.1 [noeud01]=172.20.0.11 [noeud02]=172.20.0.12 [noeud03]=172.20.0.13 [noeud04]=172.20.0.14)
declare -A COMPTE=([maitre]=achour [noeud01]=amara [noeud02]=touati [noeud03]=maalla [noeud04]=bhouri)

hosts() { cat << 'EOT'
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
EOT
}

init_pid() { pgrep -P "$(cat "$RUN/$1.unshare" 2>/dev/null)" 2>/dev/null | head -1; }
tourne() { local p; for p in $POSTES; do [ -n "$(init_pid "$p")" ] && return 0; done; return 1; }

construire() {
  tourne && { echo "arrêter d'abord les postes : $0 arreter"; return 1; }
  [ -d "$S/base" ] || { echo "image absente : lancer d'abord simulation_postes.sh base"; return 1; }
  local p R u
  mkdir -p "$P"
  for p in $POSTES; do
    R=$P/$p; u=${COMPTE[$p]}
    rm -rf "$R"; cp -a "$S/base" "$R"
    echo "$p" > "$R/etc/hostname"; hosts > "$R/etc/hosts"
    ln -sf /usr/share/zoneinfo/Africa/Tunis "$R/etc/localtime"; echo Africa/Tunis > "$R/etc/timezone"
    rm -f "$R/etc/apt/sources.list"
    printf '#!/bin/sh\nexit 101\n' > "$R/usr/sbin/policy-rc.d"; chmod 755 "$R/usr/sbin/policy-rc.d"
    install -m 755 "$O/init-sim" "$R/usr/local/sbin/init-sim"
    install -m 755 "$O/systemctl-sim" "$R/usr/local/sbin/systemctl"
    install -m 755 "$O/systemctl-sim" "$R/usr/local/bin/systemctl"
    install -m 755 "$O/poweroff-sim" "$R/usr/local/sbin/poweroff"
    install -m 755 "$O/date-sim" "$R/usr/local/sbin/date"
    install -m 755 "$O/timedatectl-sim" "$R/usr/local/sbin/timedatectl"
    sed -i 's/^session\s\+required\s\+pam_loginuid.so/session optional pam_loginuid.so/' "$R/etc/pam.d/sshd" "$R/etc/pam.d/login" 2>/dev/null
    chroot "$R" bash -c "useradd -m -u 1000 -G sudo -s /bin/bash $u && echo '$u:$u-mdp' | chpasswd && ssh-keygen -A >/dev/null \
      && mkdir -p /var/lib/sudo/lectured && touch /var/lib/sudo/lectured/$u"
  done
  # Etat laissé par la séance 5 : clé SSH du maître, ~/.ssh/config, clé sur les nœuds
  R=$P/maitre
  chroot "$R" su - achour -c "mkdir -p -m 700 ~/.ssh && ssh-keygen -q -t ed25519 -N '' -C 'achour@maitre (cluster)' -f ~/.ssh/id_ed25519"
  chroot "$R" su - achour -c 'cat >> ~/.ssh/config' << 'EOT'
# >>> cluster ESSAI (seance 5)
Host noeud01
    User amara
Host noeud02
    User touati
Host noeud03
    User maalla
Host noeud04
    User bhouri
Host maitre noeud01 noeud02 noeud03 noeud04
    StrictHostKeyChecking accept-new
    ConnectTimeout 5
# <<< cluster ESSAI (seance 5)
EOT
  chroot "$R" chmod 600 /home/achour/.ssh/config
  mkdir -p "$R/media/achour/sarra"; chroot "$R" chown -R achour: /media/achour
  for p in noeud01 noeud02 noeud03 noeud04; do
    u=${COMPTE[$p]}
    mkdir -p "$P/$p/home/$u/.ssh"; cp "$R/home/achour/.ssh/id_ed25519.pub" "$P/$p/home/$u/.ssh/authorized_keys"
    chroot "$P/$p" bash -c "chown -R $u: /home/$u/.ssh && chmod 700 /home/$u/.ssh && chmod 600 /home/$u/.ssh/authorized_keys"
  done
  echo "postes construits"
}

reseau_poste() {  # $1 = poste : netns, veth vers le switch, 100 Mbit/s dans chaque sens
  local p=$1
  ip netns add "$p" 2>/dev/null
  ip link add "v-$p" type veth peer name eth0 netns "$p"
  ip link set "v-$p" netns sw
  ip -n sw link set "v-$p" master br0 up
  ip -n "$p" addr add "${IP[$p]}/24" dev eth0
  ip -n "$p" link set lo up; ip -n "$p" link set eth0 up
  ip netns exec "$p" sysctl -qw net.ipv4.ping_group_range="0 2147483647"
  ip netns exec sw tc qdisc add dev "v-$p" root tbf rate 100mbit burst 32kbit latency 50ms
  ip netns exec "$p" tc qdisc add dev eth0 root tbf rate 100mbit burst 32kbit latency 50ms
}

lancer_poste() {
  local p=$1
  ip -n "$p" link set eth0 up 2>/dev/null
  setsid ip netns exec "$p" unshare --uts --mount --pid --ipc --fork bash "$O/init_poste.sh" "$p" "$P/$p" > "$RUN/$p.log" 2>&1 < /dev/null &
  echo $! > "$RUN/$p.unshare"
}

demarrer() {
  [ -d "$P/maitre" ] || { echo "postes absents : $0 construire"; return 1; }
  ip netns add sw 2>/dev/null; ip -n sw link add br0 type bridge 2>/dev/null; ip -n sw link set br0 up
  local p
  for p in $POSTES; do
    ip netns list | grep -qw "^$p" || reseau_poste "$p"
    [ -n "$(init_pid "$p")" ] || lancer_poste "$p"
  done
  sleep 1; etat
}

arreter() {
  local p i
  for p in $POSTES; do
    i=$(init_pid "$p"); [ -n "$i" ] && kill -TERM "$i"
  done
  sleep 1
  for p in $POSTES; do ip netns del "$p" 2>/dev/null; done
  ip netns del sw 2>/dev/null
  # démontages éventuels restés dans les racines
  for p in $POSTES; do for m in dev/pts dev/shm dev run sys proc; do umount -l "$P/$p/$m" 2>/dev/null; done; done
  echo "postes arrêtés"
}

entrer() { local p=$1; shift; local i; i=$(init_pid "$p"); [ -n "$i" ] || { echo "$p arrêté"; return 1; }
  nsenter -t "$i" -a -r -w "$@"; }

eteindre() { local i; i=$(init_pid "$1"); ip -n "$1" link set eth0 down; [ -n "$i" ] && kill -TERM "$i"; sleep 0.5; echo "$1 éteint"; }
allumer() { lancer_poste "$1"; sleep 1; echo "$1 allumé"; }

etat() { local p; for p in $POSTES; do printf '%-8s %-14s init=%s\n' "$p" "${IP[$p]}" "$(init_pid "$p")"; done; }

sauver() {
  local n=${1:-}; [ -n "$n" ] || { echo "usage : $0 sauver NOM"; return 1; }
  tourne && { echo "arrêter d'abord les postes : $0 arreter"; return 1; }
  mkdir -p "$S/sauvegardes"
  tar -C "$P" -I 'zstd -T0 -1' -cf "$S/sauvegardes/$n.tar.zst" . \
    && echo "sauvé : sauvegardes/$n.tar.zst ($(du -h "$S/sauvegardes/$n.tar.zst" | cut -f1))"
}

restaurer() {
  local n=${1:-}; local f=$S/sauvegardes/$n.tar.zst
  [ -n "$n" ] && [ -f "$f" ] || { echo "sauvegarde introuvable : $f"; return 1; }
  tourne && { echo "arrêter d'abord les postes : $0 arreter"; return 1; }
  rm -rf "$P" && mkdir -p "$P" && tar -C "$P" -I 'zstd -T0' -xf "$f" && echo "restauré : $n"
}

case "${1:-}" in
  construire) construire ;; demarrer) demarrer ;; arreter) arreter ;; etat) etat ;;
  entrer) shift; entrer "$@" ;; eteindre) eteindre "$2" ;; allumer) allumer "$2" ;;
  sauver) sauver "${2:-}" ;; restaurer) restaurer "${2:-}" ;;
  *) echo "usage : $0 construire|demarrer|arreter|etat|entrer POSTE cmd|eteindre POSTE|allumer POSTE|sauver NOM|restaurer NOM"; exit 1 ;;
esac
FIN_POSTES

ecrire outils/init_poste.sh << 'FIN_INIT_POSTE'
#!/bin/bash
# PID 1 d'un poste simulé, avant le chroot : montages, puis init-sim dans la racine du poste
NOM=$1; R=$2; unset TZ
hostname "$NOM"
mount --make-rprivate /
mount -t proc proc "$R/proc"
mount -t sysfs -o ro sysfs "$R/sys" 2>/dev/null || true
mount -t tmpfs -o mode=755 tmpfs "$R/run"
mount -t tmpfs -o mode=755 tmpfs "$R/dev"
for d in "null 1 3" "zero 1 5" "full 1 7" "random 1 8" "urandom 1 9" "tty 5 0"; do
  set -- $d; mknod -m 666 "$R/dev/$1" c "$2" "$3"
done
mkdir -p "$R/dev/pts" "$R/dev/shm"
mount -t devpts -o newinstance,ptmxmode=0666,mode=620,gid=5 devpts "$R/dev/pts"
ln -s pts/ptmx "$R/dev/ptmx"; mount -t tmpfs tmpfs "$R/dev/shm"
ln -s /proc/self/fd "$R/dev/fd"; ln -s /proc/self/fd/0 "$R/dev/stdin"
ln -s /proc/self/fd/1 "$R/dev/stdout"; ln -s /proc/self/fd/2 "$R/dev/stderr"
exec chroot "$R" /usr/local/sbin/init-sim
FIN_INIT_POSTE

ecrire outils/init-sim << 'FIN_INIT_SIM'
#!/bin/bash
# init d'un poste simulé (dans sa racine) : sshd, chrony s'il est installé, puis attente ; SIGTERM = arrêt du poste
trap 'exit 0' TERM INT
mkdir -p /run/sshd /run/lock /run/chrony && chmod 755 /run/sshd
chown _chrony:_chrony /run/chrony 2>/dev/null
/usr/sbin/sshd -E /var/log/sshd-sim.log
[ -x /usr/sbin/chronyd ] && /usr/local/sbin/systemctl start chrony
while :; do sleep 2 & wait $!; done
FIN_INIT_SIM

ecrire outils/systemctl-sim << 'FIN_SYSTEMCTL'
#!/bin/bash
# systemctl simulé pour les postes de test (pas de systemd dans les chroots)
args=(); for a in "$@"; do case "$a" in -*) ;; *) args+=("$a") ;; esac; done
cmd=${args[0]:-}; u=${args[1]:-}; u=${u%.service}
{ echo "$(date '+%F %T') $(id -un) : systemctl $*" >> /var/log/systemctl-sim.log; } 2>/dev/null
chrony_actif() { pgrep -x chronyd > /dev/null; }
chrony_stop() { pkill -x chronyd 2>/dev/null; for _ in 1 2 3 4 5 6 7 8 9 10; do chrony_actif || break; sleep 0.2; done; }
chrony_start() { mkdir -p /run/chrony; chown _chrony:_chrony /run/chrony; chmod 750 /run/chrony; /usr/sbin/chronyd -x >> /var/log/chronyd-sim.log 2>&1; }
case "$cmd" in
  start|restart|try-restart|reload-or-restart)
    case "$u" in chrony|chronyd) [ "$cmd" = start ] && chrony_actif && exit 0; chrony_stop; chrony_start ;; esac ;;
  stop) case "$u" in chrony|chronyd) chrony_stop ;; esac ;;
  is-active)
    case "$u" in chrony|chronyd) if chrony_actif; then echo active; exit 0; else echo inactive; exit 3; fi ;;
      *) echo inactive; exit 3 ;; esac ;;
  poweroff) setsid nohup bash -c 'sleep 0.5; pkill -TERM sshd; sleep 0.5; ip link set eth0 down; kill -TERM 1' > /dev/null 2>&1 < /dev/null & ;;
  *) exit 0 ;;
esac
FIN_SYSTEMCTL

ecrire outils/poweroff-sim << 'FIN_POWEROFF'
#!/bin/bash
exec /usr/local/sbin/systemctl poweroff
FIN_POWEROFF

ecrire outils/date-sim << 'FIN_DATE'
#!/bin/bash
# date simulé (dans /usr/local/sbin) : « date -s » ne change pas l'horloge, commune à la machine de Claude
if [ "${1:-}" = -s ]; then echo "$(/usr/bin/date '+%F %T') date -s $2 (simulé)" >> /var/log/date-sim.log; echo "$2"; exit 0; fi
exec /usr/bin/date "$@"
FIN_DATE

ecrire outils/timedatectl-sim << 'FIN_TIMEDATECTL'
#!/bin/bash
# timedatectl simulé : échoue comme sans systemd (les scripts passent alors à « date -s », simulé aussi)
echo "Failed to connect to bus: No such file or directory" >&2; exit 1
FIN_TIMEDATECTL

ecrire outils/preparer_essai.sh << 'FIN_PREPARER'
#!/bin/bash
# preparer_essai.sh SCRIPT... : clé USB simulée sur le maître (/media/achour/sarra), comme au labo.
# Dépôt de test dans kit_depot/depot, scripts donnés à la racine de la clé.
# Pièges : fichiers Mac (._Packages, ._SHA256SUMS, .DS_Store) dans le dépôt, ancien paquet dans kit_depot/anciens.
S=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd); K=$S/postes/maitre/media/achour/sarra
[ $# -ge 1 ] || { echo "usage : $0 SCRIPT..."; exit 1; }
for f in "$@"; do [ -f "$f" ] || { echo "introuvable : $f"; exit 1; }; done
rm -rf "$K" && mkdir -p "$K/kit_depot/anciens" && cp -a "$S/depot_test" "$K/kit_depot/depot" && cp "$@" "$K/" || exit 1
printf 'Mac' > "$K/kit_depot/depot/._Packages"; printf 'Mac' > "$K/kit_depot/depot/._SHA256SUMS"; printf 'x' > "$K/kit_depot/depot/.DS_Store"
cp "$S"/depot_test/rsync_*.deb "$K/kit_depot/anciens/"
chroot "$S/postes/maitre" chown -R achour: /media/achour
echo "clé prête : $(cd "$K" && ls | tr '\n' ' ')"
FIN_PREPARER

ecrire outils/decaler_horloges.sh << 'FIN_DECALER'
#!/bin/bash
# decaler_horloges.sh [retirer] : fausses horloges pour tester une mesure d'écart d'heure.
# noeud01 +21,3 s et noeud02 -12 s, vus seulement par « date +%s%N » lancé par un compte (pas root).
# chrony ne corrige pas ce décalage (l'horloge réelle est commune) : le retirer après le test.
S=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd); A=${1:-mettre}
for x in "noeud01 21300000000" "noeud02 -12000000000"; do
  set -- $x; f=$S/postes/$1/usr/local/bin/date
  if [ "$A" = retirer ]; then rm -f "$f"; continue; fi
  cat > "$f" << EOT
#!/bin/bash
if [ "\$*" = "+%s%N" ]; then echo \$(( \$(/usr/bin/date +%s%N) + $2 )); else exec /usr/bin/date "\$@"; fi
EOT
  chmod 755 "$f"
done
echo "horloges décalées : $([ "$A" = retirer ] && echo non || echo oui)"
FIN_DECALER

ecrire tests/piloter.exp << 'FIN_PILOTER'
#!/usr/bin/expect -f
# piloter.exp JOURNAL : lance $SCRIPT (défaut seance6.sh) depuis la clé du maître, en achour, et répond.
#   ETAPES="1 2 3"   choix successifs du menu, puis 0 pour quitter ; HEURE=o|n (défaut n)
#   FAUX=compte      ce compte donne 3 fois un mauvais mot de passe, la première fois
#   QUITTER_SUIVI=1  Entrée dès la première ligne de suivi (retour au menu)
# Les questions reconnues sont celles de seance6.sh : en ajouter ici pour un autre script.
set sim [file dirname [file dirname [file normalize [info script]]]]
set script [expr {[info exists env(SCRIPT)] ? $env(SCRIPT) : "seance6.sh"}]
set journal [lindex $argv 0]
set etapes $env(ETAPES)
set rep_heure [expr {[info exists env(HEURE)] ? $env(HEURE) : "n"}]
set faux [expr {[info exists env(FAUX)] ? $env(FAUX) : ""}]
set quitter [expr {[info exists env(QUITTER_SUIVI)] ? $env(QUITTER_SUIVI) : 0}]
set faux_n 0
log_file -noappend $journal
set timeout 1200
spawn $sim/outils/postes.sh entrer maitre su - achour -c "script -qfec \"export LANG=C.UTF-8 TERM=xterm; cd /media/achour/sarra && bash $script\" /dev/null"
expect_before {
  -re {password for ([a-z]+):} {
    set u $expect_out(1,string)
    if {$u eq $faux && $faux_n < 3} { incr faux_n; send "mauvais\r"; exp_continue }
    send "$u-mdp\r"; exp_continue
  }
}
expect {
  "passe-t-il 5 secondes" { send "$rep_heure\r"; exp_continue }
  "au moment exact" { send "[clock format [expr {[clock seconds] + 2}] -format %H:%M:%S -timezone :Africa/Tunis]\r"; exp_continue }
  -re {[0-9]{2}:[0-9]{2}:[0-9]{2}  maitre } { if {$quitter} { set quitter 0; send "\r" }; exp_continue }
  "noeud04 maintenant" { send "o\r"; exp_continue }
  "revenir au menu..." { send "\r"; exp_continue }
  -re {puis Entr..?e : $} {
    if {[llength $etapes] == 0} { send "0\r"; expect eof; exit 0 }
    set e [lindex $etapes 0]; set etapes [lrange $etapes 1 end]
    send "$e\r"; exp_continue
  }
  timeout { puts "\n### DÉLAI DÉPASSÉ"; exit 2 }
  eof { exit 0 }
}
FIN_PILOTER

ecrire tests/voir.sh << 'FIN_VOIR'
#!/bin/bash
# voir.sh JOURNAL : sortie lisible, sans menu ni couleurs
sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' "$1" | tr -d '\r' | grep -v '^  [0-9]  \|^$\|Cluster ESSAI\|Numéro\|Photo de\|^spawn'
FIN_VOIR

ecrire tests/couper.sh << 'FIN_COUPER'
#!/bin/bash
# couper.sh POSTE [POURCENT] [DOSSIER] : coupure de courant simulée pendant une installation.
# Attend que l'installation apt de POSTE atteigne POURCENT % (défaut 30), lu dans ~/DOSSIER/apt_statut.txt
# (défaut seance6 ; fichier écrit par racine.sh), puis éteint le poste d'un coup.
# Ensuite : outils/postes.sh allumer POSTE
S=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
P=${1:?usage : couper.sh POSTE [POURCENT] [DOSSIER]}; SEUIL=${2:-30}; D=${3:-seance6}
declare -A COMPTE=([maitre]=achour [noeud01]=amara [noeud02]=touati [noeud03]=maalla [noeud04]=bhouri)
U=${COMPTE[$P]:-}; [ -n "$U" ] || { echo "poste inconnu : $P"; exit 1; }
F=$S/postes/$P/home/$U/$D/apt_statut.txt
for _ in $(seq 1 600); do
  pc=$(awk -F: '$1 == "pmstatus" { p = $3 } END { printf "%d", p }' "$F" 2>/dev/null)
  if [ "${pc:-0}" -ge "$SEUIL" ]; then
    "$S/outils/postes.sh" eteindre "$P"; echo "coupure de $P à $pc %"; exit 0
  fi
  sleep 1
done
echo "pas de coupure : $SEUIL % non atteint en 10 min"; exit 1
FIN_COUPER

echo "outils écrits dans $SIM"
}

base() {
  local t
  for t in mmdebstrap expect zstd shellcheck ip; do command -v "$t" > /dev/null || break; t=; done
  if [ -n "$t" ]; then
    apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
      iproute2 mmdebstrap debian-archive-keyring openssh-client expect shellcheck arch-test zstd > /dev/null || return 1
  fi
  mkdir -p "$SIM"
  if [ ! -f "$SIM/base13.tar" ]; then
    mmdebstrap --variant=standard --format=tar \
      --include=openssh-server,sudo,ifupdown,iproute2,iputils-ping,systemd-timesyncd,smartmontools,locales \
      trixie "$SIM/base13.tar.part" http://deb.debian.org/debian > "$SIM/mmdebstrap.log" 2>&1 \
      && mv "$SIM/base13.tar.part" "$SIM/base13.tar" || { echo "échec de mmdebstrap : voir $SIM/mmdebstrap.log"; return 1; }
  fi
  rm -rf "$SIM/base"; mkdir -p "$SIM/base" && tar -C "$SIM/base" -xf "$SIM/base13.tar" && echo "image Debian 13 prête : $SIM/base"
}

depot() {
  local F=$SIM/fab D=$SIM/depot_test
  [ -d "$SIM/base" ] || { echo "image absente : lancer d'abord $0 base"; return 1; }
  rm -rf "$F" "$D"; cp -a "$SIM/base" "$F"
  printf '#!/bin/sh\nexit 101\n' > "$F/usr/sbin/policy-rc.d"; chmod 755 "$F/usr/sbin/policy-rc.d"
  rm -f "$F/etc/resolv.conf"; cp -L /etc/resolv.conf "$F/etc/resolv.conf"
  unshare --mount --fork bash -c "mount -t proc proc '$F/proc'; chroot '$F' env LC_ALL=C DEBIAN_FRONTEND=noninteractive bash -c '
    apt-get update && apt-get install -y apt-utils && apt-get clean &&
    apt-get install -y --download-only --no-install-recommends $P_COMMUNS $P_MAITRE $P_NOEUDS &&
    mkdir /depot && mv /var/cache/apt/archives/*.deb /depot/ && cd /depot &&
    apt-ftparchive packages . > Packages && gzip -9kf Packages && xz -kf Packages &&
    apt-ftparchive -o APT::FTPArchive::Release::Origin=ESSAI-cluster -o APT::FTPArchive::Release::Label=depot-local release . > /tmp/Release &&
    mv /tmp/Release Release && sha256sum *.deb Packages Packages.gz Packages.xz Release > SHA256SUMS'" > "$SIM/depot.log" 2>&1 \
    || { echo "échec du dépôt de test : voir $SIM/depot.log"; return 1; }
  mv "$F/depot" "$D" && echo '# Dépôt de test' > "$D/LISEZMOI.md" && rm -rf "$F"
  echo "dépôt de test prêt : $D ($(ls "$D"/*.deb | wc -l) paquets)"
}

case "$ACTION" in
  installer) installer ;;
  base) base ;;
  depot) depot ;;
  tout) installer && base && depot && echo "suite : $SIM/outils/postes.sh construire && $SIM/outils/postes.sh demarrer" ;;
  *) sed -n '2,40p' "$0"; exit 1 ;;
esac
