#!/bin/bash
# ============================================================
#  CLUSTER ML — Script d'automatisation complet
#  À exécuter UNE SEULE FOIS depuis le PC MASTER
#  Pré-requis : CachyOS installé sur toutes les machines
#               + câbles Ethernet branchés au switch
# ============================================================

set -euo pipefail

# ─────────────────────────────────────────────
#  CONFIGURATION — modifiez ici si nécessaire
# ─────────────────────────────────────────────
MASTER_IP="192.168.1.10"
WORKER_USER="worker"
WORKER_PASSWORD="worker123"      # mot de passe temporaire pour ssh-copy-id
NUM_WORKERS=7
BASE_IP="192.168.1.1"            # les workers seront .11, .12, ... .17
VENV_PATH="$HOME/ml-env"
RAY_PORT=6379
JUPYTER_PORT=8888

# Couleurs pour les logs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

log_info()    { echo -e "${BLUE}[INFO]${NC}  $1"; }
log_ok()      { echo -e "${GREEN}[  OK]${NC}  $1"; }
log_warn()    { echo -e "${YELLOW}[WARN]${NC}  $1"; }
log_error()   { echo -e "${RED}[FAIL]${NC}  $1"; }
log_section() { echo -e "\n${CYAN}══════════════════════════════════════${NC}"; \
                echo -e "${CYAN}  $1${NC}"; \
                echo -e "${CYAN}══════════════════════════════════════${NC}"; }

# ─────────────────────────────────────────────
#  VÉRIFICATIONS PRÉLIMINAIRES
# ─────────────────────────────────────────────
check_prerequisites() {
    log_section "VÉRIFICATIONS PRÉLIMINAIRES"

    # Vérifier qu'on est bien sur le master
    CURRENT_IP=$(hostname -I | awk '{print $1}')
    if [[ "$CURRENT_IP" != "$MASTER_IP" ]]; then
        log_warn "IP actuelle : $CURRENT_IP (attendu : $MASTER_IP)"
        log_warn "Vous semblez ne pas être sur le Master. Continuer quand même ? (o/n)"
        read -r answer
        [[ "$answer" != "o" ]] && exit 1
    fi

    # Vérifier les outils requis
    for tool in ssh ssh-keygen ssh-copy-id sshpass scp ping; do
        if ! command -v "$tool" &>/dev/null; then
            log_info "Installation de l'outil manquant : $tool"
            sudo pacman -S --noconfirm openssh sshpass 2>/dev/null || true
            break
        fi
    done

    log_ok "Pré-requis vérifiés"
}

