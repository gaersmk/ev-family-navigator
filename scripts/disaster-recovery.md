# Disaster Recovery
- RPO: 1 hour (WAL archiving + hourly pg_dump). RTO: 4 hours.
- PostgreSQL: Flexible Server geo-redundant backup (30 days). Restore to a new server, repoint Container App connection string.
- Redis: cache only — loss is safe; routes recompute.
- Key Vault: soft-delete + purge protection on; keys backed up to a second region.
- Runbook: 1) declare incident, 2) restore DB to point-in-time, 3) deploy last-known-good image, 4) verify /health + smoke trip plan, 5) post-mortem within 5 days.
