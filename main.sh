#!/bin/bash

################################################################################
# SysMonitor Pro - Script Principal
# Description: Outil d'administration système complet pour surveillance et 
#              maintenance automatique d'un serveur Linux
# Auteur: Simplon Maghreb - Formation DevOps
# Version: 1.0
################################################################################

# Configuration stricte pour robustesse
set -e          # Arrêt en cas d'erreur
set -u          # Erreur sur variables non définies
set -o pipefail # Erreur dans les pipes

# Détermination du répertoire du script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Répertoires du projet
CONFIG_DIR="${SCRIPT_DIR}/config"
LIB_DIR="${SCRIPT_DIR}/lib"
REPORTS_DIR="${SCRIPT_DIR}/reports"
LOGS_DIR="${SCRIPT_DIR}/logs"

# Création des répertoires nécessaires
mkdir -p "$REPORTS_DIR" "$LOGS_DIR"

# Chargement des modules
source "${LIB_DIR}/logger.sh"
source "${LIB_DIR}/system_monitor.sh"
source "${LIB_DIR}/process_manager.sh"
source "${LIB_DIR}/service_checker.sh"
source "${LIB_DIR}/network_utils.sh"

# Chargement de la configuration
source "${CONFIG_DIR}/settings.conf"
source "${CONFIG_DIR}/thresholds.conf"

# Variables globales
TEMP_DIR=""
EXIT_CODE=0

################################################################################
# Fonction: cleanup
# Description: Nettoyage des ressources temporaires
################################################################################
cleanup() {
    log_info "Nettoyage en cours..."
    
    if [[ -n "$TEMP_DIR" && -d "$TEMP_DIR" ]]; then
        rm -rf "$TEMP_DIR"
        log_info "Répertoire temporaire supprimé: $TEMP_DIR"
    fi
    
    log_info "Nettoyage terminé"
    exit $EXIT_CODE
}

# Configuration du trap pour nettoyage automatique
trap cleanup EXIT INT TERM

################################################################################
# Fonction: display_banner
# Description: Affiche la bannière du programme
################################################################################
display_banner() {
    cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║                                                               ║
║                   SysMonitor Pro v1.0                         ║
║           Outil d'Administration Système Complet              ║
║                                                               ║
║                                                               ║
╚═══════════════════════════════════════════════════════════════╝
EOF
    echo ""
}

