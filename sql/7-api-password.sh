#!/bin/bash
psql -v ON_ERROR_STOP=1 -v pw="$API_DB_PASSWORD" \
     --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<'SQL'
ALTER ROLE api_user PASSWORD :'pw';
SQL
