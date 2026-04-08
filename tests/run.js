#!/usr/bin/env node
// equipment-service-log/tests/run.js
// 정적 검증 + HTTP 통합 테스트

const fs = require('fs');
const path = require('path');
const http = require('http');

let passed = 0;
let failed = 0;

function assert(description, condition) {
  if (condition) {
    console.log(`  ✓ ${description}`);
    passed++;
  } else {
    console.error(`  ✗ ${description}`);
    failed++;
  }
}

// ============================================================
// 정적 검증
// ============================================================

console.log('\n=== Static Checks ===\n');

const baseDir = path.join(__dirname, '..');
const combinedFile = path.join(baseDir, 'server-combined.fl');
const schemaFile = path.join(baseDir, 'schema/equipment.sql');
const buildScript = path.join(baseDir, 'scripts/build.sh');

const combinedExists = fs.existsSync(combinedFile);
assert('server-combined.fl 빌드 결과물 존재', combinedExists);

if (combinedExists) {
  const content = fs.readFileSync(combinedFile, 'utf8');

  // 구조체
  assert('ApiResponse 구조체 정의 포함', content.includes('struct ApiResponse'));

  // 기초 함수
  assert('ok_response 함수 포함', content.includes('fn ok_response'));
  assert('error_response 함수 포함', content.includes('fn error_response'));
  assert('bad_request_response 함수 포함', content.includes('fn bad_request_response'));
  assert('unauthorized_response 함수 포함', content.includes('fn unauthorized_response'));

  // DB 함수
  assert('connect_db 함수 포함', content.includes('fn connect_db'));
  assert('db_query 함수 포함', content.includes('fn db_query'));
  assert('db_execute 함수 포함', content.includes('fn db_execute'));

  // 마이그레이션
  assert('run_migrations 함수 포함', content.includes('fn run_migrations'));

  // 인증
  assert('require_admin 함수 포함', content.includes('fn require_admin'));
  assert('jwt_parse 함수 포함', content.includes('fn jwt_parse'));
  assert('admin_login 함수 포함', content.includes('fn admin_login'));

  // 핸들러
  assert('equipment_by_qr 함수 포함', content.includes('fn equipment_by_qr'));
  assert('admin_equipment_create 함수 포함', content.includes('fn admin_equipment_create'));
  assert('admin_equipment_update 함수 포함', content.includes('fn admin_equipment_update'));
  assert('admin_dashboard 함수 포함', content.includes('fn admin_dashboard'));
  assert('admin_service_log_create 함수 포함', content.includes('fn admin_service_log_create'));
  assert('customer_equipment_list 함수 포함', content.includes('fn customer_equipment_list'));
  assert('customer_as_request 함수 포함', content.includes('fn customer_as_request'));

  // 라우트
  assert('/api/health 경로 포함', content.includes('/api/health'));
  assert('/api/equipment/qr/ 경로 포함', content.includes('/api/equipment/qr/'));
  assert('/api/admin/login 경로 포함', content.includes('/api/admin/login'));
  assert('/api/admin/equipment 경로 포함', content.includes('/api/admin/equipment'));
  assert('/api/admin/dashboard 경로 포함', content.includes('/api/admin/dashboard'));
  assert('/api/admin/service-log 경로 포함', content.includes('/api/admin/service-log'));
  assert('/api/customer/lookup 경로 포함', content.includes('/api/customer/lookup'));
  assert('/api/customer/as-request 경로 포함', content.includes('/api/customer/as-request'));

  // 서버 메인
  assert('main() 함수 포함', content.includes('fn main() -> void'));
  assert('route_request 함수 포함', content.includes('fn route_request'));

  // 정적 파일 서빙
  assert('/customer 경로 포함', content.includes('/customer'));
  assert('/admin 경로 포함', content.includes('/admin'));
}

const schemaExists = fs.existsSync(schemaFile);
assert('schema/equipment.sql 존재', schemaExists);

