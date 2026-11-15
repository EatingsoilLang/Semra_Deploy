#!/bin/sh
set -eu
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<'SQL'
\getenv api_password SEMRA_META_PASSWORD
CREATE USER semora_api PASSWORD :'api_password';
GRANT CONNECT ON DATABASE semora_business TO semora_api;
SQL
