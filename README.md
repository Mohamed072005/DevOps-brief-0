# 🖥️ SysMonitor Pro

> Outil complet de surveillance et maintenance automatique pour serveurs Linux

[![Version](https://img.shields.io/badge/version-1.0-blue.svg)](https://github.com/simplon/sysmonitor-pro)
[![Bash](https://img.shields.io/badge/bash-4.0%2B-orange.svg)](https://www.gnu.org/software/bash/)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Linux%20%7C%20Unix-lightgrey.svg)](https://www.linux.org/)

---

## ⚠️ Compatibilité Système

**SysMonitor Pro fonctionne UNIQUEMENT sur Linux et Unix**

- ✅ **Supporté** : Ubuntu, Debian, CentOS, RHEL, Fedora, Arch Linux, Alpine
- ❌ **Non supporté** : Windows (natif), macOS
- ⚡ **Alternative Windows** : Utilisez WSL2 (Windows Subsystem for Linux)

---

## 📖 Description

**SysMonitor Pro** est un outil DevOps professionnel développé en Bash pour automatiser la surveillance et la maintenance des serveurs Linux. Il combine monitoring système, gestion des processus, vérification de services et analyse réseau dans une solution modulaire et extensible.

### 🎯 Fonctionnalités Principales

| Catégorie | Fonctionnalités |
|-----------|----------------|
| **💻 Système** | Surveillance CPU, Mémoire, Disque, Load Average |
| **⚙️ Processus** | Top processus, Détection zombies, Kill sécurisé |
| **🔧 Services** | Vérification systemd, Redémarrage auto, Analyse logs |
| **🌐 Réseau** | Test connectivité, État interfaces, Scan ports |
| **📊 Rapports** | Génération HTML automatique avec graphiques |

---

## 🚀 Installation Rapide

### Prérequis

```bash
# Système requis
- OS: Linux (noyau 2.6+) ou Unix
- Bash: Version 4.0 ou supérieure
- Permissions: sudo recommandé

# Vérifier votre système
bash --version  # Doit afficher >= 4.0
uname -s        # Doit afficher "Linux"
```

### Installation

```bash
# 1. Cloner le projet
git clone https://github.com/simplon/sysmonitor-pro.git
cd sysmonitor-pro

# 2. Rendre exécutable
chmod 755 main.sh
chmod 755 lib/*.sh

# 3. Premier lancement
sudo ./main.sh

# ⚡ Pour de meilleurs résultats, exécutez avec sudo
sudo ./main.sh
```

> **💡 Recommandation :** Pour accéder à toutes les fonctionnalités (redémarrage de services, analyse complète des logs, etc.), il est fortement recommandé d'exécuter SysMonitor Pro avec les privilèges root (`sudo`).

---

## 📋 Utilisation

### Commandes de Base

```bash
# Monitoring complet (recommandé avec sudo)
sudo ./main.sh

# Mode verbeux avec logs détaillés
sudo ./main.sh -v

# Monitoring système uniquement (CPU, RAM, Disque)
./main.sh --system-only

# Monitoring réseau uniquement
./main.sh --network-only

# Afficher l'aide
./main.sh --help
```

### Options Disponibles

| Option | Description |
|--------|-------------|
| `-h, --help` | Affiche l'aide |
| `-v, --verbose` | Mode verbeux avec logs détaillés |
| `-s, --system-only` | Monitoring système uniquement |
| `-p, --processes-only` | Monitoring processus uniquement |
| `-n, --network-only` | Monitoring réseau uniquement |
| `-r, --no-report` | Ne pas générer de rapport HTML |

---

## ⚙️ Configuration

### Fichier `config/settings.conf`

```bash
# Services critiques à surveiller
CRITICAL_SERVICES="ssh,cron,rsyslog,nginx"

# Processus critiques
CRITICAL_PROCESSES="nginx,mysql,apache2"

# Niveau de log
LOG_LEVEL="INFO"  # DEBUG, INFO, WARNING, ERROR, CRITICAL

# Redémarrage automatique des services en échec
ENABLE_AUTO_RESTART="true"
```

### Fichier `config/thresholds.conf`

```bash
# Seuils CPU (en %)
CPU_WARNING_THRESHOLD=70
CPU_CRITICAL_THRESHOLD=90

# Seuils Mémoire (en %)
MEMORY_WARNING_THRESHOLD=75
MEMORY_CRITICAL_THRESHOLD=90

# Seuils Disque (en %)
DISK_WARNING_THRESHOLD=80
DISK_CRITICAL_THRESHOLD=95
```

---

## 📊 Exemple de Sortie

### Terminal

```
╔═══════════════════════════════════════════════════════════════╗
║                   SysMonitor Pro v1.0                         ║
║           Outil d'Administration Système Complet              ║
╚═══════════════════════════════════════════════════════════════╝

[2025-10-05 14:23:10] [INFO] Démarrage de SysMonitor Pro
[2025-10-05 14:23:10] [INFO] Serveur: web-server-01
[2025-10-05 14:23:11] [SUCCESS] Prérequis validés avec succès

=== Début du monitoring système ===
[2025-10-05 14:23:11] [SUCCESS] CPU: 45% - Normal
[2025-10-05 14:23:11] [SUCCESS] Mémoire: 62% - Normal
[2025-10-05 14:23:12] [SUCCESS] Disque /: 58% - Normal
[2025-10-05 14:23:12] [SUCCESS] Charge système: 1.2 - Normal

=== Début du monitoring des processus ===
[2025-10-05 14:23:13] [INFO] Top 10 processus CPU...
[2025-10-05 14:23:14] [SUCCESS] Aucun processus zombie détecté

=== Début du monitoring des services ===
[2025-10-05 14:23:15] [SUCCESS] Service ssh: ACTIF
[2025-10-05 14:23:15] [SUCCESS] Service cron: ACTIF
[2025-10-05 14:23:15] [SUCCESS] Service nginx: ACTIF

╔═══════════════════════════════════════════════════╗
║  Monitoring terminé avec succès                   ║
╚═══════════════════════════════════════════════════╝

Rapport généré: reports/system_report_20251005_142316.html
```

### Rapport HTML

Le rapport généré inclut :
- 📊 Graphiques interactifs des métriques
- ⚠️ Alertes et statuts colorés
- 📈 Analyse détaillée des processus
- 🔧 État complet des services
- 🌐 Informations réseau

---

## 🏗️ Structure du Projet

```
SysMonitor-Pro/
├── main.sh                    # 🎯 Script principal orchestrateur
├── config/
│   ├── settings.conf          # ⚙️ Configuration générale
│   └── thresholds.conf        # 📏 Seuils d'alerte
├── lib/
│   ├── logger.sh              # 📝 Système de logging
│   ├── system_monitor.sh      # 💻 Monitoring système
│   ├── process_manager.sh     # ⚙️ Gestion des processus
│   ├── service_checker.sh     # 🔧 Vérification services
│   └── network_utils.sh       # 🌐 Utilitaires réseau
├── reports/                   # 📊 Rapports HTML générés
├── logs/                      # 📋 Fichiers de log
└── README.md                  # 📖 Ce fichier
```

---

## 🐛 Dépannage

### Problème : "Permission denied"

```bash
# Solution : Exécuter avec sudo
sudo ./main.sh
```

### Problème : "Command not found: systemctl"

```bash
# Vérifier que systemd est installé (requis pour Linux moderne)
which systemctl

# Alternative pour systèmes sans systemd (anciennes distributions)
# Modifier les scripts pour utiliser service ou init.d
```

### Problème : "Bash version too old"

```bash
# Vérifier la version
bash --version

# Mettre à jour Bash (Ubuntu/Debian)
sudo apt-get update
sudo apt-get install bash

# CentOS/RHEL
sudo yum update bash
```

### Logs de Débogage

```bash
# Activer le mode debug
LOG_LEVEL="DEBUG" ./main.sh -v

# Consulter les logs en temps réel
tail -f logs/sysmonitor.log
```

---

## 🤝 Contribution

Les contributions sont les bienvenues ! 

1. Fork le projet
2. Créer une branche (`git checkout -b feature/NouvelleFeature`)
3. Commit les changements (`git commit -m 'Ajout NouvelleFeature'`)
4. Push vers la branche (`git push origin feature/NouvelleFeature`)
5. Ouvrir une Pull Request

---

## 📝 License

Distribué sous licence MIT. Voir `LICENSE` pour plus d'informations.

---

**⚠️ IMPORTANT : Cet outil est conçu EXCLUSIVEMENT pour Linux et Unix. Il ne fonctionnera PAS sur Windows sans WSL2.**

**💡 CONSEIL : Exécutez toujours avec `sudo` pour des résultats optimaux et un accès complet à toutes les fonctionnalités.**

---

<div align="center">

**Projet DevOps - Administration Système Linux**

[![Linux](https://img.shields.io/badge/Linux-FCC624?style=for-the-badge&logo=linux&logoColor=black)](https://www.linux.org/)
[![Bash](https://img.shields.io/badge/Bash-4EAA25?style=for-the-badge&logo=gnu-bash&logoColor=white)](https://www.gnu.org/software/bash/)
[![DevOps](https://img.shields.io/badge/DevOps-0A66C2?style=for-the-badge&logo=devdotto&logoColor=white)](https://devops.com/)

</div>