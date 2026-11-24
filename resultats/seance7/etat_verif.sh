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
