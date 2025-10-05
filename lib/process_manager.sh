#!/bin/bash
################################################################################
# SysMonitor Pro - Module Gestion des Processus
################################################################################

################################################################################
# Fonction: list_top_processes
# Description: Liste les 10 processus les plus gourmands en CPU
################################################################################
list_top_processes() {
    log_info "Analyse des processus les plus gourmands..."
    
    log_info "Top 10 processus CPU:"
    ps aux --sort=-%cpu | head -11 | tail -10 | while read line; do
        local user=$(echo $line | awk '{print $1}')
        local pid=$(echo $line | awk '{print $2}')
        local cpu=$(echo $line | awk '{print $3}')
        local mem=$(echo $line | awk '{print $4}')
        local cmd=$(echo $line | awk '{for(i=11;i<=NF;i++) printf $i" "; print ""}' | cut -c1-40)
        
        log_info "  PID:$pid User:$user CPU:${cpu}% MEM:${mem}% CMD:$cmd"
    done
    
    log_info "Top 10 processus Mémoire:"
    ps aux --sort=-%mem | head -11 | tail -10 | while read line; do
        local user=$(echo $line | awk '{print $1}')
        local pid=$(echo $line | awk '{print $2}')
        local cpu=$(echo $line | awk '{print $3}')
        local mem=$(echo $line | awk '{print $4}')
        local cmd=$(echo $line | awk '{for(i=11;i<=NF;i++) printf $i" "; print ""}' | cut -c1-40)
        
        log_info "  PID:$pid User:$user CPU:${cpu}% MEM:${mem}% CMD:$cmd"
    done
}

################################################################################
# Fonction: find_zombie_processes
# Description: Détecte les processus zombies
################################################################################
find_zombie_processes() {
    log_info "Recherche de processus zombies..."
    
    local zombie_count=$(ps aux | awk '$8=="Z"' | wc -l)
    
    if [[ $zombie_count -gt 0 ]]; then
        log_warning "Détection de $zombie_count processus zombie(s)"
        
        ps aux | awk '$8=="Z"' | while read line; do
            local pid=$(echo $line | awk '{print $2}')
            local ppid=$(ps -o ppid= -p $pid 2>/dev/null | tr -d ' ')
            local cmd=$(echo $line | awk '{for(i=11;i<=NF;i++) printf $i" "; print ""}')
            
            log_warning "  Zombie PID:$pid PPID:$ppid CMD:$cmd"
        done
        
        if [[ $zombie_count -ge ${MAX_ZOMBIE_PROCESSES:-5} ]]; then
            log_critical "Nombre de zombies critique: $zombie_count (seuil: ${MAX_ZOMBIE_PROCESSES})"
        fi
    else
        log_success "Aucun processus zombie détecté"
    fi
}

################################################################################
# Fonction: monitor_specific_process
# Description: Surveille un processus spécifique
# Arguments:
#   $1 - Nom du processus
################################################################################
monitor_specific_process() {
    local process_name="$1"
    
    log_info "Surveillance du processus: $process_name"
    
    if pgrep -x "$process_name" > /dev/null; then
        local pid=$(pgrep -x "$process_name" | head -1)
        local cpu=$(ps -p $pid -o %cpu --no-headers | tr -d ' ')
        local mem=$(ps -p $pid -o %mem --no-headers | tr -d ' ')
        local rss=$(ps -p $pid -o rss --no-headers | tr -d ' ')
        
        log_success "Processus $process_name actif - PID:$pid CPU:${cpu}% MEM:${mem}% RSS:${rss}KB"
    else
        log_error "Processus $process_name non trouvé"
    fi
}

################################################################################
# Fonction: kill_problematic_process
# Description: Arrête un processus de manière sécurisée
# Arguments:
#   $1 - PID du processus
#   $2 - Force (optionnel: "force" pour SIGKILL)
################################################################################
kill_problematic_process() {
    local pid="$1"
    local force="${2:-normal}"
    
    if [[ ! "$pid" =~ ^[0-9]+$ ]]; then
        log_error "PID invalide: $pid"
        return 1
    fi
    
    if ! ps -p $pid > /dev/null 2>&1; then
        log_error "Processus $pid non trouvé"
        return 1
    fi
    
    local process_name=$(ps -p $pid -o comm --no-headers)
    
    log_warning "Tentative d'arrêt du processus: $process_name (PID: $pid)"
    
    if [[ "$force" == "force" ]]; then
        log_warning "Envoi de SIGKILL au processus $pid"
        kill -9 $pid
    else
        log_info "Envoi de SIGTERM au processus $pid"
        kill -15 $pid
        
        # Attente de 5 secondes
        sleep 5
        
        if ps -p $pid > /dev/null 2>&1; then
            log_warning "Processus toujours actif, envoi de SIGKILL"
            kill -9 $pid
        fi
    fi
    
    sleep 1
    
    if ps -p $pid > /dev/null 2>&1; then
        log_error "Échec de l'arrêt du processus $pid"
        return 1
    else
        log_success "Processus $pid arrêté avec succès"
        return 0
    fi
}