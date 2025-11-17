# DokuWiki Installer pour Debian 13

Script d'installation automatique de DokuWiki avec nginx et PHP 8.3 sur Debian 13.

## Caractéristiques

- Installation automatique de DokuWiki (dernière version stable)
- nginx (dernière version des dépôts Debian)
- PHP 8.3/8.4 (détection automatique) avec toutes les extensions nécessaires
- Support de la mise à jour automatique
- Sauvegarde automatique lors des mises à jour
- Configuration nginx optimisée
- Génération d'un fichier d'informations détaillé

## Prérequis

- Debian 13
- Accès root
- Connexion Internet

## Installation en une ligne

```bash
curl -fsSL https://raw.githubusercontent.com/tiagomatiastm-prog/dokuwiki-installer/master/install-dokuwiki.sh | bash
```

## Installation manuelle

```bash
# Télécharger le script
wget https://raw.githubusercontent.com/tiagomatiastm-prog/dokuwiki-installer/master/install-dokuwiki.sh

# Rendre le script exécutable
chmod +x install-dokuwiki.sh

# Exécuter le script
sudo ./install-dokuwiki.sh
```

## Configuration

### Paramètres d'installation

Le script installe DokuWiki avec les paramètres suivants :

- **Répertoire d'installation** : `/opt/dokuwiki`
- **Port HTTP** : 80
- **Version PHP** : Détection automatique (8.3 ou 8.4 selon disponibilité)
- **Fichier d'informations** : `/root/dokuwiki-info.txt`

### Extensions PHP installées

- php-fpm (FastCGI Process Manager)
- php-xml (Support XML)
- php-gd (Support images)
- php-mbstring (Support multi-byte strings)
- php-curl (Support cURL)
- php-zip (Support ZIP)
- php-intl (Support internationalisation)

## Première utilisation

Après l'installation :

1. Accédez à `http://VOTRE_IP/install.php`
2. Suivez l'assistant de configuration :
   - Définissez le nom de votre wiki
   - Créez le compte administrateur
   - Choisissez les paramètres de sécurité
3. **Important** : Supprimez le fichier `install.php` après la configuration :
   ```bash
   sudo rm /opt/dokuwiki/install.php
   ```

## Mise à jour

Pour mettre à jour DokuWiki et ses composants, relancez simplement le script :

```bash
curl -fsSL https://raw.githubusercontent.com/tiagomatiastm-prog/dokuwiki-installer/master/install-dokuwiki.sh | bash
```

Le script détectera automatiquement l'installation existante et :
- Sauvegardera vos données et configuration
- Mettra à jour DokuWiki vers la dernière version
- Mettra à jour nginx et PHP si nécessaire
- Restaurera vos données et configuration

### Sauvegardes

Lors d'une mise à jour, le script crée automatiquement une sauvegarde dans :
```
/opt/dokuwiki_backup_YYYYMMDD_HHMMSS/
```

Cette sauvegarde contient :
- Configuration (`conf/`)
- Données du wiki (`data/`)
- Plugins personnalisés (`lib/plugins/`)

## Structure des fichiers

```
/opt/dokuwiki/
├── bin/              # Scripts utilitaires
├── conf/             # Configuration du wiki
├── data/             # Données du wiki (pages, médias, etc.)
├── inc/              # Fichiers PHP core
├── lib/              # Bibliothèques et plugins
│   └── plugins/      # Plugins installés
├── vendor/           # Dépendances PHP
└── doku.php          # Point d'entrée principal
```

## Commandes utiles

### Gestion des services

```bash
# Redémarrer nginx
sudo systemctl restart nginx

# Redémarrer PHP-FPM (remplacer X.X par votre version)
sudo systemctl restart phpX.X-fpm

# Vérifier le statut de nginx
sudo systemctl status nginx

# Vérifier le statut de PHP-FPM (remplacer X.X par votre version)
sudo systemctl status phpX.X-fpm
```

### Logs

```bash
# Logs nginx (erreurs)
sudo tail -f /var/log/nginx/error.log

# Logs nginx (accès)
sudo tail -f /var/log/nginx/access.log

# Logs PHP-FPM (remplacer X.X par votre version)
sudo tail -f /var/log/phpX.X-fpm.log
```

### Permissions

Si vous rencontrez des problèmes de permissions :

```bash
sudo chown -R www-data:www-data /opt/dokuwiki
sudo chmod -R 755 /opt/dokuwiki
sudo chmod -R 775 /opt/dokuwiki/data
sudo chmod -R 775 /opt/dokuwiki/conf
```

