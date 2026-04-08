#!/bin/bash
# equipment-service-log/scripts/run.sh
# 빌드 후 FreeLang 서버 실행

set -e

BASE_DIR="/data/data/com.termux/files/home/equipment-service-log"
FREELANG_V4="/data/data/com.termux/files/home/freelang-v4"

echo "=== Running equipment-service-log ==="

# 1. 빌드
bash "$BASE_DIR/scripts/build.sh"

# 2. 서버 실행 (FreeLang v4 런타임 사용)
echo ""
echo "Starting server..."
cd "$BASE_DIR"
ts-node "$FREELANG_V4/src/main.ts" "$BASE_DIR/server-combined.fl"
