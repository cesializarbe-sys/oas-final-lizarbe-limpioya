#!/usr/bin/env bash
# Uso: tests/casos-de-uso.sh http://localhost:8080
set -euo pipefail
BASE="${1:-http://localhost:8080}"
FALLOS=0

# pide METODO RUTA ESPERADO [JSON]  -> deja la respuesta en $CUERPO
pide() {
  local salida codigo
  salida=$(curl -s -m 10 -X "$1" -H 'Content-Type: application/json' ${4:+--data "$4"} -w $'\n%{http_code}' "$BASE$2")
  codigo=${salida##*$'\n'}
  CUERPO=${salida%$'\n'*}
  if [ "$codigo" = "$3" ]; then echo "  OK    $1 $2 -> $codigo"; else echo "  FALLA $1 $2 -> $codigo (esperado $3)"; FALLOS=$((FALLOS+1)); fi
  echo "        ${CUERPO:0:230}"
}
id_de() { echo "$CUERPO" | sed -E 's/^\{"id":([0-9]+).*/\1/'; }

echo "CU1 Registrar cliente (clientes)"
pide POST /api/clientes 201 '{"nombre":"Rosa Quispe","telefono":"987654321","direccion":"Jr. Union 245, Canete"}'
CLIENTE=$(id_de)

echo "CU2 Publicar y consultar servicios (catalogo)"
pide POST /api/catalogo/servicios 201 "{\"nombre\":\"Zapatillas $RANDOM$RANDOM\",\"unidad\":\"prenda\",\"precio\":15}"
pide GET /api/catalogo/servicios 200

echo "CU3 Pedir recojo (pedidos llama a clientes y catalogo)"
pide POST /api/pedidos 201 "{\"cliente_id\":$CLIENTE,\"servicio_id\":1,\"cantidad\":4}"
PEDIDO=$(id_de)

echo "CU4 Avanzar el estado del pedido (pedidos)"
pide PATCH "/api/pedidos/$PEDIDO/estado" 200 '{"estado":"recogido"}'
pide PATCH "/api/pedidos/$PEDIDO/estado" 409 '{"estado":"entregado"}'

echo "CU5 Consultar seguimiento (pedidos)"
pide GET "/api/pedidos/$PEDIDO" 200

echo "Validaciones"
pide POST /api/pedidos 422 '{"cliente_id":999999,"servicio_id":1,"cantidad":1}'
pide POST /api/clientes 400 '{"nombre":""}'

if [ "$FALLOS" -eq 0 ]; then echo "RESULTADO: todos los casos de uso correctos"; else echo "RESULTADO: $FALLOS fallos"; exit 1; fi
