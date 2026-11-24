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
