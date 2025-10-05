#!/bin/bash
################################################################################
# SysMonitor Pro - Module Monitoring Système
################################################################################

# Données de monitoring (variables globales)
declare -A SYSTEM_METRICS

################################################################################
# Fonction: monitor_cpu_usage
# Description: Surveille l'utilisation CPU
################################################################################
monitor_cpu_usage() {
    log_info "Surveillance de l'utilisation CPU..."
    
    # Récupération de l'utilisation CPU
    local cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
    
    # Si top ne fonctionne pas, utiliser mpstat ou alternative
    if [[ -z "$cpu_usage" ]]; then
        cpu_usage=$(grep 'cpu ' /proc/stat | awk '{usage=($2+$4)*100/($2+$4+$5)} END {print usage}')
    fi
    
    # Arrondi à l'entier
    cpu_usage=${cpu_usage%.*}
    
    SYSTEM_METRICS[cpu_usage]=$cpu_usage
    
    log_info "Utilisation CPU: ${cpu_usage}%"
    
    # Vérification des seuils
    if [[ $cpu_usage -ge ${CPU_CRITICAL_THRESHOLD:-90} ]]; then
        log_critical "CPU CRITIQUE: ${cpu_usage}% (seuil: ${CPU_CRITICAL_THRESHOLD}%)"
    elif [[ $cpu_usage -ge ${CPU_WARNING_THRESHOLD:-70} ]]; then
        log_warning "CPU ÉLEVÉ: ${cpu_usage}% (seuil: ${CPU_WARNING_THRESHOLD}%)"
    else
        log_success "CPU: ${cpu_usage}% - Normal"
    fi
}

################################################################################
# Fonction: monitor_memory_usage
# Description: Surveille la consommation mémoire
################################################################################
monitor_memory_usage() {
    log_info "Surveillance de la mémoire..."
    
    # Récupération des informations mémoire
    local mem_info=$(free -m | grep Mem)
    local mem_total=$(echo $mem_info | awk '{print $2}')
    local mem_used=$(echo $mem_info | awk '{print $3}')
    local mem_free=$(echo $mem_info | awk '{print $4}')
    local mem_available=$(echo $mem_info | awk '{print $7}')
    
    # Calcul du pourcentage
    local mem_percent=$((mem_used * 100 / mem_total))
    
    SYSTEM_METRICS[mem_total]=$mem_total
    SYSTEM_METRICS[mem_used]=$mem_used
    SYSTEM_METRICS[mem_percent]=$mem_percent
    
    log_info "Mémoire: ${mem_used}MB / ${mem_total}MB (${mem_percent}%)"
    
    # Vérification des seuils
    if [[ $mem_percent -ge ${MEMORY_CRITICAL_THRESHOLD:-90} ]]; then
        log_critical "MÉMOIRE CRITIQUE: ${mem_percent}% (seuil: ${MEMORY_CRITICAL_THRESHOLD}%)"
    elif [[ $mem_percent -ge ${MEMORY_WARNING_THRESHOLD:-75} ]]; then
        log_warning "MÉMOIRE ÉLEVÉE: ${mem_percent}% (seuil: ${MEMORY_WARNING_THRESHOLD}%)"
    else
        log_success "Mémoire: ${mem_percent}% - Normal"
    fi
    
    # Surveillance SWAP
    local swap_info=$(free -m | grep Swap)
    local swap_total=$(echo $swap_info | awk '{print $2}')
    local swap_used=$(echo $swap_info | awk '{print $3}')
    
    if [[ $swap_total -gt 0 ]]; then
        local swap_percent=$((swap_used * 100 / swap_total))
        SYSTEM_METRICS[swap_total]=$swap_total
        SYSTEM_METRICS[swap_used]=$swap_used
        SYSTEM_METRICS[swap_percent]=$swap_percent
        
        log_info "SWAP: ${swap_used}MB / ${swap_total}MB (${swap_percent}%)"
                
        if [[ $swap_percent -ge ${SWAP_CRITICAL_THRESHOLD:-80} ]]; then
            log_critical "SWAP CRITIQUE: ${swap_percent}%"
        elif [[ $swap_percent -ge ${SWAP_WARNING_THRESHOLD:-50} ]]; then
            log_warning "SWAP ÉLEVÉ: ${swap_percent}%"
        else
            log_success "SWAP: ${swap_percent}% - Normal"
        fi
    else
        log_info "Aucun espace SWAP détecté."
    fi
}

