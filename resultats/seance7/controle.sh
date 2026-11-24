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
