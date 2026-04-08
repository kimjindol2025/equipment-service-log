-- ========================================
-- 빅워시 장비 AS 이력 카드 시스템
-- DB 스키마 v1.0
-- Created: 2026-04-08
-- ========================================

-- 고객사 관리
CREATE TABLE customers (
  id          SERIAL PRIMARY KEY,
  name        VARCHAR(100) NOT NULL UNIQUE,
  phone       VARCHAR(20),
  address     TEXT,
  contact_person VARCHAR(50),
  email       VARCHAR(100),
  created_at  TIMESTAMP DEFAULT NOW(),
  updated_at  TIMESTAMP DEFAULT NOW()
);

-- 장비 관리
CREATE TABLE equipment (
  id          SERIAL PRIMARY KEY,
  customer_id INT NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
  name        VARCHAR(100) NOT NULL,           -- 고압세척기, 스팀청소기 등
  model       VARCHAR(100),
  serial_no   VARCHAR(100) UNIQUE NOT NULL,
  installed_at DATE,
  purchase_date DATE,

  -- QR 관련
  qr_token    UUID NOT NULL DEFAULT gen_random_uuid() UNIQUE,  -- QR URL 키
  qr_url      VARCHAR(255),                    -- 생성된 QR URL (고객 조회용)

  -- 점검 일정
  next_check  DATE,
  warranty_until DATE,

  -- 상태
  status      VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active','inactive','repair')),
  notes       TEXT,

  created_at  TIMESTAMP DEFAULT NOW(),
  updated_at  TIMESTAMP DEFAULT NOW(),

  CONSTRAINT equipment_customer_fk FOREIGN KEY (customer_id) REFERENCES customers(id)
);

-- AS 이력 관리
CREATE TABLE service_logs (
  id           SERIAL PRIMARY KEY,
  equipment_id INT NOT NULL REFERENCES equipment(id) ON DELETE CASCADE,

  -- 기본 정보
  serviced_at  DATE NOT NULL,
  service_type VARCHAR(50) NOT NULL CHECK (service_type IN ('maintenance','repair','inspection','replacement','request')),

  -- 상세 내용
  symptom      TEXT,                          -- 고장 증상
  action       TEXT,                          -- 처리 내용 (어떤 부품을 교체했는지 등)
  result       VARCHAR(50) CHECK (result IN ('success','partial','failed','pending','completed'))

  -- 부품 정보
  parts_used   JSONB,                         -- [{name: str, qty: int, unit_price: float, category: str}]
  labor_cost   NUMERIC(10, 2),                -- 공임료
  total_cost   NUMERIC(10, 2),                -- 총 비용

  -- 담당자 정보
  technician   VARCHAR(50) NOT NULL,          -- 담당자명
  technician_id INT,                          -- 담당자 ID (향후 확장)

  -- 첨부 자료
  photos       TEXT[],                        -- 이미지 URL 배열
  attachment   TEXT,                          -- 추가 문서 URL

  -- 다음 일정
  next_check   DATE,
  notes        TEXT,

  created_at   TIMESTAMP DEFAULT NOW(),
  updated_at   TIMESTAMP DEFAULT NOW(),

  CONSTRAINT service_logs_equipment_fk FOREIGN KEY (equipment_id) REFERENCES equipment(id)
);

-- 부품 단가표
CREATE TABLE parts_catalog (
  id          SERIAL PRIMARY KEY,
  name        VARCHAR(100) NOT NULL UNIQUE,
  category    VARCHAR(50),                    -- pump, hose, motor, seal, etc.
  unit_price  NUMERIC(10, 2) NOT NULL,
  supplier    VARCHAR(100),
  stock_qty   INT DEFAULT 0,
  notes       TEXT,
  created_at  TIMESTAMP DEFAULT NOW(),
  updated_at  TIMESTAMP DEFAULT NOW()
);

-- 기술자 관리 (향후 확장)
CREATE TABLE technicians (
  id          SERIAL PRIMARY KEY,
  name        VARCHAR(50) NOT NULL UNIQUE,
  phone       VARCHAR(20),
  email       VARCHAR(100),
  qualification VARCHAR(100),
  assigned_equipment INT[],                   -- 담당 장비 ID 배열
  created_at  TIMESTAMP DEFAULT NOW()
);

-- ========================================
-- 인덱스 (조회 성능 최적화)
-- ========================================

CREATE INDEX idx_equipment_customer ON equipment(customer_id);
CREATE INDEX idx_equipment_qr_token ON equipment(qr_token);
CREATE INDEX idx_service_logs_equipment ON service_logs(equipment_id);
CREATE INDEX idx_service_logs_serviced_at ON service_logs(serviced_at DESC);
CREATE INDEX idx_service_logs_technician ON service_logs(technician);

-- ========================================
-- 뷰 (자주 쓰는 쿼리)
-- ========================================

-- 장비별 최근 AS 이력
CREATE OR REPLACE VIEW equipment_latest_service AS
SELECT
  e.id,
  e.name,
  e.model,
  c.name as customer_name,
  sl.serviced_at,
  sl.action,
  sl.technician,
  sl.total_cost,
  e.next_check,
  CASE
    WHEN e.next_check <= CURRENT_DATE THEN '점검 대기'
    WHEN e.next_check <= CURRENT_DATE + INTERVAL '7 days' THEN '1주 이내 점검'
    ELSE '정상'
  END as status
FROM equipment e
LEFT JOIN customers c ON e.customer_id = c.id
LEFT JOIN LATERAL (
  SELECT * FROM service_logs
  WHERE equipment_id = e.id
  ORDER BY serviced_at DESC
  LIMIT 1
) sl ON TRUE
ORDER BY e.next_check;

-- 고객별 장비 수 및 최근 AS 통계
CREATE OR REPLACE VIEW customer_equipment_summary AS
SELECT
  c.id,
  c.name,
  COUNT(e.id) as equipment_count,
  COUNT(sl.id) as total_service_logs,
  MAX(sl.serviced_at) as last_service_date,
  SUM(sl.total_cost)::NUMERIC(15, 2) as total_service_cost
FROM customers c
LEFT JOIN equipment e ON c.id = e.customer_id
LEFT JOIN service_logs sl ON e.id = sl.equipment_id
GROUP BY c.id, c.name
ORDER BY c.name;

-- ========================================
-- 샘플 데이터 (테스트용)
-- ========================================

-- 고객사 시드
INSERT INTO customers (name, phone, address, contact_person, email) VALUES
  ('OO세차장', '031-123-4567', '경기도 수원시 팔달구', '김영수', 'contact@washco.kr'),
  ('빅워시 직영점', '031-888-9999', '경기도 성남시', '이순신', 'bigwash@example.com'),
  ('클린 24시', '02-777-8888', '서울시 강남구', '박민지', 'clean24@example.com')
ON CONFLICT (name) DO NOTHING;

-- 부품 단가표 시드
INSERT INTO parts_catalog (name, category, unit_price, supplier) VALUES
  ('고압 펌프', 'pump', 850000, '대영기계'),
  ('호스 어셈블리', 'hose', 120000, '신도업체'),
  ('모터 (3HP)', 'motor', 450000, '현대전기'),
  ('메인 씰', 'seal', 25000, '일본 SKF'),
  ('온수기 히터', 'heater', 380000, '독일 Bosch'),
  ('압력 게이지', 'gauge', 35000, '일본 SMC'),
  ('사워헤드 노즐', 'nozzle', 45000, '스위스 Kaeser')
ON CONFLICT (name) DO NOTHING;