## Personnalisation

### Installer des plugins

1. Connectez-vous en tant qu'administrateur
2. Allez dans "Administration" → "Gestion des extensions"
3. Recherchez et installez les plugins souhaités

### Modifier le thème

1. Allez dans "Administration" → "Gestion de configuration"
2. Section "Apparence" → choisissez un template

### Plugins recommandés

- **bureaucracy** : Formulaires personnalisés
- **sqlite** : Base de données pour plugins
- **wrap** : Mise en forme avancée
- **tag** : Système de tags
- **indexmenu** : Navigation améliorée
- **move** : Renommer/déplacer des pages

## Configuration nginx

La configuration nginx se trouve dans :
```
/etc/nginx/sites-available/dokuwiki
```

Pour modifier la configuration :
```bash
sudo nano /etc/nginx/sites-available/dokuwiki
sudo nginx -t  # Tester la configuration
sudo systemctl reload nginx  # Appliquer les changements
```

## Optimisations PHP

Les optimisations suivantes sont automatiquement appliquées dans `/etc/php/8.3/fpm/php.ini` :

- `upload_max_filesize = 50M`
- `post_max_size = 50M`
- `memory_limit = 256M`
- `max_execution_time = 300`

## Sécurité

### Recommandations

1. **Supprimez install.php** après la première configuration
2. **Activez HTTPS** via un reverse proxy (Zoraxy, Nginx Proxy Manager, etc.)
3. **Configurez un pare-feu** pour limiter l'accès
4. **Sauvegardez régulièrement** le dossier `/opt/dokuwiki/data`
5. **Mettez à jour régulièrement** DokuWiki et ses plugins

### Fichiers et dossiers protégés

La configuration nginx empêche l'accès direct à :
- `/data/` (données du wiki)
- `/conf/` (configuration)
- `/bin/` (scripts)
- `/inc/` (fichiers PHP core)
- `/vendor/` (dépendances)

## Dépannage

### DokuWiki ne s'affiche pas

```bash
# Vérifier que nginx est actif
sudo systemctl status nginx

# Vérifier que PHP-FPM est actif (remplacer X.X par votre version)
sudo systemctl status phpX.X-fpm

# Vérifier les logs
sudo tail -f /var/log/nginx/error.log
```

### Erreur 502 Bad Gateway

```bash
# Redémarrer PHP-FPM (remplacer X.X par votre version)
sudo systemctl restart phpX.X-fpm

# Vérifier que le socket PHP existe (remplacer X.X par votre version)
ls -la /var/run/php/phpX.X-fpm.sock
```

### Problèmes de permissions

```bash
# Réappliquer les permissions
sudo chown -R www-data:www-data /opt/dokuwiki
sudo chmod -R 755 /opt/dokuwiki
sudo chmod -R 775 /opt/dokuwiki/data
sudo chmod -R 775 /opt/dokuwiki/conf
```

### Upload de fichiers échoue

```bash
# Vérifier les limites PHP (remplacer X.X par votre version)
grep -E '(upload_max_filesize|post_max_size)' /etc/php/X.X/fpm/php.ini

# Augmenter si nécessaire et redémarrer PHP-FPM (remplacer X.X par votre version)
sudo systemctl restart phpX.X-fpm
```

## Désinstallation

Pour désinstaller complètement DokuWiki :

```bash
# Arrêter les services (remplacer X.X par votre version PHP)
sudo systemctl stop nginx phpX.X-fpm

# Supprimer DokuWiki
sudo rm -rf /opt/dokuwiki

# Supprimer la configuration nginx
sudo rm /etc/nginx/sites-available/dokuwiki
sudo rm /etc/nginx/sites-enabled/dokuwiki

# Optionnel : désinstaller nginx et PHP (remplacer X.X par votre version)
sudo apt-get remove --purge nginx phpX.X-*

# Nettoyer
sudo apt-get autoremove
```

## Informations complémentaires

- **Site officiel** : https://www.dokuwiki.org
- **Documentation** : https://www.dokuwiki.org/manual
- **Plugins** : https://www.dokuwiki.org/plugins
- **Templates** : https://www.dokuwiki.org/template

## Support

Pour toute question ou problème :
- Consultez le fichier `/root/dokuwiki-info.txt` généré lors de l'installation
- Vérifiez la documentation officielle DokuWiki
- Consultez les logs nginx et PHP-FPM

## Licence

Ce script d'installation est fourni tel quel, sans garantie.
DokuWiki est distribué sous licence GPL v2.

## Auteur

Tiago Matias
