#!/bin/sh
# PostgreSQL backup: pg_dump nightly to Azure Blob (30-day retention, geo-redundant).
# Restore drill: monthly, into a staging server — a backup never tested is not a backup.
set -e
DATE=$(date +%Y%m%d)
pg_dump "$DATABASE_URL" -Fc -f "/backups/evfn-$DATE.dump"
az storage blob upload --account-name "${STORAGE_ACCOUNT:?}" --container-name backups --name "evfn-$DATE.dump" --file "/backups/evfn-$DATE.dump"
echo "Backup evfn-$DATE.dump uploaded."
