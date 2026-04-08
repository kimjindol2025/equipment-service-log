#!/bin/bash
# equipment-service-log/scripts/build.sh
# FreeLang 파일들을 합본하여 server-combined.fl 생성

set -e

BASE_DIR="/data/data/com.termux/files/home/equipment-service-log"
OUTPUT="$BASE_DIR/server-combined.fl"

echo "=== Building equipment-service-log ==="

# 의존성 순서:
# helpers.fl → db.fl → migrate.fl → auth.fl → equipment.fl → service_log.fl → customer.fl → router.fl → server.fl

cat \
  "$BASE_DIR/lib/helpers.fl" \
  "$BASE_DIR/routes/db.fl" \
  "$BASE_DIR/routes/migrate.fl" \
  "$BASE_DIR/routes/auth.fl" \
  "$BASE_DIR/routes/equipment.fl" \
  "$BASE_DIR/routes/service_log.fl" \
  "$BASE_DIR/routes/customer.fl" \
  "$BASE_DIR/routes/router.fl" \
  "$BASE_DIR/core/server.fl" \
  > "$OUTPUT"

LINES=$(wc -l < "$OUTPUT")
echo "✓ Built: $OUTPUT ($LINES lines)"
echo "Ready to run: ts-node /path/to/freelang-v4/src/main.ts $OUTPUT"