################################################################################
# Fonction: validate_prerequisites
# Description: Valide les prérequis système
# Retour: 0 si OK, 1 si erreur
################################################################################
validate_prerequisites() {
    log_info "Validation des prérequis système..."
    
    local required_commands=("grep" "awk" "sed" "ps" "systemctl" "df" "free" "top")
    local missing_commands=()
    
    # Vérification des commandes requises
    for cmd in "${required_commands[@]}"; do
        if ! command -v "$cmd" &> /dev/null; then
            missing_commands+=("$cmd")
        fi
    done
    
    if [[ ${#missing_commands[@]} -gt 0 ]]; then
        log_error "Commandes manquantes: ${missing_commands[*]}"
        return 1
    fi
    
    # Vérification des permissions root pour certaines opérations
    if [[ $EUID -ne 0 ]]; then
        log_warning "Script non exécuté en root - certaines fonctionnalités limitées"
    fi
    
    # Vérification de l'existence des fichiers de configuration
    if [[ ! -f "${CONFIG_DIR}/settings.conf" ]]; then
        log_error "Fichier de configuration manquant: settings.conf"
        return 1
    fi
    
    if [[ ! -f "${CONFIG_DIR}/thresholds.conf" ]]; then
        log_error "Fichier de configuration manquant: thresholds.conf"
        return 1
    fi
    
    log_success "Prérequis validés avec succès"
    return 0
}

################################################################################
# Fonction: run_system_monitoring
# Description: Execute le monitoring système
################################################################################
run_system_monitoring() {
    log_info "=== Début du monitoring système ==="
    
    # Surveillance CPU
    monitor_cpu_usage
    
    # Surveillance mémoire
    monitor_memory_usage
    
    # Surveillance disque
    monitor_disk_space
    
    # Surveillance charge système
    monitor_system_load
    
    log_success "Monitoring système terminé"
}

################################################################################
# Fonction: run_process_monitoring
# Description: Execute le monitoring des processus
################################################################################
run_process_monitoring() {
    log_info "=== Début du monitoring des processus ==="
    
    # Liste des processus gourmands
    list_top_processes
    
    # Détection des processus zombies
    find_zombie_processes
    
    # Surveillance des processus critiques
    if [[ -n "${CRITICAL_PROCESSES:-}" ]]; then
        IFS=',' read -ra PROCESSES <<< "$CRITICAL_PROCESSES"
        for process in "${PROCESSES[@]}"; do
            monitor_specific_process "$process"
        done
    fi
    
    log_success "Monitoring des processus terminé"
}

################################################################################
# Fonction: run_service_monitoring
# Description: Execute le monitoring des services
################################################################################
run_service_monitoring() {
    log_info "=== Début du monitoring des services ==="
    
    # Vérification des services critiques
    check_critical_services
    
    # Analyse des logs de services
    check_service_logs
    
    log_success "Monitoring des services terminé"
}

################################################################################
# Fonction: run_network_monitoring
# Description: Execute le monitoring réseau
################################################################################
run_network_monitoring() {
    log_info "=== Début du monitoring réseau ==="
    
    # Test de connectivité
    check_network_connectivity
    
    # État des interfaces réseau
    monitor_network_interfaces
    
    # Scan des ports ouverts
    check_open_ports
    
    # Analyse du trafic réseau
    monitor_network_traffic
    
    log_success "Monitoring réseau terminé"
}

################################################################################
# Fonction: generate_report
# Description: Génère le rapport HTML final
################################################################################
generate_report() {
    log_info "Génération du rapport système..."
    
    local report_file="${REPORTS_DIR}/system_report_$(date +%Y%m%d_%H%M%S).html"
    
    # Génération du rapport via le module system_monitor
    generate_system_report "$report_file"
    
    log_success "Rapport généré: $report_file"
}

################################################################################
# Fonction: display_usage
# Description: Affiche l'aide d'utilisation
################################################################################
display_usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Options:
    -h, --help              Affiche cette aide
    -v, --verbose           Mode verbeux
    -s, --system-only       Monitoring système uniquement
    -p, --processes-only    Monitoring processus uniquement
    -n, --network-only      Monitoring réseau uniquement
    -r, --no-report         Ne pas générer de rapport HTML
    
Exemples:
    $0                      # Monitoring complet
    $0 -s                   # Monitoring système seulement
    $0 -v                   # Mode verbeux activé
    
EOF
}

################################################################################
# Fonction: parse_arguments
# Description: Parse les arguments de la ligne de commande
################################################################################
parse_arguments() {
    MONITOR_SYSTEM=true
    MONITOR_PROCESSES=true
    MONITOR_SERVICES=true
    MONITOR_NETWORK=true
    GENERATE_REPORT=true
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                display_usage
                exit 0
                ;;
            -v|--verbose)
                LOG_LEVEL="DEBUG"
                shift
                ;;
            -s|--system-only)
                MONITOR_PROCESSES=false
                MONITOR_SERVICES=false
                MONITOR_NETWORK=false
                shift
                ;;
            -p|--processes-only)
                MONITOR_SYSTEM=false
                MONITOR_SERVICES=false
                MONITOR_NETWORK=false
                shift
                ;;
            -n|--network-only)
                MONITOR_SYSTEM=false
                MONITOR_PROCESSES=false
                MONITOR_SERVICES=false
                shift
                ;;
            -r|--no-report)
                GENERATE_REPORT=false
                shift
                ;;
            *)
                log_error "Option inconnue: $1"
                display_usage
                exit 1
                ;;
        esac
    done
}

################################################################################
# Fonction: main
# Description: Fonction principale du programme
################################################################################
main() {
    # Affichage de la bannière
    display_banner
    
    # Parse des arguments
    parse_arguments "$@"
    
    # Initialisation du logging
    log_info "Démarrage de SysMonitor Pro"
    log_info "Serveur: $(hostname)"
    log_info "Date: $(date '+%Y-%m-%d %H:%M:%S')"
    log_info "Utilisateur: $(whoami)"
    echo ""
    
    # Validation des prérequis
    if ! validate_prerequisites; then
        log_critical "Échec de la validation des prérequis"
        EXIT_CODE=1
        return 1
    fi
    
    echo ""
    
    # Création d'un répertoire temporaire
    TEMP_DIR=$(mktemp -d)
    log_info "Répertoire temporaire: $TEMP_DIR"
    
    echo ""
    
    # Exécution des modules de monitoring selon les options
    if [[ "$MONITOR_SYSTEM" == "true" ]]; then
        run_system_monitoring
        echo ""
    fi
    
    if [[ "$MONITOR_PROCESSES" == "true" ]]; then
        run_process_monitoring
        echo ""
    fi
    
    if [[ "$MONITOR_SERVICES" == "true" ]]; then
        run_service_monitoring
        echo ""
    fi
    
    if [[ "$MONITOR_NETWORK" == "true" ]]; then
        run_network_monitoring
        echo ""
    fi
    
    # Génération du rapport
    if [[ "$GENERATE_REPORT" == "true" ]]; then
        generate_report
        echo ""
    fi
    
    log_success "╔═══════════════════════════════════════════════════╗"
    log_success "║  Monitoring terminé avec succès                   ║"
    log_success "╚═══════════════════════════════════════════════════╝"
    
    return 0
}

# Exécution du programme principal
main "$@"