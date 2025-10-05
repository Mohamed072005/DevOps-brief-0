#!/bin/bash
################################################################################
# SysMonitor Pro - Système de Logging
################################################################################

# Couleurs pour l'affichage terminal
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

################################################################################
# Fonction: log_with_level
# Description: Fonction générique de logging avec niveau
# Arguments:
#   $1 - Niveau (DEBUG, INFO, WARNING, ERROR, CRITICAL)
#   $2 - Message
################################################################################
log_with_level() {
    local level="$1"
    local message="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local log_file="${LOG_FILE:-./sysmonitor.log}"
    
    # Détermination de la couleur selon le niveau
    local color=""
    case "$level" in
        DEBUG)    color="$CYAN" ;;
        INFO)     color="$BLUE" ;;
        WARNING)  color="$YELLOW" ;;
        ERROR)    color="$RED" ;;
        CRITICAL) color="$MAGENTA" ;;
        SUCCESS)  color="$GREEN" ;;
        *)        color="$NC" ;;
    esac
    
    # Format du message
    local formatted_message="[$timestamp] [$level] $message"
    
    # Affichage avec couleur sur terminal
    echo -e "${color}${formatted_message}${NC}"
    
    # Écriture dans le fichier de log
    echo "$formatted_message" >> "$log_file"
    
    # Envoi vers syslog pour niveaux critiques
    if [[ "$level" == "CRITICAL" || "$level" == "ERROR" ]] && [[ "${ENABLE_SYSLOG:-false}" == "true" ]]; then
        logger -t "SysMonitor" -p local0.err "$message"
    fi
    
    # Rotation du log si nécessaire
    if [[ -f "$log_file" ]]; then
        local log_size=$(stat -f%z "$log_file" 2>/dev/null || stat -c%s "$log_file" 2>/dev/null || echo 0)
        if [[ $log_size -gt ${LOG_MAX_SIZE:-10485760} ]]; then
            mv "$log_file" "${log_file}.old"
            touch "$log_file"
        fi
    fi
}

################################################################################
# Fonctions de logging par niveau
################################################################################

log_debug() {
    [[ "${LOG_LEVEL:-INFO}" == "DEBUG" ]] && log_with_level "DEBUG" "$1"
}

log_info() {
    log_with_level "INFO" "$1"
}

log_warning() {
    log_with_level "WARNING" "$1"
}

log_error() {
    log_with_level "ERROR" "$1"
}

log_critical() {
    log_with_level "CRITICAL" "$1"
}

log_success() {
    log_with_level "SUCCESS" "$1"
}

################################################################################
# Fonction: init_logging
# Description: Initialise le système de logging
################################################################################
init_logging() {
    local log_dir=$(dirname "${LOG_FILE}")
    
    # Création du répertoire de logs si nécessaire
    if [[ ! -d "$log_dir" ]]; then
        mkdir -p "$log_dir"
    fi
    
    # Création du fichier de log si nécessaire
    if [[ ! -f "${LOG_FILE}" ]]; then
        touch "${LOG_FILE}"
    fi
    
    log_info "Système de logging initialisé"
}