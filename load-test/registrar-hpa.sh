#!/usr/bin/env bash
# Ejecuta k6 y registra el HPA cada 15 s hasta que vuelve a 2 replicas (o 10 minutos)
set -uo pipefail
cd "$(dirname "$0")/.."
K6="$(command -v k6 || echo '/c/Program Files/k6/k6.exe')"
LOG=docs/evidencias/fase6-hpa.txt
echo '$ kubectl get hpa pedidos -n limpioya  (cada 15 s durante la prueba)' > $LOG
"$K6" run -q -e BASE_URL=http://localhost:8088 load-test/k6.js > docs/evidencias/fase6-k6.txt 2>&1 &
PID=$!
for i in $(seq 1 40); do
  linea=$(kubectl --context kind-limpioya get hpa pedidos -n limpioya --no-headers 2>&1)
  fase=carga; kill -0 $PID 2>/dev/null || fase=sin-carga
  echo "$(date +%H:%M:%S) [$fase] $linea" >> $LOG
  replicas=$(echo "$linea" | awk '{print $(NF-1)}')
  if [ $fase = sin-carga ] && [ "$replicas" = 2 ]; then break; fi
  python -I -c "import time; time.sleep(15)"
done
{ echo; echo '$ kubectl describe hpa pedidos'; kubectl --context kind-limpioya describe hpa pedidos -n limpioya; } >> $LOG
echo FIN
