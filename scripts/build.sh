#!/bin/bash
# equipment-service-log/scripts/build.sh
# FreeLang 파일들을 합본하여 server-combined.fl 생성

set -e

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUTPUT="$BASE_DIR/server-combined.fl"
TEMP_OUTPUT="$BASE_DIR/.server-combined-tmp-$$.fl"

# 에러 발생 시 임시 파일 정리
trap 'rm -f "$TEMP_OUTPUT" "$OUTPUT"' ERR

echo "=== Building equipment-service-log ==="

# 파일 존재 확인
FILES=(
  "$BASE_DIR/lib/helpers.fl"
  "$BASE_DIR/routes/db.fl"
  "$BASE_DIR/routes/migrate.fl"
  "$BASE_DIR/routes/auth.fl"
  "$BASE_DIR/routes/equipment.fl"
  "$BASE_DIR/routes/service_log.fl"
  "$BASE_DIR/routes/customer.fl"
  "$BASE_DIR/routes/router.fl"
  "$BASE_DIR/core/server.fl"
)

for file in "${FILES[@]}"; do
  if [[ ! -f "$file" ]]; then
    echo "[ERROR] Required file not found: $file"
    exit 1
  fi
done

# 의존성 순서:
# helpers.fl → db.fl → migrate.fl → auth.fl → equipment.fl → service_log.fl → customer.fl → router.fl → server.fl

cat "${FILES[@]}" > "$TEMP_OUTPUT"

# 임시 파일이 성공적으로 생성되었으면 최종 출력으로 이동
mv "$TEMP_OUTPUT" "$OUTPUT"

LINES=$(wc -l < "$OUTPUT")
echo "✓ Built: $OUTPUT ($LINES lines)"
echo "Ready to run: ts-node /path/to/freelang-v4/src/main.ts $OUTPUT"
