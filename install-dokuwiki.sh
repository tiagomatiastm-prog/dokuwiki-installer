#!/bin/bash

#############################################
# Script d'installation/mise à jour DokuWiki
# Système: Debian 13
# Composants: DokuWiki, nginx, PHP 8.3
#############################################

set -e

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Variables de configuration
DOKUWIKI_DIR="/opt/dokuwiki"
NGINX_CONF="/etc/nginx/sites-available/dokuwiki"
NGINX_ENABLED="/etc/nginx/sites-enabled/dokuwiki"
INFO_FILE="/root/dokuwiki-info.txt"
PHP_VERSION=""  # Sera détecté automatiquement
INSTALL_MODE="new"

# Fonction pour afficher les messages
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Fonction pour détecter la version PHP disponible
detect_php_version() {
    log_info "Détection de la version PHP disponible..."

    # Chercher les versions PHP disponibles dans les dépôts (8.3, 8.4, etc.)
    AVAILABLE_VERSIONS=$(apt-cache search --names-only '^php[0-9]\.[0-9]+-fpm$' | grep -oP 'php\K[0-9]\.[0-9]+' | sort -V | tail -n1)

    if [ -z "$AVAILABLE_VERSIONS" ]; then
        log_error "Aucune version de PHP trouvée dans les dépôts"
        exit 1
    fi

    PHP_VERSION="$AVAILABLE_VERSIONS"
    log_info "Version PHP détectée: $PHP_VERSION"
}

# Fonction pour détecter l'installation existante
detect_existing_installation() {
    log_info "Vérification de l'installation existante..."

    if [ -d "$DOKUWIKI_DIR" ] && [ -f "$DOKUWIKI_DIR/doku.php" ]; then
        INSTALL_MODE="update"
        log_warn "DokuWiki est déjà installé dans $DOKUWIKI_DIR"
        log_info "Mode: Mise à jour"

        # Récupérer la version actuelle
        if [ -f "$DOKUWIKI_DIR/VERSION" ]; then
            CURRENT_VERSION=$(cat "$DOKUWIKI_DIR/VERSION" | head -n1)
            log_info "Version actuelle: $CURRENT_VERSION"
        fi
    else
        log_info "Mode: Nouvelle installation"
    fi
}

# Fonction pour mettre à jour le système
update_system() {
    log_info "Mise à jour du système..."
    apt-get update -qq
}

# Fonction pour installer/mettre à jour nginx
install_nginx() {
    log_info "Vérification de nginx..."

    if dpkg -l | grep -q "^ii.*nginx "; then
        log_info "nginx est déjà installé, vérification des mises à jour..."
        apt-get install -y nginx > /dev/null 2>&1
        NGINX_VERSION=$(nginx -v 2>&1 | cut -d'/' -f2)
        log_info "Version nginx: $NGINX_VERSION"
    else
        log_info "Installation de nginx..."
        apt-get install -y nginx > /dev/null 2>&1
        NGINX_VERSION=$(nginx -v 2>&1 | cut -d'/' -f2)
        log_info "nginx $NGINX_VERSION installé"
    fi

    systemctl enable nginx > /dev/null 2>&1
}

# Fonction pour installer/mettre à jour PHP
install_php() {
    log_info "Vérification de PHP $PHP_VERSION..."

    # Liste des packages PHP nécessaires
    PHP_PACKAGES=(
        "php${PHP_VERSION}-fpm"
        "php${PHP_VERSION}-xml"
        "php${PHP_VERSION}-gd"
        "php${PHP_VERSION}-mbstring"
        "php${PHP_VERSION}-curl"
        "php${PHP_VERSION}-zip"
        "php${PHP_VERSION}-intl"
    )

    # Installer/mettre à jour les packages PHP
    for package in "${PHP_PACKAGES[@]}"; do
        if dpkg -l | grep -q "^ii.*$package "; then
            log_info "$package déjà installé, mise à jour..."
        else
            log_info "Installation de $package..."
        fi
    done

    # Installer les packages avec gestion d'erreur améliorée
    if ! apt-get install -y "${PHP_PACKAGES[@]}" > /dev/null 2>&1; then
        log_error "Échec de l'installation des packages PHP"
        log_error "Packages demandés: ${PHP_PACKAGES[*]}"
        exit 1
    fi

    # Vérifier que PHP est bien installé
    if ! command -v php > /dev/null 2>&1; then
        log_error "PHP n'a pas été installé correctement"
        exit 1
    fi

    PHP_INSTALLED_VERSION=$(php -v | head -n1 | cut -d' ' -f2 | cut -d'.' -f1,2)
    log_info "PHP $PHP_INSTALLED_VERSION installé"

    systemctl enable php${PHP_VERSION}-fpm > /dev/null 2>&1
}

