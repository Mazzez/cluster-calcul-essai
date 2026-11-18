# Dépôt local du cluster : kit de téléchargement

Le cluster n'a pas accès à Internet, et ses postes n'ont aucune source de logiciels. Ce kit prépare, sur un autre ordinateur, le **dépôt local** : un dossier de paquets Debian que le maître servira ensuite aux postes.

## Contenu du dépôt

176 paquets Debian 13.7, 212 Mo, dépendances comprises :

- **Pour tous les postes** : chrony (heure commune), MUNGE et commandes Slurm, rsync, iperf3, stress-ng, lm-sensors, smartmontools ; R 4.5.0 avec r-recommended, foreach, doParallel, future et future.apply ; Python 3.13 avec numpy, scipy, pandas, scikit-learn et joblib.
- **Pour le maître** : serveur NFS, contrôleur Slurm (`slurmctld`), Ansible, Git, GNU Parallel.
- **Pour les nœuds** : client NFS (`nfs-common`), démon Slurm (`slurmd`).

stress-ng entraîne environ 45 Mo de bibliothèques graphiques (Mesa, LLVM) : le paquet Debian les exige.

## 1. Télécharger les paquets, sur un ordinateur relié à Internet

1. Copier le dossier `kit_depot` sur la clé USB.
2. Ouvrir un terminal dans ce dossier. Sur Mac : application Terminal, taper `cd ` (avec l'espace), glisser le dossier `kit_depot` dans la fenêtre, puis Entrée.
3. Taper `sh telecharger_depot.sh`.
4. Attendre le message « RÉUSSI : le dossier depot est complet (176 paquets vérifiés) », en une minute environ avec une bonne connexion. En cas d'échec, relancer la même commande : seuls les paquets manquants sont téléchargés.
5. Éjecter la clé proprement.

Chaque paquet est vérifié par son empreinte SHA-256, reprise de l'index officiel de Debian 13.7, dont la signature a été contrôlée à la préparation du kit.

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

## Ce qui a été testé

- Le script, avec un shell POSIX strict et avec `shasum`, l'outil d'empreintes du Mac : téléchargement complet, reprise après interruption, fichier abîmé détecté puis retéléchargé.
- L'installation sans réseau, sur un nœud simulé reconstruit avec exactement les 316 paquets des vrais nœuds : 149 paquets pour un nœud, 176 pour les deux rôles réunis, sans aucune erreur. R (calcul parallèle avec foreach et doParallel), Python (validation croisée avec scikit-learn), Slurm, chrony, NFS, iperf3, stress-ng et Ansible fonctionnent.
- Le maître, simulé à partir de la liste réelle de ses 1 431 paquets : 88 paquets à installer, aucune dépendance manquante.
- chrony remplace `systemd-timesyncd`, qui est retiré automatiquement.
