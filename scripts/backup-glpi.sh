#!/bin/bash
# Sauvegarde quotidienne de GLPI (LNX01) : base de données, fichiers, configuration
# Apache et certificats, puis copie vers le partage réseau de FS01.
#
# Les identifiants du partage sont lus dans /root/.smbcreds (chmod 600), au format :
#   username=<compte_de_sauvegarde>
#   password=<mot_de_passe>
#   domain=ENTREPRISE
# Ce fichier ne doit JAMAIS être versionné.
set -euo pipefail
DATE=$(date +%Y%m%d_%H%M)
LOCAL=/var/backups/glpi
DEST=/mnt/sauvegardes

# 1. Dump de la base GLPI (root via socket, sans mot de passe)
mariadb-dump --no-defaults --single-transaction glpidb | gzip > "$LOCAL/glpidb_$DATE.sql.gz"

# 2. Fichiers GLPI, configuration Apache et certificats
tar -czf "$LOCAL/glpi_files_$DATE.tar.gz" \
  /var/www/glpi/files /var/www/glpi/config \
  /etc/apache2/sites-available/glpi.conf /etc/ssl/glpi

# 3. Rétention locale : 7 jours
find "$LOCAL" -type f -mtime +7 -delete

# 4. Copie vers FS01
mount -t cifs '//fs01.entreprise.lab/Sauvegardes$/LNX01' "$DEST" \
  -o credentials=/root/.smbcreds,vers=3.0
rsync -a --delete "$LOCAL/" "$DEST/"
umount "$DEST"

echo "$(date) sauvegarde OK" >> /var/log/backup-glpi.log