# Fonction pour obtenir la dernière version de DokuWiki
get_latest_dokuwiki_version() {
    log_info "Récupération de la dernière version de DokuWiki..."

    # DokuWiki utilise un système de version basé sur la date (ex: 2024-02-06a)
    # On télécharge la version stable depuis le site officiel
    DOKUWIKI_DOWNLOAD_URL="https://download.dokuwiki.org/src/dokuwiki/dokuwiki-stable.tgz"
    log_info "URL de téléchargement: $DOKUWIKI_DOWNLOAD_URL"
}

# Fonction pour sauvegarder la configuration existante
backup_existing_config() {
    if [ "$INSTALL_MODE" = "update" ]; then
        log_info "Sauvegarde de la configuration existante..."

        BACKUP_DIR="${DOKUWIKI_DIR}_backup_$(date +%Y%m%d_%H%M%S)"

        # Sauvegarder les répertoires importants
        mkdir -p "$BACKUP_DIR"

        if [ -d "$DOKUWIKI_DIR/conf" ]; then
            cp -r "$DOKUWIKI_DIR/conf" "$BACKUP_DIR/"
            log_info "Configuration sauvegardée"
        fi

        if [ -d "$DOKUWIKI_DIR/data" ]; then
            cp -r "$DOKUWIKI_DIR/data" "$BACKUP_DIR/"
            log_info "Données sauvegardées"
        fi

        if [ -d "$DOKUWIKI_DIR/lib/plugins" ]; then
            cp -r "$DOKUWIKI_DIR/lib/plugins" "$BACKUP_DIR/"
            log_info "Plugins sauvegardés"
        fi

        log_info "Sauvegarde complète dans: $BACKUP_DIR"
    fi
}

