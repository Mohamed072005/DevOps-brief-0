#!/bin/bash
################################################################################
# SysMonitor Pro - Module Vérification des Services
################################################################################

################################################################################
# Fonction: check_critical_services
# Description: Vérifie l'état des services critiques
################################################################################
check_critical_services() {
    log_info "Vérification des services critiques..."
    
    local failed_services=()
    
    IFS=',' read -ra SERVICES <<< "${CRITICAL_SERVICES:-ssh,cron,rsyslog}"
    
    for service in "${SERVICES[@]}"; do
        # Nettoyage des espaces
        service=$(echo "$service" | xargs)
        
        if systemctl is-active --quiet "$service" 2>/dev/null; then
            log_success "Service $service: ACTIF"
        else
            log_error "Service $service: INACTIF"
            failed_services+=("$service")
            
            # Tentative de redémarrage si activé
            if [[ "${ENABLE_AUTO_RESTART:-true}" == "true" ]]; then
                restart_failed_service "$service"
            fi
        fi
    done
    
    if [[ ${#failed_services[@]} -gt 0 ]]; then
        log_critical "Services en échec: ${failed_services[*]}"
        return 1
    fi
    
    return 0
}

################################################################################
# Fonction: restart_failed_service
# Description: Redémarre un service en échec
# Arguments:
#   $1 - Nom du service
################################################################################
restart_failed_service() {
    local service="$1"
    local max_attempts=${MAX_RESTART_ATTEMPTS:-3}
    local attempt=0
    
    log_warning "Tentative de redémarrage du service: $service"
    
    while [[ $attempt -lt $max_attempts ]]; do
        attempt=$((attempt + 1))
        log_info "Tentative $attempt/$max_attempts pour $service"
        
        if [[ $EUID -eq 0 ]]; then
            systemctl restart "$service" 2>&1 | log_info
            sleep 2
            
            if systemctl is-active --quiet "$service"; then
                log_success "Service $service redémarré avec succès"
                return 0
            fi
        else
            log_warning "Permissions root requises pour redémarrer $service"
            return 1
        fi
    done
    
    log_error "Échec du redémarrage de $service après $max_attempts tentatives"
    return 1
}

################################################################################
# Fonction: check_service_logs
# Description: Analyse les logs des services pour détecter les erreurs
################################################################################
check_service_logs() {
    log_info "Analyse des logs de services..."
    
    if [[ $EUID -ne 0 ]]; then
        log_warning "Permissions root requises pour analyser les logs complets"
        return 1
    fi
    
    # Recherche d'erreurs récentes dans journalctl
    local error_count=$(journalctl --since "1 hour ago" -p err --no-pager 2>/dev/null | grep -c "^-- ")
    
    if [[ $error_count -gt 0 ]]; then
        log_warning "Détection de $error_count erreur(s) dans la dernière heure"
        
        # Affichage des 5 dernières erreurs
        log_info "Dernières erreurs:"
        journalctl --since "1 hour ago" -p err --no-pager -n 5 2>/dev/null | while read line; do
            log_info "  $line"
        done
    else
        log_success "Aucune erreur détectée dans les logs récents"
    fi
}

################################################################################
# Fonction: validate_service_config
# Description: Valide la configuration d'un service
# Arguments:
#   $1 - Nom du service
################################################################################
validate_service_config() {
    local service="$1"
    
    log_info "Validation de la configuration de $service..."
    
    if systemctl cat "$service" &>/dev/null; then
        log_success "Fichier de configuration $service trouvé"
        
        # Test de la syntaxe
        if systemctl show "$service" -p LoadState --value 2>/dev/null | grep -q "loaded"; then
            log_success "Configuration $service: VALIDE"
            return 0
        else
            log_error "Configuration $service: INVALIDE"
            return 1
        fi
    else
        log_error "Service $service non trouvé dans systemd"
        return 1
    fi
}