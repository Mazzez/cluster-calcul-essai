#!/bin/sh
# =====================================================================
#  telecharger_depot.sh - Cluster de calcul de l'ESSAI : dépôt local de logiciels
#
#  A lancer sur un ordinateur relié à Internet (Mac ou Linux), dans le dossier du kit :
#      sh telecharger_depot.sh
#
#  Télécharge depuis deb.debian.org les paquets Debian listés dans liste_depot.txt,
#  vérifie l'empreinte SHA-256 de chacun, puis prépare le dossier « depot »,
#  prêt à copier sur le maître. Relancer le script reprend là où il s'est arrêté.
#  Les paquets du dossier « depot » qui ne sont plus dans la liste (anciennes
#  versions) sont déplacés dans le dossier « anciens ».
# =====================================================================

set -u
ICI=$(cd "$(dirname "$0")" && pwd)
DEST="$ICI/depot"
ANCIENS="$ICI/anciens"
MIROIR="https://deb.debian.org/debian"
LISTE="$ICI/liste_depot.txt"

if ! command -v curl > /dev/null 2>&1; then
  echo "curl est introuvable : il faut curl pour télécharger les paquets."; exit 1
fi
if command -v sha256sum > /dev/null 2>&1; then
  empreinte() { sha256sum "$1" | cut -d ' ' -f 1; }
elif command -v shasum > /dev/null 2>&1; then
  empreinte() { shasum -a 256 "$1" | cut -d ' ' -f 1; }
else
  echo "Aucun outil pour vérifier les empreintes (sha256sum ou shasum)."; exit 1
fi
if [ ! -f "$LISTE" ]; then
  echo "Fichier liste_depot.txt introuvable : lancer le script dans le dossier du kit."; exit 1
fi

mkdir -p "$DEST" || { echo "Impossible de créer le dossier $DEST"; exit 1; }
total=$(wc -l < "$LISTE" | tr -d ' ')
mo=$(awk '{ s += $2 } END { printf "%d", s / 1000000 }' "$LISTE")
n=0; deja=0; nouveaux=0; echecs=0; ranges=0
echo "Dépôt local du cluster : $total paquets, environ $mo Mo, vers $DEST"

while read -r somme taille chemin; do
  n=$((n + 1))
  f=$(basename "$chemin")
  if [ -f "$DEST/$f" ] && [ "$(empreinte "$DEST/$f")" = "$somme" ]; then
    deja=$((deja + 1)); continue
  fi
  printf '[%3d/%d] %s\n' "$n" "$total" "$f"
  if curl -fsSL --retry 3 --connect-timeout 20 -o "$DEST/$f.part" "$MIROIR/$chemin" \
     && [ "$(empreinte "$DEST/$f.part")" = "$somme" ]; then
    mv "$DEST/$f.part" "$DEST/$f"; nouveaux=$((nouveaux + 1))
  else
    rm -f "$DEST/$f.part"; echecs=$((echecs + 1))
    echo "        ÉCHEC : $f (téléchargement interrompu ou empreinte différente)"
  fi
done < "$LISTE"

# Anciennes versions : rangées à part, jamais supprimées
for chemin in "$DEST"/*.deb; do
  [ -f "$chemin" ] || continue
  f=$(basename "$chemin")
  if ! awk -v f="$f" '{ k = split($3, p, "/"); if (p[k] == f) { t = 1; exit } } END { exit !t }' "$LISTE"; then
    mkdir -p "$ANCIENS" && mv "$chemin" "$ANCIENS/" && ranges=$((ranges + 1))
  fi
done

for fichier in Packages Packages.gz Packages.xz Release SHA256SUMS LISEZMOI.md; do
  [ -f "$ICI/$fichier" ] && cp "$ICI/$fichier" "$DEST/"
done

echo
echo "Paquets déjà présents et vérifiés : $deja ; téléchargés et vérifiés : $nouveaux ; échecs : $echecs"
if [ "$ranges" -gt 0 ]; then
  echo "Anciennes versions rangées dans le dossier anciens : $ranges"
fi
if [ "$echecs" -eq 0 ] && [ $((deja + nouveaux)) -eq "$total" ]; then
  echo "RÉUSSI : le dossier depot est complet ($total paquets vérifiés)."
else
  echo "ÉCHEC : relancer le script ; seuls les paquets manquants seront téléchargés."
  exit 1
fi