# Fonction pour installer/mettre à jour DokuWiki
install_dokuwiki() {
    log_info "Téléchargement de DokuWiki..."

    # Créer un répertoire temporaire
    TEMP_DIR=$(mktemp -d)
    cd "$TEMP_DIR"

    # Télécharger DokuWiki
    wget -q "$DOKUWIKI_DOWNLOAD_URL" -O dokuwiki.tgz

    if [ $? -ne 0 ]; then
        log_error "Échec du téléchargement de DokuWiki"
        exit 1
    fi

    log_info "Extraction de DokuWiki..."
    tar -xzf dokuwiki.tgz

    # Trouver le dossier extrait (nom variable selon la version)
    EXTRACTED_DIR=$(find . -maxdepth 1 -type d -name "dokuwiki-*" | head -n1)

    if [ "$INSTALL_MODE" = "update" ]; then
        log_info "Mise à jour de DokuWiki..."

        # Supprimer les anciens fichiers mais garder conf et data
        cd "$DOKUWIKI_DIR"
        find . -maxdepth 1 ! -name 'conf' ! -name 'data' ! -name 'lib' ! -name '.' -exec rm -rf {} + 2>/dev/null || true

        if [ -d "lib/plugins" ]; then
            # Garder les plugins personnalisés
            find lib -maxdepth 1 ! -name 'plugins' ! -name 'lib' ! -name '.' -exec rm -rf {} + 2>/dev/null || true
        else
            rm -rf lib 2>/dev/null || true
        fi

        # Copier les nouveaux fichiers
        cd "$TEMP_DIR/$EXTRACTED_DIR"
        cp -r * "$DOKUWIKI_DIR/"

        # Restaurer les données et configuration depuis la sauvegarde si nécessaire
        if [ -d "$BACKUP_DIR/conf" ]; then
            cp -r "$BACKUP_DIR/conf"/* "$DOKUWIKI_DIR/conf/"
        fi

        if [ -d "$BACKUP_DIR/data" ]; then
            cp -r "$BACKUP_DIR/data"/* "$DOKUWIKI_DIR/data/"
        fi

    else
        log_info "Installation de DokuWiki..."

        # Créer le répertoire d'installation
        mkdir -p "$DOKUWIKI_DIR"

        # Copier les fichiers
        cd "$TEMP_DIR/$EXTRACTED_DIR"
        cp -r * "$DOKUWIKI_DIR/"
    fi

    # Nettoyer
    cd /
    rm -rf "$TEMP_DIR"

    # Récupérer la version installée
    if [ -f "$DOKUWIKI_DIR/VERSION" ]; then
        INSTALLED_VERSION=$(cat "$DOKUWIKI_DIR/VERSION" | head -n1)
        log_info "Version DokuWiki: $INSTALLED_VERSION"
    fi
}

# Fonction pour configurer les permissions
set_permissions() {
    log_info "Configuration des permissions..."

    chown -R www-data:www-data "$DOKUWIKI_DIR"

    # Permissions spécifiques pour les répertoires sensibles
    chmod -R 755 "$DOKUWIKI_DIR"
    chmod -R 775 "$DOKUWIKI_DIR/data"
    chmod -R 775 "$DOKUWIKI_DIR/conf"
    chmod -R 775 "$DOKUWIKI_DIR/lib/plugins"

    log_info "Permissions configurées"
}

# Fonction pour configurer nginx
configure_nginx() {
    log_info "Configuration de nginx..."

    cat > "$NGINX_CONF" <<EOF
server {
    listen 80;
    server_name _;

    root /opt/dokuwiki;
    index doku.php;

    client_max_body_size 50M;
    client_body_buffer_size 128k;

    location / {
        try_files \$uri \$uri/ @dokuwiki;
    }

    location @dokuwiki {
        rewrite ^/_media/(.*) /lib/exe/fetch.php?media=\$1 last;
        rewrite ^/_detail/(.*) /lib/exe/detail.php?media=\$1 last;
        rewrite ^/_export/([^/]+)/(.*) /doku.php?do=export_\$1&id=\$2 last;
        rewrite ^/(.*) /doku.php?id=\$1&\$args last;
    }

    location ~ \.php\$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/var/run/php/php${PHP_VERSION}-fpm.sock;
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        include fastcgi_params;
    }

    location ~ /(data|conf|bin|inc|vendor)/ {
        deny all;
    }

    location ~ /\.ht {
        deny all;
    }

    location ~ /(VERSION|COPYING|README) {
        deny all;
    }
}
EOF

    # Activer le site
    ln -sf "$NGINX_CONF" "$NGINX_ENABLED"

    # Désactiver le site par défaut si présent
    if [ -L /etc/nginx/sites-enabled/default ]; then
        rm /etc/nginx/sites-enabled/default
    fi

    # Tester la configuration
    nginx -t > /dev/null 2>&1

    if [ $? -eq 0 ]; then
        log_info "Configuration nginx validée"
    else
        log_error "Erreur dans la configuration nginx"
        exit 1
    fi
}

# Fonction pour optimiser PHP-FPM
optimize_php_fpm() {
    log_info "Optimisation de PHP-FPM..."

    PHP_INI="/etc/php/${PHP_VERSION}/fpm/php.ini"

    # Backup du fichier original
    if [ ! -f "${PHP_INI}.backup" ]; then
        cp "$PHP_INI" "${PHP_INI}.backup"
    fi

    # Optimisations pour DokuWiki
    sed -i 's/^upload_max_filesize = .*/upload_max_filesize = 50M/' "$PHP_INI"
    sed -i 's/^post_max_size = .*/post_max_size = 50M/' "$PHP_INI"
    sed -i 's/^memory_limit = .*/memory_limit = 256M/' "$PHP_INI"
    sed -i 's/^max_execution_time = .*/max_execution_time = 300/' "$PHP_INI"

    log_info "PHP-FPM optimisé"
}

