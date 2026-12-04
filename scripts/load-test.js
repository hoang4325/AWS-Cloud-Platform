import http from 'k6/http';
import { check } from 'k6';

export const options = {
  stages: [
    { duration: '20s', target: 30 },
    { duration: '60s', target: 60 },
    { duration: '20s', target: 0 },
  ],
};

const TARGET_URL = __ENV.TARGET_URL || 'http://13.212.211.29/api/items';

export default function () {
  const res = http.get(TARGET_URL);
  check(res, {
    'status is 200': (r) => r.status === 200,
  });
}
