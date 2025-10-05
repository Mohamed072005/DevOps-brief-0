#!/bin/bash
################################################################################
# SysMonitor Pro - Module Utilitaires Réseau
################################################################################

################################################################################
# Fonction: check_network_connectivity
# Description: Teste la connectivité internet
################################################################################
check_network_connectivity() {
    log_info "Test de connectivité réseau..."
    
    local test_hosts="${NETWORK_TEST_HOSTS:-8.8.8.8,1.1.1.1}"
    local timeout="${NETWORK_TEST_TIMEOUT:-5}"
    local failed_hosts=()
    
    IFS=',' read -ra HOSTS <<< "$test_hosts"
    
    for host in "${HOSTS[@]}"; do
        host=$(echo "$host" | xargs)
        
        if ping -c 1 -W $timeout "$host" &>/dev/null; then
            log_success "Connectivité OK vers $host"
        else
            log_error "Échec de connexion vers $host"
            failed_hosts+=("$host")
        fi
    done
    
    if [[ ${#failed_hosts[@]} -gt 0 ]]; then
        log_critical "Échec de connectivité vers: ${failed_hosts[*]}"
        return 1
    else
        log_success "Connectivité réseau: OK"
        return 0
    fi
}

################################################################################
# Fonction: monitor_network_interfaces
# Description: Surveille l'état des interfaces réseau
################################################################################
monitor_network_interfaces() {
    log_info "Surveillance des interfaces réseau..."
    
    if command -v ip &>/dev/null; then
        ip -br addr | while read interface state ip_addr; do
            if [[ "$state" == "UP" ]]; then
                log_success "Interface $interface: $state ($ip_addr)"
            else
                log_warning "Interface $interface: $state"
            fi
        done
    else
        # Fallback sur ifconfig
        ifconfig -a | grep "^[a-z]" | while read line; do
            local interface=$(echo $line | awk '{print $1}' | tr -d ':')
            log_info "Interface détectée: $interface"
        done
    fi
}

################################################################################
# Fonction: check_open_ports
# Description: Vérifie les ports ouverts
################################################################################
check_open_ports() {
    log_info "Scan des ports ouverts..."
    
    if command -v ss &>/dev/null; then
        local listening_count=$(ss -tuln | grep LISTEN | wc -l)
        log_info "Nombre de ports en écoute: $listening_count"
        
        log_info "Ports TCP en écoute:"
        ss -tuln | grep LISTEN | head -10 | while read line; do
            log_info "  $line"
        done
    elif command -v netstat &>/dev/null; then
        local listening_count=$(netstat -tuln | grep LISTEN | wc -l)
        log_info "Nombre de ports en écoute: $listening_count"
        
        log_info "Ports TCP en écoute:"
        netstat -tuln | grep LISTEN | head -10 | while read line; do
            log_info "  $line"
        done
    else
        log_warning "Commande ss/netstat non disponible"
    fi
}

################################################################################
# Fonction: monitor_network_traffic
# Description: Analyse le trafic réseau
################################################################################
monitor_network_traffic() {
    log_info "Analyse du trafic réseau..."
    
    # Statistiques des interfaces
    if [[ -f /proc/net/dev ]]; then
        cat /proc/net/dev | grep -v "Inter-|face" | grep ":" | while read line; do
            local interface=$(echo $line | awk -F: '{print $1}' | xargs)
            local rx_bytes=$(echo $line | awk '{print $2}')
            local tx_bytes=$(echo $line | awk '{print $10}')
            
            # Conversion en MB
            local rx_mb=$((rx_bytes / 1024 / 1024))
            local tx_mb=$((tx_bytes / 1024 / 1024))
            
            if [[ $rx_mb -gt 0 || $tx_mb -gt 0 ]]; then
                log_info "Interface $interface: RX=${rx_mb}MB TX=${tx_mb}MB"
            fi
        done
    fi
    
    # Connexions actives
    if command -v ss &>/dev/null; then
        local established=$(ss -tan | grep ESTAB | wc -l)
        log_info "Connexions établies: $established"
    fi
}