################################################################################
# Fonction: monitor_disk_space
# Description: Surveille l'espace disque
################################################################################
monitor_disk_space() {
    log_info "Surveillance de l'espace disque..."
    
    # Parcours de toutes les partitions
    while IFS= read -r line; do
        local filesystem=$(echo $line | awk '{print $1}')
        local size=$(echo $line | awk '{print $2}')
        local used=$(echo $line | awk '{print $3}')
        local available=$(echo $line | awk '{print $4}')
        local percent=$(echo $line | awk '{print $5}' | tr -d '%')
        local mountpoint=$(echo $line | awk '{print $6}')
        
        log_info "Partition $mountpoint: ${used} / ${size} (${percent}%)"
        
        # Vérification des seuils
        if [[ $percent -ge ${DISK_CRITICAL_THRESHOLD:-95} ]]; then
            log_critical "DISQUE CRITIQUE: $mountpoint à ${percent}%"
        elif [[ $percent -ge ${DISK_WARNING_THRESHOLD:-80} ]]; then
            log_warning "DISQUE ÉLEVÉ: $mountpoint à ${percent}%"
        else
            log_success "Disque $mountpoint: ${percent}% - Normal"
        fi
        
    done < <(df -h | grep -E '^/dev/' | grep -v tmpfs)
}

################################################################################
# Fonction: monitor_system_load
# Description: Surveille la charge système
################################################################################
monitor_system_load() {
    log_info "Surveillance de la charge système..."
    
    # Récupération du load average
    local load_avg=$(uptime | awk -F'load average:' '{print $2}' | awk '{print $1}' | tr -d ',')
    local cpu_count=$(nproc)
    
    SYSTEM_METRICS[load_avg]=$load_avg
    SYSTEM_METRICS[cpu_count]=$cpu_count
    
    log_info "Load Average: $load_avg (CPU: $cpu_count)"
    
    # Calcul du seuil basé sur le nombre de CPU
    local load_warning=$(echo "$cpu_count * ${LOAD_WARNING_MULTIPLIER:-1.5}" | bc)
    local load_critical=$(echo "$cpu_count * ${LOAD_CRITICAL_MULTIPLIER:-2.0}" | bc)
    
    # Comparaison (utilisation de awk pour les nombres décimaux)
    if awk -v load_value="$load_avg" -v critical="$load_critical" 'BEGIN {exit !(load_value >= critical)}'; then
        log_critical "CHARGE CRITIQUE: $load_avg (seuil: $load_critical)"
    elif awk -v load_value="$load_avg" -v warning="$load_warning" 'BEGIN {exit !(load_value >= warning)}'; then
        log_warning "CHARGE ÉLEVÉE: $load_avg (seuil: $load_warning)"
    else
        log_success "Charge système: $load_avg - Normal"
    fi
    
    # Nombre de processus
    local process_count=$(ps aux | wc -l)
    SYSTEM_METRICS[process_count]=$process_count
    log_info "Nombre de processus: $process_count"
}

