// Carga de 4 minutos contra el microservicio pedidos
// Uso: k6 run -e BASE_URL=http://localhost:8088 load-test/k6.js
import http from 'k6/http';
import { check } from 'k6';

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8088';

export const options = {
  stages: [
    { duration: '30s', target: 20 },
    { duration: '3m', target: 30 },
    { duration: '30s', target: 0 },
  ],
  thresholds: { http_req_failed: ['rate<0.01'] },
};

export default function () {
  const res = http.get(`${BASE_URL}/api/pedidos`);
  check(res, { 'status 200': (r) => r.status === 200 });
}
