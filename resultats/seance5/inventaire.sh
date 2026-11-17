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