################################################################################
# Fonction: generate_system_report
# Description: Génère le rapport HTML du système
# Arguments:
#   $1 - Chemin du fichier de rapport
################################################################################
generate_system_report() {
    local report_file="$1"
    
    cat > "$report_file" << 'EOF'
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>SysMonitor Pro - Rapport Système</title>
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }
        
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            padding: 20px;
            min-height: 100vh;
        }
        
        .container {
            max-width: 1200px;
            margin: 0 auto;
            background: white;
            border-radius: 15px;
            box-shadow: 0 20px 60px rgba(0,0,0,0.3);
            overflow: hidden;
        }
        
        .header {
            background: linear-gradient(135deg, #2c3e50 0%, #34495e 100%);
            color: white;
            padding: 40px;
            text-align: center;
        }
        
        .header h1 {
            font-size: 2.5em;
            margin-bottom: 10px;
            text-shadow: 2px 2px 4px rgba(0,0,0,0.3);
        }
        
        .header .subtitle {
            font-size: 1.2em;
            opacity: 0.9;
        }
        
        .header .meta {
            margin-top: 20px;
            font-size: 0.95em;
            opacity: 0.8;
        }
        
        .content {
            padding: 30px;
        }
        
        .section {
            background: #f8f9fa;
            border-radius: 10px;
            padding: 25px;
            margin-bottom: 25px;
            border-left: 5px solid #667eea;
            transition: transform 0.2s;
        }
        
        .section:hover {
            transform: translateX(5px);
        }
        
        .section h2 {
            color: #2c3e50;
            margin-bottom: 20px;
            font-size: 1.8em;
            border-bottom: 2px solid #667eea;
            padding-bottom: 10px;
        }
        
        .metric {
            display: flex;
            justify-content: space-between;
            padding: 15px;
            margin: 10px 0;
            background: white;
            border-radius: 8px;
            box-shadow: 0 2px 5px rgba(0,0,0,0.1);
        }
        
        .metric-label {
            font-weight: 600;
            color: #555;
        }
        
        .metric-value {
            font-weight: bold;
            font-size: 1.1em;
        }
        
        .status {
            display: inline-block;
            padding: 8px 20px;
            border-radius: 20px;
            font-weight: bold;
            font-size: 0.9em;
        }
        
        .status.success {
            background: #27ae60;
            color: white;
        }
        
        .status.warning {
            background: #f39c12;
            color: white;
        }
        
        .status.critical {
            background: #e74c3c;
            color: white;
        }
        
        .progress-bar {
            width: 100%;
            height: 25px;
            background: #ecf0f1;
            border-radius: 15px;
            overflow: hidden;
            margin-top: 10px;
        }
        
        .progress-fill {
            height: 100%;
            background: linear-gradient(90deg, #667eea 0%, #764ba2 100%);
            transition: width 0.3s ease;
            display: flex;
            align-items: center;
            justify-content: center;
            color: white;
            font-weight: bold;
        }
        
        .progress-fill.warning {
            background: linear-gradient(90deg, #f39c12 0%, #e67e22 100%);
        }
        
        .progress-fill.critical {
            background: linear-gradient(90deg, #e74c3c 0%, #c0392b 100%);
        }
        
        table {
            width: 100%;
            border-collapse: collapse;
            margin-top: 15px;
            background: white;
            border-radius: 8px;
            overflow: hidden;
        }
        
        th {
            background: #34495e;
            color: white;
            padding: 15px;
            text-align: left;
            font-weight: 600;
        }
        
        td {
            padding: 12px 15px;
            border-bottom: 1px solid #ecf0f1;
        }
        
        tr:hover {
            background: #f8f9fa;
        }
        
        .footer {
            background: #2c3e50;
            color: white;
            text-align: center;
            padding: 20px;
            font-size: 0.9em;
        }
        
        .alert-box {
            padding: 20px;
            margin: 15px 0;
            border-radius: 8px;
            border-left: 5px solid;
        }
        
        .alert-box.info {
            background: #d1ecf1;
            border-color: #0c5460;
            color: #0c5460;
        }
        
        .alert-box.warning {
            background: #fff3cd;
            border-color: #856404;
            color: #856404;
        }
        
        .alert-box.danger {
            background: #f8d7da;
            border-color: #721c24;
            color: #721c24;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>🖥️ SysMonitor Pro</h1>
            <div class="subtitle">Rapport de Surveillance Système</div>
            <div class="meta">
EOF

    # Ajout des métadonnées
    echo "                <strong>Généré le:</strong> $(date '+%Y-%m-%d %H:%M:%S')<br>" >> "$report_file"
    echo "                <strong>Serveur:</strong> $(hostname)<br>" >> "$report_file"
    echo "                <strong>Uptime:</strong> $(uptime -p 2>/dev/null || uptime | awk '{print $3,$4}')" >> "$report_file"
    
    cat >> "$report_file" << 'EOF'
            </div>
        </div>
        
        <div class="content">
EOF

    # Section Résumé Système
    cat >> "$report_file" << 'EOF'
            <div class="section">
                <h2>📊 Résumé Système</h2>
EOF

    # CPU
    local cpu_usage=${SYSTEM_METRICS[cpu_usage]:-0}
    local cpu_status="success"
    [[ $cpu_usage -ge ${CPU_CRITICAL_THRESHOLD:-90} ]] && cpu_status="critical"
    [[ $cpu_usage -ge ${CPU_WARNING_THRESHOLD:-70} ]] && cpu_status="warning"
    
    cat >> "$report_file" << EOF
                <div class="metric">
                    <span class="metric-label">Utilisation CPU</span>
                    <span class="metric-value status $cpu_status">${cpu_usage}%</span>
                </div>
                <div class="progress-bar">
                    <div class="progress-fill $cpu_status" style="width: ${cpu_usage}%">${cpu_usage}%</div>
                </div>
EOF

    # Mémoire
    local mem_percent=${SYSTEM_METRICS[mem_percent]:-0}
    local mem_used=${SYSTEM_METRICS[mem_used]:-0}
    local mem_total=${SYSTEM_METRICS[mem_total]:-0}
    local mem_status="success"
    [[ $mem_percent -ge ${MEMORY_CRITICAL_THRESHOLD:-90} ]] && mem_status="critical"
    [[ $mem_percent -ge ${MEMORY_WARNING_THRESHOLD:-75} ]] && mem_status="warning"
    
    cat >> "$report_file" << EOF
                <div class="metric">
                    <span class="metric-label">Utilisation Mémoire</span>
                    <span class="metric-value">${mem_used}MB / ${mem_total}MB</span>
                </div>
                <div class="progress-bar">
                    <div class="progress-fill $mem_status" style="width: ${mem_percent}%">${mem_percent}%</div>
                </div>
EOF

    # Load Average
    local load_avg=${SYSTEM_METRICS[load_avg]:-0}
    local cpu_count=${SYSTEM_METRICS[cpu_count]:-1}
    
    cat >> "$report_file" << EOF
                <div class="metric">
                    <span class="metric-label">Charge Système (Load Average)</span>
                    <span class="metric-value">$load_avg / $cpu_count CPU(s)</span>
                </div>
                
                <div class="metric">
                    <span class="metric-label">Nombre de Processus</span>
                    <span class="metric-value">${SYSTEM_METRICS[process_count]:-0}</span>
                </div>
            </div>
EOF

    # Section Disques
    cat >> "$report_file" << 'EOF'
            <div class="section">
                <h2>💾 Espace Disque</h2>
                <table>
                    <thead>
                        <tr>
                            <th>Partition</th>
                            <th>Taille</th>
                            <th>Utilisé</th>
                            <th>Disponible</th>
                            <th>Utilisation</th>
                            <th>Statut</th>
                        </tr>
                    </thead>
                    <tbody>
EOF

    while IFS= read -r line; do
        local filesystem=$(echo $line | awk '{print $1}')
        local size=$(echo $line | awk '{print $2}')
        local used=$(echo $line | awk '{print $3}')
        local available=$(echo $line | awk '{print $4}')
        local percent=$(echo $line | awk '{print $5}' | tr -d '%')
        local mountpoint=$(echo $line | awk '{print $6}')
        
        local disk_status="success"
        [[ $percent -ge ${DISK_CRITICAL_THRESHOLD:-95} ]] && disk_status="critical"
        [[ $percent -ge ${DISK_WARNING_THRESHOLD:-80} ]] && disk_status="warning"
        
        cat >> "$report_file" << EOF
                        <tr>
                            <td><strong>$mountpoint</strong></td>
                            <td>$size</td>
                            <td>$used</td>
                            <td>$available</td>
                            <td>
                                <div class="progress-bar">
                                    <div class="progress-fill $disk_status" style="width: ${percent}%">${percent}%</div>
                                </div>
                            </td>
                            <td><span class="status $disk_status">$(echo $disk_status | tr '[:lower:]' '[:upper:]')</span></td>
                        </tr>
EOF
    done < <(df -h | grep -E '^/dev/' | grep -v tmpfs)
    
    cat >> "$report_file" << 'EOF'
                    </tbody>
                </table>
            </div>
EOF

    # Section Processus
    cat >> "$report_file" << 'EOF'
            <div class="section">
                <h2>⚙️ Top 10 Processus</h2>
                <table>
                    <thead>
                        <tr>
                            <th>PID</th>
                            <th>Utilisateur</th>
                            <th>CPU %</th>
                            <th>MEM %</th>
                            <th>Commande</th>
                        </tr>
                    </thead>
                    <tbody>
EOF

    ps aux --sort=-%cpu | head -11 | tail -10 | while read line; do
        local user=$(echo $line | awk '{print $1}')
        local pid=$(echo $line | awk '{print $2}')
        local cpu=$(echo $line | awk '{print $3}')
        local mem=$(echo $line | awk '{print $4}')
        local cmd=$(echo $line | awk '{for(i=11;i<=NF;i++) printf $i" "; print ""}' | cut -c1-50)
        
        cat >> "$report_file" << EOF
                        <tr>
                            <td>$pid</td>
                            <td>$user</td>
                            <td><strong>$cpu%</strong></td>
                            <td>$mem%</td>
                            <td><code>$cmd</code></td>
                        </tr>
EOF
    done
    
    cat >> "$report_file" << 'EOF'
                    </tbody>
                </table>
            </div>
EOF

    # Section Services
    cat >> "$report_file" << 'EOF'
            <div class="section">
                <h2>🔧 État des Services Critiques</h2>
                <table>
                    <thead>
                        <tr>
                            <th>Service</th>
                            <th>État</th>
                            <th>Actif</th>
                        </tr>
                    </thead>
                    <tbody>
EOF

    IFS=',' read -ra SERVICES <<< "${CRITICAL_SERVICES:-ssh,cron}"
    for service in "${SERVICES[@]}"; do
        if systemctl is-active --quiet "$service" 2>/dev/null; then
            local status="success"
            local state="Actif"
            local active="Oui"
        else
            local status="critical"
            local state="Inactif"
            local active="Non"
        fi
        
        cat >> "$report_file" << EOF
                        <tr>
                            <td><strong>$service</strong></td>
                            <td><span class="status $status">$state</span></td>
                            <td>$active</td>
                        </tr>
EOF
    done
    
    cat >> "$report_file" << 'EOF'
                    </tbody>
                </table>
            </div>
            
            <div class="section">
                <h2>🌐 Information Réseau</h2>
EOF

    # Interfaces réseau
    ip -br addr 2>/dev/null | while read line; do
        local interface=$(echo $line | awk '{print $1}')
        local state=$(echo $line | awk '{print $2}')
        local ip=$(echo $line | awk '{print $3}' | cut -d'/' -f1)
        
        local status="success"
        [[ "$state" != "UP" ]] && status="warning"
        
        cat >> "$report_file" << EOF
                <div class="metric">
                    <span class="metric-label">Interface: $interface</span>
                    <span class="metric-value"><span class="status $status">$state</span> - $ip</span>
                </div>
EOF
    done
    
    cat >> "$report_file" << 'EOF'
            </div>
        </div>
        
        <div class="footer">
            <p>Généré par <strong>SysMonitor Pro v1.0</strong></p>
        </div>
    </div>
</body>
</html>
EOF

    log_success "Rapport HTML généré avec succès: $report_file"
}