# Fonction pour redémarrer les services
restart_services() {
    log_info "Redémarrage des services..."

    systemctl restart php${PHP_VERSION}-fpm
    systemctl restart nginx

    # Vérifier que les services sont actifs
    if systemctl is-active --quiet php${PHP_VERSION}-fpm && systemctl is-active --quiet nginx; then
        log_info "Services démarrés avec succès"
    else
        log_error "Erreur lors du démarrage des services"
        exit 1
    fi
}

# Fonction pour générer le fichier d'informations
generate_info_file() {
    log_info "Génération du fichier d'informations..."

    # Récupérer l'adresse IP
    IP_ADDRESS=$(hostname -I | awk '{print $1}')

    cat > "$INFO_FILE" <<EOF
=====================================
   DOKUWIKI - Informations d'installation
=====================================

Date d'installation: $(date '+%Y-%m-%d %H:%M:%S')
Mode: $INSTALL_MODE

ACCÈS WEB
---------
URL: http://$IP_ADDRESS
URL (localhost): http://localhost

VERSIONS INSTALLÉES
-------------------
DokuWiki: $INSTALLED_VERSION
nginx: $NGINX_VERSION
PHP: $PHP_INSTALLED_VERSION

CHEMINS IMPORTANTS
------------------
Installation DokuWiki: $DOKUWIKI_DIR
Configuration nginx: $NGINX_CONF
Données: $DOKUWIKI_DIR/data
Configuration: $DOKUWIKI_DIR/conf
Plugins: $DOKUWIKI_DIR/lib/plugins

PREMIÈRE CONFIGURATION
----------------------
1. Accédez à http://$IP_ADDRESS/install.php
2. Suivez l'assistant d'installation
3. Configurez le nom du wiki et le compte administrateur
4. Supprimez le fichier install.php après la configuration

COMMANDES UTILES
----------------
Redémarrer nginx:       systemctl restart nginx
Redémarrer PHP-FPM:     systemctl restart php${PHP_VERSION}-fpm
Status nginx:           systemctl status nginx
Status PHP-FPM:         systemctl status php${PHP_VERSION}-fpm
Logs nginx:             tail -f /var/log/nginx/error.log
Logs PHP-FPM:           tail -f /var/log/php${PHP_VERSION}-fpm.log

MISE À JOUR
-----------
Pour mettre à jour DokuWiki, relancez ce script:
curl -fsSL https://raw.githubusercontent.com/tiagomatiastm-prog/dokuwiki-installer/master/install-dokuwiki.sh | bash

EOF

    if [ "$INSTALL_MODE" = "update" ] && [ -n "$BACKUP_DIR" ]; then
        cat >> "$INFO_FILE" <<EOF

SAUVEGARDE
----------
Les données ont été sauvegardées dans: $BACKUP_DIR

EOF
    fi

    cat >> "$INFO_FILE" <<EOF
DOCUMENTATION
-------------
DokuWiki: https://www.dokuwiki.org/dokuwiki
Manuel: https://www.dokuwiki.org/manual

=====================================
EOF

    chmod 600 "$INFO_FILE"
    log_info "Fichier d'informations créé: $INFO_FILE"
}

# Fonction pour afficher le résumé
display_summary() {
    echo ""
    echo "========================================="
    echo "  Installation DokuWiki terminée !"
    echo "========================================="
    echo ""
    echo "URL d'accès: http://$(hostname -I | awk '{print $1}')"
    echo ""
    echo "Prochaines étapes:"
    echo "1. Accédez à http://$(hostname -I | awk '{print $1}')/install.php"
    echo "2. Configurez votre wiki"
    echo "3. Supprimez install.php après la configuration"
    echo ""
    echo "Informations détaillées: $INFO_FILE"
    echo ""
    echo "========================================="
}

# Fonction principale
main() {
    log_info "Début de l'installation de DokuWiki"
    echo ""

    # Vérifier si le script est exécuté en root
    if [ "$EUID" -ne 0 ]; then
        log_error "Ce script doit être exécuté en tant que root"
        exit 1
    fi

    detect_existing_installation
    update_system
    detect_php_version
    install_nginx
    install_php
    get_latest_dokuwiki_version
    backup_existing_config
    install_dokuwiki
    set_permissions
    configure_nginx
    optimize_php_fpm
    restart_services
    generate_info_file
    display_summary

    log_info "Installation terminée avec succès !"
}

# Exécution du script
main