# ─────────────────────────────────────────────
#  ÉTAPE 1 — PING des workers
# ─────────────────────────────────────────────
step1_ping_workers() {
    log_section "ÉTAPE 1 — Vérification réseau (ping)"
    REACHABLE=()
    UNREACHABLE=()

    for i in $(seq 1 $NUM_WORKERS); do
        IP="${BASE_IP}${i}"
        if ping -c 1 -W 2 "$IP" &>/dev/null; then
            log_ok "worker$i ($IP) — joignable"
            REACHABLE+=("$i")
        else
            log_error "worker$i ($IP) — INJOIGNABLE"
            UNREACHABLE+=("$i")
        fi
    done

    if [[ ${#UNREACHABLE[@]} -gt 0 ]]; then
        log_warn "Workers injoignables : ${UNREACHABLE[*]}"
        log_warn "Vérifiez les câbles et les IPs. Continuer avec les machines accessibles ? (o/n)"
        read -r answer
        [[ "$answer" != "o" ]] && exit 1
    fi

    log_ok "${#REACHABLE[@]} workers accessibles sur $NUM_WORKERS"
    export REACHABLE
}

# ─────────────────────────────────────────────
#  ÉTAPE 2 — Clés SSH sans mot de passe
# ─────────────────────────────────────────────
step2_setup_ssh() {
    log_section "ÉTAPE 2 — Configuration SSH (sans mot de passe)"

    # Générer les clés si elles n'existent pas
    if [[ ! -f "$HOME/.ssh/id_rsa" ]]; then
        log_info "Génération des clés SSH..."
        ssh-keygen -t rsa -b 4096 -C "cluster-master" -N "" -f "$HOME/.ssh/id_rsa"
        log_ok "Clés SSH générées"
    else
        log_ok "Clés SSH déjà existantes"
    fi

    # Copier la clé sur chaque worker accessible
    for i in "${REACHABLE[@]}"; do
        IP="${BASE_IP}${i}"
        log_info "Copie de la clé SSH → worker$i ($IP)..."
        sshpass -p "$WORKER_PASSWORD" ssh-copy-id \
            -o StrictHostKeyChecking=no \
            "${WORKER_USER}@${IP}" 2>/dev/null \
            && log_ok "worker$i — clé SSH copiée" \
            || log_warn "worker$i — clé SSH déjà présente ou échec (ignoré)"
    done

    # Vérifier que SSH fonctionne sans mot de passe
    log_info "Vérification des connexions SSH..."
    for i in "${REACHABLE[@]}"; do
        IP="${BASE_IP}${i}"
        RESULT=$(ssh -o BatchMode=yes -o ConnectTimeout=5 \
            "${WORKER_USER}@${IP}" "hostname" 2>/dev/null) \
            && log_ok "worker$i — connexion SSH sans mot de passe ✓ (hostname: $RESULT)" \
            || log_warn "worker$i — connexion SSH sans mot de passe ÉCHOUÉE"
    done
}

# ─────────────────────────────────────────────
#  ÉTAPE 3 — Fichier /etc/hosts sur tous
# ─────────────────────────────────────────────
step3_configure_hosts() {
    log_section "ÉTAPE 3 — Configuration /etc/hosts"

    # Construire le fichier hosts
    HOSTS_CONTENT="127.0.0.1   localhost\n::1         localhost\n"
    HOSTS_CONTENT+="${MASTER_IP}  master\n"
    for i in $(seq 1 $NUM_WORKERS); do
        HOSTS_CONTENT+="${BASE_IP}${i}  worker${i}\n"
    done

    # Appliquer sur le master
    echo -e "$HOSTS_CONTENT" | sudo tee /etc/hosts > /dev/null
    log_ok "Master — /etc/hosts mis à jour"

    # Copier sur les workers
    TMPFILE=$(mktemp)
    echo -e "$HOSTS_CONTENT" > "$TMPFILE"

    for i in "${REACHABLE[@]}"; do
        IP="${BASE_IP}${i}"
        scp -o BatchMode=yes "$TMPFILE" "${WORKER_USER}@${IP}:/tmp/hosts_new" \
            && ssh -o BatchMode=yes "${WORKER_USER}@${IP}" \
               "sudo cp /tmp/hosts_new /etc/hosts && sudo chmod 644 /etc/hosts" \
            && log_ok "worker$i — /etc/hosts mis à jour" \
            || log_warn "worker$i — échec de la mise à jour /etc/hosts"
    done

    rm -f "$TMPFILE"
}

# ─────────────────────────────────────────────
#  ÉTAPE 4 — Mise à jour système sur tous
# ─────────────────────────────────────────────
step4_system_update() {
    log_section "ÉTAPE 4 — Mise à jour système (pacman -Syu)"
    log_warn "Cette étape peut prendre 10-20 minutes. Continuer ? (o/n)"
    read -r answer
    [[ "$answer" != "o" ]] && { log_info "Étape ignorée."; return; }

    # Mise à jour master
    log_info "Mise à jour du Master..."
    sudo pacman -Syu --noconfirm && log_ok "Master — système à jour" || log_warn "Master — erreur mise à jour"

    # Mise à jour workers en parallèle
    log_info "Mise à jour des Workers en parallèle..."
    PIDS=()
    for i in "${REACHABLE[@]}"; do
        IP="${BASE_IP}${i}"
        ssh -o BatchMode=yes "${WORKER_USER}@${IP}" \
            "sudo pacman -Syu --noconfirm" \
            > "/tmp/update_worker${i}.log" 2>&1 &
        PIDS+=($!)
        log_info "worker$i — mise à jour lancée en arrière-plan (PID: $!)"
    done

    # Attendre la fin de toutes les mises à jour
    for pid in "${PIDS[@]}"; do
        wait "$pid" && log_ok "Mise à jour terminée (PID: $pid)" \
                    || log_warn "Mise à jour échouée (PID: $pid) — voir /tmp/update_worker*.log"
    done

    log_ok "Toutes les mises à jour terminées"
}

# ─────────────────────────────────────────────
#  ÉTAPE 5 — Installation Python + paquets ML
# ─────────────────────────────────────────────

# Script d'installation à copier sur les workers
WORKER_INSTALL_SCRIPT='#!/bin/bash
set -e
echo "[worker] Installation Python et pip..."
sudo pacman -S --noconfirm python python-pip python-virtualenv

echo "[worker] Création de l environnement virtuel..."
python -m venv ~/ml-env
source ~/ml-env/bin/activate

echo "[worker] Installation des librairies ML..."
pip install --upgrade pip --quiet
pip install \
    "ray[default]" \
    scikit-learn \
    torch \
    torchvision \
    numpy \
    pandas \
    xgboost \
    --quiet

echo "[worker] Installation terminée sur $(hostname)"
'

step5_install_ml() {
    log_section "ÉTAPE 5 — Installation Python + librairies ML"
    log_warn "Cette étape prend ~15 minutes par machine. Les workers tournent en parallèle."
    log_warn "Continuer ? (o/n)"
    read -r answer
    [[ "$answer" != "o" ]] && { log_info "Étape ignorée."; return; }

    # Installer sur le Master (avec JupyterLab en plus)
    log_info "Installation sur le Master (+ JupyterLab)..."
    sudo pacman -S --noconfirm python python-pip python-virtualenv
    python -m venv "$VENV_PATH"
    source "$VENV_PATH/bin/activate"
    pip install --upgrade pip --quiet
    pip install \
        "ray[default]" \
        scikit-learn \
        torch \
        torchvision \
        numpy \
        pandas \
        xgboost \
        jupyterlab \
        matplotlib \
        seaborn \
        --quiet
    deactivate
    log_ok "Master — installation ML terminée"

    # Préparer et distribuer le script d'installation workers
    SCRIPT_PATH="/tmp/install_ml_worker.sh"
    echo "$WORKER_INSTALL_SCRIPT" > "$SCRIPT_PATH"
    chmod +x "$SCRIPT_PATH"

    PIDS=()
    for i in "${REACHABLE[@]}"; do
        IP="${BASE_IP}${i}"
        log_info "worker$i — installation lancée en arrière-plan..."
        scp -o BatchMode=yes "$SCRIPT_PATH" "${WORKER_USER}@${IP}:/tmp/install_ml_worker.sh"
        ssh -o BatchMode=yes "${WORKER_USER}@${IP}" "bash /tmp/install_ml_worker.sh" \
            > "/tmp/install_worker${i}.log" 2>&1 &
        PIDS+=($!)
    done

    # Attendre + reporter les résultats
    for idx in "${!PIDS[@]}"; do
        pid="${PIDS[$idx]}"
        i="${REACHABLE[$idx]}"
        if wait "$pid"; then
            log_ok "worker$i — installation ML terminée"
        else
            log_warn "worker$i — erreur (voir /tmp/install_worker${i}.log)"
        fi
    done

    rm -f "$SCRIPT_PATH"
}

# ─────────────────────────────────────────────
#  ÉTAPE 6 — Démarrage du cluster Ray
# ─────────────────────────────────────────────
step6_start_ray() {
    log_section "ÉTAPE 6 — Démarrage du cluster Ray"

    # Arrêter une éventuelle instance Ray précédente
    source "$VENV_PATH/bin/activate"
    ray stop --force 2>/dev/null || true

    # Démarrer le nœud Head sur le Master
    log_info "Démarrage du nœud Head Ray sur le Master..."
    ray start --head --port=$RAY_PORT --dashboard-host=0.0.0.0 --quiet
    log_ok "Master — Ray Head démarré sur le port $RAY_PORT"

    # Connecter les workers
    log_info "Connexion des Workers au cluster..."
    for i in "${REACHABLE[@]}"; do
        IP="${BASE_IP}${i}"
        ssh -o BatchMode=yes "${WORKER_USER}@${IP}" \
            "source ~/ml-env/bin/activate && ray stop --force 2>/dev/null; \
             ray start --address='${MASTER_IP}:${RAY_PORT}' --quiet" \
            && log_ok "worker$i — connecté au cluster Ray" \
            || log_warn "worker$i — échec connexion Ray"
    done

    # Vérifier les ressources totales
    sleep 3
    log_info "Ressources totales du cluster :"
    python -c "
import ray, json
ray.init(address='auto', ignore_reinit_error=True)
res = ray.cluster_resources()
cpu = int(res.get('CPU', 0))
mem_gb = round(res.get('memory', 0) / 1e9, 1)
nodes = len([k for k in res if k.startswith('node:')])
print(f'  CPU total   : {cpu} threads')
print(f'  RAM totale  : {mem_gb} Go')
print(f'  Nœuds actifs: {nodes} (master + workers)')
ray.shutdown()
"
    deactivate
}

# ─────────────────────────────────────────────
#  ÉTAPE 7 — JupyterLab + scripts de gestion
# ─────────────────────────────────────────────
step7_finalize() {
    log_section "ÉTAPE 7 — Finalisation"

    # Créer le script start_cluster.sh
    cat > "$HOME/start_cluster.sh" << STARTEOF
#!/bin/bash
# Démarrage rapide du cluster ML en une commande
set -e
MASTER_IP="${MASTER_IP}"
WORKER_USER="${WORKER_USER}"
BASE_IP="${BASE_IP}"
NUM_WORKERS=${NUM_WORKERS}
VENV_PATH="${VENV_PATH}"
RAY_PORT=${RAY_PORT}
JUPYTER_PORT=${JUPYTER_PORT}

echo "🚀 Démarrage du Cluster ML..."
source \$VENV_PATH/bin/activate

ray stop --force 2>/dev/null || true
ray start --head --port=\$RAY_PORT --dashboard-host=0.0.0.0 --quiet
echo "✅ Ray Head démarré"

for i in \$(seq 1 \$NUM_WORKERS); do
    IP="\${BASE_IP}\${i}"
    ssh -o BatchMode=yes -o ConnectTimeout=5 \${WORKER_USER}@\${IP} \
        "source ~/ml-env/bin/activate && ray stop --force 2>/dev/null; \
         ray start --address='\${MASTER_IP}:\${RAY_PORT}' --quiet" 2>/dev/null \
        && echo "  ✅ worker\${i} connecté" \
        || echo "  ⚠️  worker\${i} injoignable"
done

sleep 2
echo ""
echo "📊 Ressources disponibles :"
python -c "
import ray
ray.init(address='auto', ignore_reinit_error=True)
res = ray.cluster_resources()
cpu = int(res.get('CPU', 0))
mem_gb = round(res.get('memory', 0) / 1e9, 1)
nodes = len([k for k in res if k.startswith('node:')])
print(f'   CPU : {cpu} threads | RAM : {mem_gb} Go | Nœuds : {nodes}')
ray.shutdown()
"

echo ""
echo "📓 Dashboard Ray  : http://\${MASTER_IP}:8265"
echo "📓 JupyterLab     : http://\${MASTER_IP}:\${JUPYTER_PORT}"
echo ""
jupyter lab --ip=0.0.0.0 --port=\${JUPYTER_PORT} --no-browser
STARTEOF
    chmod +x "$HOME/start_cluster.sh"
    log_ok "Script ~/start_cluster.sh créé"

    # Créer le script stop_cluster.sh
    cat > "$HOME/stop_cluster.sh" << STOPEOF
#!/bin/bash
# Arrêt propre du cluster
WORKER_USER="${WORKER_USER}"
BASE_IP="${BASE_IP}"
NUM_WORKERS=${NUM_WORKERS}
VENV_PATH="${VENV_PATH}"

echo "🛑 Arrêt du cluster..."
source \$VENV_PATH/bin/activate
for i in \$(seq 1 \$NUM_WORKERS); do
    IP="\${BASE_IP}\${i}"
    ssh -o BatchMode=yes -o ConnectTimeout=5 \${WORKER_USER}@\${IP} \
        "source ~/ml-env/bin/activate && ray stop --force" 2>/dev/null \
        && echo "  ✅ worker\${i} arrêté" \
        || echo "  ⚠️  worker\${i} injoignable"
done
ray stop --force
echo "✅ Cluster arrêté"
STOPEOF
    chmod +x "$HOME/stop_cluster.sh"
    log_ok "Script ~/stop_cluster.sh créé"

    # Créer le script status.sh
    cat > "$HOME/cluster_status.sh" << STATUSEOF
#!/bin/bash
# Vérification rapide du statut de chaque machine
WORKER_USER="${WORKER_USER}"
BASE_IP="${BASE_IP}"
NUM_WORKERS=${NUM_WORKERS}
MASTER_IP="${MASTER_IP}"
VENV_PATH="${VENV_PATH}"

echo "════════════════════════════════════"
echo "  STATUT DU CLUSTER ML"
echo "════════════════════════════════════"
echo -n "  master  ($MASTER_IP) : "
echo "en ligne (machine locale)"

for i in \$(seq 1 \$NUM_WORKERS); do
    IP="\${BASE_IP}\${i}"
    echo -n "  worker\${i} (\$IP)    : "
    if ping -c 1 -W 2 "\$IP" &>/dev/null; then
        LOAD=\$(ssh -o BatchMode=yes -o ConnectTimeout=3 \${WORKER_USER}@\${IP} \
            "uptime | awk -F'load average:' '{print \$2}' | cut -d, -f1 | xargs" 2>/dev/null)
        echo "en ligne | load: \${LOAD:-N/A}"
    else
        echo "INJOIGNABLE"
    fi
done

echo "════════════════════════════════════"
echo -n "  Ray cluster     : "
source \$VENV_PATH/bin/activate
python -c "
import ray
try:
    ray.init(address='auto', ignore_reinit_error=True, logging_level='error')
    res = ray.cluster_resources()
    cpu = int(res.get('CPU', 0))
    nodes = len([k for k in res if k.startswith('node:')])
    print(f'actif ({nodes} nœuds, {cpu} CPUs)')
    ray.shutdown()
except Exception:
    print('inactif (lancer ~/start_cluster.sh)')
" 2>/dev/null
deactivate
STATUSEOF
    chmod +x "$HOME/cluster_status.sh"
    log_ok "Script ~/cluster_status.sh créé"
}

# ─────────────────────────────────────────────
#  RÉCAPITULATIF FINAL
# ─────────────────────────────────────────────
print_summary() {
    log_section "INSTALLATION TERMINÉE"
    echo ""
    echo -e "  ${GREEN}Scripts disponibles sur le Master :${NC}"
    echo ""
    echo -e "  ${CYAN}./start_cluster.sh${NC}    → Démarre tout le cluster + JupyterLab"
    echo -e "  ${CYAN}./stop_cluster.sh${NC}     → Arrête proprement le cluster"
    echo -e "  ${CYAN}./cluster_status.sh${NC}   → Vérifie l'état de chaque machine"
    echo ""
    echo -e "  ${GREEN}URLs utiles (une fois le cluster démarré) :${NC}"
    echo ""
    echo -e "  ${CYAN}http://${MASTER_IP}:${JUPYTER_PORT}${NC}  → JupyterLab"
    echo -e "  ${CYAN}http://${MASTER_IP}:8265${NC}    → Dashboard Ray"
    echo ""
    echo -e "  ${YELLOW}Pour lancer le cluster dès maintenant :${NC}"
    echo -e "  ${CYAN}bash ~/start_cluster.sh${NC}"
    echo ""
}

# ─────────────────────────────────────────────
#  MENU PRINCIPAL
# ─────────────────────────────────────────────
main() {
    clear
    echo -e "${CYAN}"
    echo "  ╔════════════════════════════════════════╗"
    echo "  ║   CLUSTER ML — Configuration complète  ║"
    echo "  ║   CachyOS · Ray · scikit-learn · PyTorch║"
    echo "  ╚════════════════════════════════════════╝"
    echo -e "${NC}"
    echo "  Ce script va configurer les $NUM_WORKERS workers depuis le Master."
    echo "  Chaque étape peut être ignorée si déjà faite."
    echo ""

    check_prerequisites
    step1_ping_workers
    step2_setup_ssh
    step3_configure_hosts
    step4_system_update
    step5_install_ml
    step6_start_ray
    step7_finalize
    print_summary
}

main "$@"
