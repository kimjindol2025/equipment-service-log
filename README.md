# 🔧 빅워시 장비 AS 이력 카드 시스템

**상태**: Day 1 — DB 스키마 작성 중

## 📐 기술 스택
- **언어**: FreeLang v9 (기존 프로젝트 라우트 확장)
- **데이터베이스**: PostgreSQL
- **인증**: 기존 FreeLang 인증 모듈 재사용
- **QR 생성**: FreeLang stdlib

## 🗓 로드맵
| Phase | 기간 | 핵심 결과물 |
|---|---|---|
| 1 | Day 1 | DB 스키마 + API 라우트 |
| 2 | Day 2~3 | 관리자 대시보드 |
| 3 | Day 4~6 | 고객 포털 페이지 |
| 4 | Day 7 | QR 생성/출력 |
| 5 | Day 8 | 기존 데이터 시드 |
| 6 | Day 9~10 | AI 진단 (선택) |

## 📁 프로젝트 구조
```
schema/       - DB 스키마 SQL
routes/       - API 엔드포인트
lib/          - QR 생성, AI 모듈
pages/        - 프론트엔드 페이지
scripts/      - 데이터 시드, 마이그레이션
tests/        - 테스트 (Day 3)
```
