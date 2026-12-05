#!/bin/sh
set -eu
until pg_isready -q; do echo "esperando la base de datos"; sleep 2; done
psql -q -v catalogo_pw="$CATALOGO_DB_PASSWORD" -v clientes_pw="$CLIENTES_DB_PASSWORD" \
     -v pedidos_pw="$PEDIDOS_DB_PASSWORD" -f /sql/init.sql
echo "base de datos lista"
