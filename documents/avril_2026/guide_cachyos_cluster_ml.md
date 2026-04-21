# 🖥️ Guide d'Installation : Cluster ML avec CachyOS
### HP 280 G1 MT — Intel i3-4160 — 2 Go RAM

---

## 📋 Vue d'ensemble

```
1 PC Master  →  CachyOS + KDE + JupyterLab + Ray Head
7 PC Workers →  CachyOS Minimal (sans GUI) + Ray Worker
```

**Ce dont vous avez besoin avant de commencer :**
- Une clé USB (min. 8 Go)
- Un switch Ethernet avec 8 câbles RJ45
- Une connexion Internet (obligatoire pour l'installation en ligne de CachyOS)
- Environ 2h pour tout installer

---

## PHASE 1 — Préparation de la clé USB

### 1.1 Télécharger l'ISO CachyOS

Rendez-vous sur le site officiel :
```
https://cachyos.org/download
```
Téléchargez la version : **CachyOS KDE Plasma (x86_64)**

### 1.2 Créer la clé USB bootable

**Sur Windows** — avec Rufus :
1. Téléchargez Rufus : https://rufus.ie
2. Branchez votre clé USB
3. Dans Rufus :
   - **Device** → sélectionnez votre clé USB
   - **Boot selection** → choisissez l'ISO CachyOS
   - **Partition scheme** → GPT
   - Cliquez sur **START**

**Sur Linux** — avec la commande dd :
```bash
sudo dd if=cachyos-*.iso of=/dev/sdX bs=4M status=progress
# Remplacez /dev/sdX par votre clé (ex: /dev/sdb)
```

---

## PHASE 2 — Installation sur le PC MASTER

> Le Master est le PC principal depuis lequel vous allez coder et lancer vos projets ML.

### 2.1 Booter depuis la clé USB

1. Branchez la clé USB sur le PC Master
2. Démarrez le PC et appuyez sur **F9** (HP) pour le menu de boot
3. Sélectionnez votre clé USB
4. Choisissez **Boot CachyOS** dans le menu GRUB

### 2.2 Choisir l'architecture CPU

Au démarrage, CachyOS vous demande de choisir l'architecture.
Pour votre i3-4160 (Haswell), sélectionnez :

```
➡️  x86-64-v3  (Haswell et plus récent)
```

> C'est ici que CachyOS est supérieur : les paquets seront compilés
> spécifiquement pour votre processeur, offrant ~15-20% de gain de performance.

### 2.3 Lancer l'installeur Calamares

Une fois sur le bureau live :
1. Double-cliquez sur **"Install CachyOS"**
2. Choisissez la langue : **Français**
3. Choisissez le fuseau horaire : **Africa/Tunis**
4. Disposition du clavier : **French (fr)**

### 2.4 Partitionnement du disque (500 Go)

Choisissez **"Effacer le disque"** (installation propre) et configurez :

| Partition | Taille | Système de fichiers | Point de montage |
|-----------|--------|---------------------|------------------|
| EFI | 512 Mo | FAT32 | /boot/efi |
| SWAP | 8 Go | swap | swap |
| Racine (/) | Reste (~491 Go) | BTRFS | / |

> **Pourquoi BTRFS ?** CachyOS l'utilise par défaut, il permet les snapshots
> (sauvegardes instantanées du système) très utiles pour un environnement ML.

### 2.5 Créer l'utilisateur

```
Nom complet   : Cluster Admin
Nom d'utilisateur : admin
Mot de passe  : (choisissez un mot de passe fort)
Nom de la machine : master
☑️ Utiliser le même mot de passe pour root
```

### 2.6 Sélection des paquets

Dans l'écran de sélection, cochez :
- ✅ **KDE Plasma** (environnement de bureau)
- ✅ **Linux-cachyos** (kernel optimisé)
- ✅ **NetworkManager**
- ✅ **Bluetooth** (optionnel)

Cliquez sur **Installer**. L'installation dure ~20-30 minutes.

### 2.7 Redémarrer

Une fois l'installation terminée :
1. Cliquez sur **Redémarrer**
2. Retirez la clé USB quand demandé
3. Le PC démarre sur CachyOS !

---

## PHASE 3 — Installation sur les 7 PC WORKERS

> Les Workers sont des machines minimales sans interface graphique.
> Répétez ces étapes pour chacun des 7 PC.

### 3.1 Même départ que le Master

Répétez les étapes **2.1 et 2.2** (boot USB + choix x86-64-v3)

### 3.2 Partitionnement simplifié

| Partition | Taille | Système de fichiers |
|-----------|--------|---------------------|
| EFI | 512 Mo | FAT32 |
| SWAP | 6 Go | swap |
| / | Reste | BTRFS |

### 3.3 Créer l'utilisateur (IDENTIQUE sur tous les workers)

```
Nom d'utilisateur : worker
Mot de passe  : (même mot de passe sur tous pour simplifier)
Nom de la machine : worker1  (puis worker2, worker3... worker7)
```

> ⚠️ Le nom de la machine doit être DIFFÉRENT sur chaque worker (worker1, worker2, etc.)

### 3.4 Sélection des paquets — VERSION MINIMALE

Dans l'écran de sélection, cochez UNIQUEMENT :
- ✅ **Linux-cachyos**
- ✅ **NetworkManager**
- ❌ KDE Plasma (pas de bureau graphique → économise ~500 Mo RAM)
- ❌ Bluetooth

Cliquez sur **Installer**, puis redémarrez.

---

## PHASE 4 — Configuration réseau

> Cette étape connecte tous les PCs entre eux via le switch Ethernet.

### 4.1 Câblage physique

```
[Switch Ethernet 8 ports]
     |  |  |  |  |  |  |  |
    M  W1 W2 W3 W4 W5 W6 W7
```

Branchez chaque PC au switch avec un câble RJ45.

### 4.2 IPs statiques — Sur le MASTER

Ouvrez un terminal et éditez la configuration réseau :

```bash
sudo nano /etc/systemd/network/10-cluster.network
```

Collez ce contenu :
```ini
[Match]
Name=enp3s0

[Network]
Address=192.168.1.10/24
Gateway=192.168.1.1
DNS=8.8.8.8
```

Activez et redémarrez le réseau :
```bash
sudo systemctl enable --now systemd-networkd
sudo systemctl restart systemd-networkd
```

### 4.3 IPs statiques — Sur chaque WORKER

Faites de même sur chaque worker, en changeant uniquement l'adresse IP :

| Machine | Adresse IP |
|---------|------------|
| master  | 192.168.1.10 |
| worker1 | 192.168.1.11 |
| worker2 | 192.168.1.12 |
| worker3 | 192.168.1.13 |
| worker4 | 192.168.1.14 |
| worker5 | 192.168.1.15 |
| worker6 | 192.168.1.16 |
| worker7 | 192.168.1.17 |

### 4.4 Fichier /etc/hosts — Sur le MASTER

```bash
sudo nano /etc/hosts
```

Ajoutez :
```
192.168.1.10  master
192.168.1.11  worker1
192.168.1.12  worker2
192.168.1.13  worker3
192.168.1.14  worker4
192.168.1.15  worker5
192.168.1.16  worker6
192.168.1.17  worker7
```

Copiez ce fichier sur tous les workers :
```bash
for i in {1..7}; do
  scp /etc/hosts worker@192.168.1.1$i:/etc/hosts
done
```

### 4.5 Vérification du réseau

Depuis le Master, testez la connectivité :
```bash
for i in {1..7}; do ping -c 1 192.168.1.1$i && echo "✅ worker$i OK"; done
```

---

## PHASE 5 — Configuration SSH (accès sans mot de passe)

> Permet au Master de commander les Workers sans saisir de mot de passe.

### 5.1 Générer les clés SSH sur le Master

```bash
ssh-keygen -t rsa -b 4096 -C "cluster-master"
# Appuyez sur Entrée 3 fois (pas de passphrase)
```

### 5.2 Copier la clé sur chaque Worker

```bash
for i in {1..7}; do
  ssh-copy-id worker@192.168.1.1$i
done
```

### 5.3 Tester la connexion

```bash
# Doit se connecter SANS demander de mot de passe
ssh worker@worker1 "hostname && echo OK"
```

---

## PHASE 6 — Installation des outils ML

> À faire sur TOUTES les machines (master + workers).

### 6.1 Mise à jour du système

```bash
# Sur toutes les machines
sudo pacman -Syu --noconfirm
```

### 6.2 Installer Python et pip

```bash
sudo pacman -S python python-pip python-virtualenv --noconfirm
```

### 6.3 Créer l'environnement virtuel ML

```bash
python -m venv ~/ml-env
source ~/ml-env/bin/activate
```

### 6.4 Installer les librairies ML

```bash
pip install --upgrade pip
pip install ray[default] \
            scikit-learn \
            torch \
            torchvision \
            numpy \
            pandas \
            matplotlib \
            seaborn \
            xgboost \
            jupyterlab
```

> ⚠️ Installation de PyTorch CPU uniquement (pas de GPU sur vos machines)
> L'installation dure ~10-15 minutes selon la vitesse Internet.

### 6.5 Automatiser avec un script (recommandé)

Créez ce script sur le Master et copiez-le sur tous les workers :

```bash
# Créer le script
cat > ~/install_ml.sh << 'EOF'
#!/bin/bash
echo "🚀 Installation de l'environnement ML..."
sudo pacman -S python python-pip python-virtualenv --noconfirm
python -m venv ~/ml-env
source ~/ml-env/bin/activate
pip install --upgrade pip
pip install ray[default] scikit-learn torch numpy pandas jupyterlab xgboost
echo "✅ Installation terminée sur $(hostname)"
EOF

chmod +x ~/install_ml.sh

# Copier et exécuter sur tous les workers
for i in {1..7}; do
  scp ~/install_ml.sh worker@192.168.1.1$i:~/
  ssh worker@192.168.1.1$i "bash ~/install_ml.sh"
done
```

---

## PHASE 7 — Démarrer le Cluster Ray

### 7.1 Lancer le nœud Head sur le MASTER

```bash
source ~/ml-env/bin/activate
ray start --head --port=6379 --dashboard-host=0.0.0.0
```

Vous verrez :
```
✅ Ray runtime started.
    Head node IP: 192.168.1.10:6379
    Dashboard URL: http://192.168.1.10:8265
```

### 7.2 Connecter les Workers au cluster

```bash
# Depuis le master, démarrer Ray sur tous les workers automatiquement
for i in {1..7}; do
  ssh worker@192.168.1.1$i \
    "source ~/ml-env/bin/activate && ray start --address='192.168.1.10:6379'"
done
```

### 7.3 Vérifier le cluster

```bash
source ~/ml-env/bin/activate
python -c "
import ray
ray.init(address='auto')
print(ray.cluster_resources())
"
```

Résultat attendu :
```python
{
  'CPU': 32.0,        # 8 machines × 4 threads
  'memory': 14.5e9,   # ~14.5 Go RAM total
  'node:192.168.1.10': 1.0,
  'node:192.168.1.11': 1.0,
  ...
}
```

### 7.4 Lancer JupyterLab sur le Master

```bash
source ~/ml-env/bin/activate
jupyter lab --ip=0.0.0.0 --port=8888 --no-browser
```

Accédez depuis n'importe quel PC du réseau :
```
http://192.168.1.10:8888
```

---

## PHASE 8 — Script de démarrage automatique

> Pour ne pas avoir à tout relancer manuellement à chaque redémarrage.

```bash
# Créer le script de démarrage du cluster
cat > ~/start_cluster.sh << 'EOF'
#!/bin/bash
echo "🚀 Démarrage du Cluster ML..."

# Activer l'environnement
source ~/ml-env/bin/activate

# Démarrer le Master
ray start --head --port=6379 --dashboard-host=0.0.0.0

# Démarrer les Workers
for i in {1..7}; do
  echo "  → Démarrage worker$i..."
  ssh worker@192.168.1.1$i \
    "source ~/ml-env/bin/activate && ray start --address='192.168.1.10:6379'" &
done

wait
echo "✅ Cluster prêt ! Ressources disponibles :"
python -c "import ray; ray.init(address='auto'); print(ray.cluster_resources())"

# Lancer JupyterLab
echo "📓 JupyterLab : http://192.168.1.10:8888"
jupyter lab --ip=0.0.0.0 --port=8888
EOF

chmod +x ~/start_cluster.sh
```

Pour démarrer tout le cluster en une seule commande :
```bash
./start_cluster.sh
```

---

## PHASE 9 — Votre premier projet ML distribué

Copiez ce code dans JupyterLab pour tester le cluster :

```python
import ray
from ray import tune
from sklearn.ensemble import RandomForestClassifier
from sklearn.datasets import make_classification
from sklearn.model_selection import train_test_split
import numpy as np

# Connexion au cluster
ray.init(address='auto')
print("✅ Ressources du cluster :", ray.cluster_resources())

# Générer un dataset de test
X, y = make_classification(n_samples=10000, n_features=20, random_state=42)
X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2)

# Mettre les données en mémoire partagée (accessible par tous les workers)
X_train_ref = ray.put(X_train)
y_train_ref = ray.put(y_train)
X_test_ref  = ray.put(X_test)
y_test_ref  = ray.put(y_test)

# Fonction d'entraînement distribuée
@ray.remote
def train_and_evaluate(n_estimators, max_depth, X_train, y_train, X_test, y_test):
    model = RandomForestClassifier(
        n_estimators=n_estimators,
        max_depth=max_depth,
        random_state=42
    )
    model.fit(X_train, y_train)
    score = model.score(X_test, y_test)
    return {"n_estimators": n_estimators, "max_depth": max_depth, "accuracy": score}

# Lancer 7 entraînements EN PARALLÈLE (1 par worker)
configs = [
    (50, 5), (100, 5), (150, 5),
    (50, 10), (100, 10), (150, 10),
    (200, 8)
]

print("🏃 Entraînement en parallèle sur", len(configs), "workers...")
futures = [
    train_and_evaluate.remote(n, d, X_train_ref, y_train_ref, X_test_ref, y_test_ref)
    for n, d in configs
]

results = ray.get(futures)

# Afficher les résultats
print("\n📊 Résultats :")
for r in sorted(results, key=lambda x: x['accuracy'], reverse=True):
    print(f"  n_estimators={r['n_estimators']}, max_depth={r['max_depth']} → Accuracy: {r['accuracy']:.4f}")
```

---

## 🔧 Commandes utiles

```bash
# Statut du cluster
ray status

# Arrêter le cluster
ray stop  # sur chaque machine, ou :
for i in {1..7}; do ssh worker@192.168.1.1$i "ray stop"; done
ray stop

# Dashboard Ray (dans le navigateur)
http://192.168.1.10:8265

# Mettre à jour le système
sudo pacman -Syu

# Voir l'utilisation des ressources
htop
```

---

## ⚠️ Problèmes courants

| Problème | Solution |
|----------|----------|
| Worker ne se connecte pas | Vérifiez le pare-feu : `sudo ufw allow 6379` |
| RAM insuffisante | Ajoutez du swap : `sudo fallocate -l 8G /swapfile` |
| PyTorch trop lent | Normal en CPU, utilisez des datasets de taille raisonnable (< 5 Go) |
| JupyterLab inaccessible | Vérifiez que le port 8888 est ouvert sur le Master |
| SSH demande un mot de passe | Répétez l'étape 5.2 pour ce worker |

---

*Guide rédigé pour HP 280 G1 MT — Intel i3-4160 — Ubuntu → CachyOS ML Cluster*
