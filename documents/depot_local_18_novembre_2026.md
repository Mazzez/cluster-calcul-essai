# Dépôt local du cluster : kit de téléchargement

Kit préparé le 18 novembre 2026, mis à jour le 22 novembre 2026.

Le cluster n'a pas accès à Internet, et ses postes n'ont aucune source de logiciels. Ce kit prépare, sur un autre ordinateur, le **dépôt local** : un dossier de paquets Debian que le maître servira ensuite aux postes.

## Contenu du dépôt

426 paquets Debian 13.8, 305 Mo, dépendances comprises :

- **Pour tous les postes** : chrony (heure commune), MUNGE et commandes Slurm, rsync, iperf3, stress-ng, lm-sensors, smartmontools ; R 4.5.0 avec r-recommended, foreach, doParallel, future et future.apply ; Python 3.13 avec numpy, scipy, pandas, scikit-learn et joblib ; JAGS 4.3.2 avec rjags (modèles bayésiens, depuis R) ; Dask avec distributed (calcul parallèle en Python) ; GNU Octave 9.4 (proche de MATLAB).
- **Pour le maître** : serveur NFS, contrôleur Slurm (`slurmctld`), Ansible, Git, GNU Parallel ; Jupyter Notebook 6.4 avec les noyaux Python et R (IRkernel), et les commandes `jupyter kernelspec` et `jupyter nbconvert`.
- **Pour les nœuds** : client NFS (`nfs-common`), démon Slurm (`slurmd`).

Deux logiciels entraînent beaucoup de bibliothèques, que leurs paquets Debian exigent : stress-ng environ 45 Mo (Mesa, LLVM) et Octave environ 50 Mo (Qt, son, images), car le paquet Debian d'Octave contient aussi son interface graphique.

## Mise à jour du 22 novembre 2026

- Ajout de JAGS, Dask, Jupyter Notebook et GNU Octave.
- Passage à Debian 13.8, sortie le 21 novembre : 10 des paquets téléchargés le 19 novembre ont une nouvelle version, avec des corrections (curl, libevent, dnspython, rsync, Slurm).
- Sur la clé, il suffit de remplacer les fichiers du kit et de relancer le script. Il garde les 166 paquets inchangés, télécharge les 260 autres (98 Mo) et range les 10 anciennes versions dans le dossier `anciens`, à côté de `depot`. Ce dossier ne sert plus : on peut le supprimer.

## 1. Télécharger les paquets, sur un ordinateur relié à Internet

1. Copier le dossier `kit_depot` sur la clé USB.
2. Ouvrir un terminal dans ce dossier. Sur Mac : application Terminal, taper `cd ` (avec l'espace), glisser le dossier `kit_depot` dans la fenêtre, puis Entrée.
3. Taper `sh telecharger_depot.sh`.
4. Attendre le message « RÉUSSI : le dossier depot est complet (426 paquets vérifiés) », en une à deux minutes avec une bonne connexion. En cas d'échec, relancer la même commande : seuls les paquets manquants sont téléchargés.
5. Éjecter la clé proprement.

Chaque paquet est vérifié par son empreinte SHA-256, reprise de l'index officiel de Debian 13.8, dont la signature a été contrôlée à la préparation du kit.

## 2. Sur le maître, à la prochaine séance

Le script de la séance 6 s'en chargera. Le principe :

- copier le dossier `depot` dans `/srv/depot`, puis le vérifier : `cd /srv/depot && sha256sum -c --quiet SHA256SUMS` ;
- le déclarer à apt dans `/etc/apt/sources.list.d/depot.sources` :

```
Types: deb
URIs: file:/srv/depot
Suites: ./
Trusted: yes
```

- installer avec `sudo apt update`, puis `sudo apt install --no-install-recommends …` ;
- les nœuds y accéderont par le réseau du cluster, depuis le maître.

`Trusted: yes` évite de signer le dépôt avec une clé à nous : le réseau est isolé, et apt contrôle quand même l'empreinte de chaque paquet à l'installation.

Les postes ont été installés en Debian 13.7, depuis le DVD. À l'installation, apt met donc aussi à jour les rares bibliothèques que les paquets du dépôt exigent : `libpcre2-8-0` sur tous les postes, et `libevent-2.1-7t64` en plus sur le maître.

## Ce qui a été testé

- Le script, avec dash (un shell POSIX strict), avec bash en mode POSIX et avec la version d'awk du Mac. En partant de l'état exact de la clé après le 19 novembre : 166 paquets gardés, 260 téléchargés, 10 anciennes versions rangées dans `anciens`, puis `sha256sum -c` sans erreur. Relancé ensuite : rien à télécharger. Le 18 novembre, il avait aussi été testé avec `shasum`, l'outil d'empreintes du Mac, après une interruption et avec un fichier abîmé.
- Le contenu du dépôt a été calculé par apt lui-même, avec l'index complet de Debian 13.8 et l'état réel des postes : apt tient compte des versions, ce qui a fait apparaître les deux mises à jour de bibliothèques ci-dessus.
- L'installation sans réseau, sur un nœud simulé reconstruit avec les paquets des vrais nœuds : 286 paquets installés et 1 mis à jour pour un nœud ; 424 installés et 1 mis à jour pour tous les rôles réunis ; aucune erreur.
- Les nouveaux logiciels fonctionnent : JAGS (un modèle bayésien simple avec rjags, en 2 chaînes), Dask (calcul réparti sur 2 travailleurs), Octave (inversion d'une matrice 300 × 300), Jupyter Notebook (un carnet Python et un carnet R exécutés).
- Les logiciels déjà prévus marchent toujours : R (foreach et doParallel) et Python (validation croisée avec scikit-learn) ; rsync 3.5.0, Slurm 24.11.5, MUNGE, chrony, iperf3, stress-ng, Ansible, Git et GNU Parallel se lancent bien.
- Le maître, simulé à partir de la liste réelle de ses paquets (inventaire du 17 novembre) : 266 paquets à installer et 2 à mettre à jour, aucune dépendance manquante.
- chrony remplace `systemd-timesyncd`, qui est retiré automatiquement.