const buildExists = fs.existsSync(buildScript);
assert('scripts/build.sh 존재', buildExists);

// ============================================================
// HTTP 통합 테스트 (서버 실행 시)
// ============================================================

console.log('\n=== HTTP Integration Tests ===\n');

function httpRequest(method, path, body = null, headers = {}) {
  return new Promise((resolve) => {
    const options = {
      hostname: 'localhost',
      port: 3000,
      path: path,
      method: method,
      timeout: 1000,
      headers: {
        'Content-Type': 'application/json',
        ...headers
      }
    };

    const req = http.request(options, (res) => {
      let data = '';
      res.on('data', (chunk) => { data += chunk; });
      res.on('end', () => {
        try {
          resolve({
            status: res.statusCode,
            body: data,
            headers: res.headers
          });
        } catch {
          resolve({
            status: res.statusCode,
            body: data,
            headers: res.headers
          });
        }
      });
    });

    req.on('error', () => {
      resolve({
        status: 0,
        body: '',
        headers: {}
      });
    });

    req.on('timeout', () => {
      req.destroy();
      resolve({
        status: 0,
        body: '',
        headers: {}
      });
    });

    if (body) {
      req.write(JSON.stringify(body));
    }
    req.end();
  });
}

async function runHttpTests() {
  // 1. 헬스 체크
  const health = await httpRequest('GET', '/api/health');
  assert('GET /api/health → 200', health.status === 200);
  assert('health 응답에 healthy 포함', health.status === 200 && health.body.includes('healthy'));

  // 2. QR 토큰 — 존재하지 않는 UUID
  const badQr = await httpRequest('GET', '/api/equipment/qr/00000000-0000-0000-0000-000000000000');
  assert('GET /api/equipment/qr/invalid → 404', badQr.status === 404);

  // 3. 인증 없이 관리자 엔드포인트 접근
  const noAuth = await httpRequest('POST', '/api/admin/equipment', {});
  assert('POST /api/admin/equipment (인증 없음) → 401', noAuth.status === 401);

  const noDashboard = await httpRequest('GET', '/api/admin/dashboard');
  assert('GET /api/admin/dashboard (인증 없음) → 401', noDashboard.status === 401);

  // 4. 잘못된 JSON body
  const badJson = await httpRequest('POST', '/api/admin/service-log', {});
  assert('POST /api/admin/service-log (빈 body) → 400 또는 401', badJson.status === 400 || badJson.status === 401);

  // 5. 고객 존재하지 않는 ID
  const badCust = await httpRequest('GET', '/api/customer/99999/equipment');
  assert('GET /api/customer/99999/equipment → 404', badCust.status === 404);

  // 6. 존재하지 않는 경로
  const notFound = await httpRequest('GET', '/api/unknown/path');
  assert('GET /api/unknown → 404', notFound.status === 404);
}

// 서버 연결 시도
httpRequest('GET', '/api/health')
  .then((response) => {
    if (response.status === 200) {
      console.log('서버 감지됨 — HTTP 테스트 실행\n');
      return runHttpTests();
    } else {
      console.log('[INFO] 서버 미실행 — HTTP 테스트 건너뜀 (정적 검증만)\n');
    }
  })
  .then(() => {
    printResult();
  })
  .catch(() => {
    console.log('[INFO] 서버 미실행 — HTTP 테스트 건너뜀 (정적 검증만)\n');
    printResult();
  });

function printResult() {
  console.log(`\n=== 결과 ===\n`);
  console.log(`Test Suites: ${failed > 0 ? '0 passed' : '1 passed'}, 1 total`);
  console.log(`Tests: ${passed} passed, ${failed} failed, ${passed + failed} total\n`);

  if (failed === 0) {
    console.log('✓ 모든 테스트 통과\n');
    process.exit(0);
  } else {
    console.log('✗ 테스트 실패\n');
    process.exit(1);
  }
}
