#!/bin/bash

# 圧縮率をテストするスクリプト
# 使用方法: ./test_compression.sh [テスト対象ディレクトリ]

TEST_DIR="${1:-/home/potato/Program}"
TEST_DIR_NAME=$(echo "$TEST_DIR" | sed 's|/|_|g' | sed 's|^_||' | sed 's|_$||')
TEMP_DIR="/tmp/compression_test_$$"
DATE=$(date +%Y-%m-%d_%H-%M-%S)

mkdir -p "$TEMP_DIR"

echo "========================================="
echo "圧縮率テスト: $TEST_DIR"
echo "========================================="
echo ""

# 元のサイズを取得
ORIGINAL_SIZE=$(du -sb "$TEST_DIR" 2>/dev/null | cut -f1)
if [ -z "$ORIGINAL_SIZE" ] || [ "$ORIGINAL_SIZE" = "0" ]; then
    echo "エラー: ディレクトリのサイズを取得できませんでした: $TEST_DIR"
    exit 1
fi
ORIGINAL_SIZE_MB=$(awk "BEGIN {printf \"%.2f\", $ORIGINAL_SIZE / 1024 / 1024}")
ORIGINAL_SIZE_GB=$(awk "BEGIN {printf \"%.2f\", $ORIGINAL_SIZE / 1024 / 1024 / 1024}")
if [ $(echo "$ORIGINAL_SIZE_GB >= 1" | bc 2>/dev/null || echo "0") = "1" ]; then
    echo "元のサイズ: ${ORIGINAL_SIZE_GB} GB (${ORIGINAL_SIZE_MB} MB)"
else
    echo "元のサイズ: ${ORIGINAL_SIZE_MB} MB"
fi
echo ""

# 1. gzip (現在の設定)
echo "1. gzip (現在の設定) をテスト中..."
GZIP_FILE="${TEMP_DIR}/test_gzip_${DATE}.tar.gz"
time tar -czf "$GZIP_FILE" -C "$(dirname "$TEST_DIR")" "$(basename "$TEST_DIR")" 2>/dev/null
GZIP_SIZE=$(stat -f%z "$GZIP_FILE" 2>/dev/null || stat -c%s "$GZIP_FILE" 2>/dev/null || du -sb "$GZIP_FILE" 2>/dev/null | cut -f1)
GZIP_SIZE_MB=$(awk "BEGIN {printf \"%.2f\", $GZIP_SIZE / 1024 / 1024}")
GZIP_RATIO=$(awk "BEGIN {printf \"%.1f\", ($GZIP_SIZE * 100) / $ORIGINAL_SIZE}")
GZIP_REDUCTION=$(awk "BEGIN {printf \"%.1f\", 100 - ($GZIP_SIZE * 100) / $ORIGINAL_SIZE}")
echo "  圧縮後サイズ: ${GZIP_SIZE_MB} MB"
echo "  圧縮率: ${GZIP_RATIO}% (${GZIP_REDUCTION}%削減)"
echo ""

# 2. bzip2
echo "2. bzip2 をテスト中..."
BZIP2_FILE="${TEMP_DIR}/test_bzip2_${DATE}.tar.bz2"
time tar -cjf "$BZIP2_FILE" -C "$(dirname "$TEST_DIR")" "$(basename "$TEST_DIR")" 2>/dev/null
BZIP2_SIZE=$(stat -f%z "$BZIP2_FILE" 2>/dev/null || stat -c%s "$BZIP2_FILE" 2>/dev/null || du -sb "$BZIP2_FILE" 2>/dev/null | cut -f1)
BZIP2_SIZE_MB=$(awk "BEGIN {printf \"%.2f\", $BZIP2_SIZE / 1024 / 1024}")
BZIP2_RATIO=$(awk "BEGIN {printf \"%.1f\", ($BZIP2_SIZE * 100) / $ORIGINAL_SIZE}")
BZIP2_REDUCTION=$(awk "BEGIN {printf \"%.1f\", 100 - ($BZIP2_SIZE * 100) / $ORIGINAL_SIZE}")
echo "  圧縮後サイズ: ${BZIP2_SIZE_MB} MB"
echo "  圧縮率: ${BZIP2_RATIO}% (${BZIP2_REDUCTION}%削減)"
echo ""

# 3. xz
echo "3. xz をテスト中..."
XZ_FILE="${TEMP_DIR}/test_xz_${DATE}.tar.xz"
time tar -cJf "$XZ_FILE" -C "$(dirname "$TEST_DIR")" "$(basename "$TEST_DIR")" 2>/dev/null
XZ_SIZE=$(stat -f%z "$XZ_FILE" 2>/dev/null || stat -c%s "$XZ_FILE" 2>/dev/null || du -sb "$XZ_FILE" 2>/dev/null | cut -f1)
XZ_SIZE_MB=$(awk "BEGIN {printf \"%.2f\", $XZ_SIZE / 1024 / 1024}")
XZ_RATIO=$(awk "BEGIN {printf \"%.1f\", ($XZ_SIZE * 100) / $ORIGINAL_SIZE}")
XZ_REDUCTION=$(awk "BEGIN {printf \"%.1f\", 100 - ($XZ_SIZE * 100) / $ORIGINAL_SIZE}")
echo "  圧縮後サイズ: ${XZ_SIZE_MB} MB"
echo "  圧縮率: ${XZ_RATIO}% (${XZ_REDUCTION}%削減)"
echo ""

# 比較結果
echo "========================================="
echo "比較結果"
echo "========================================="
echo "元のサイズ: ${ORIGINAL_SIZE_MB} MB"
echo ""
echo "gzip:  ${GZIP_SIZE_MB} MB (${GZIP_RATIO}%) - ${GZIP_REDUCTION}%削減"
echo "bzip2: ${BZIP2_SIZE_MB} MB (${BZIP2_RATIO}%) - ${BZIP2_REDUCTION}%削減"
if [ -n "$XZ_SIZE" ] && [ "$XZ_SIZE" -gt 0 ]; then
    echo "xz:    ${XZ_SIZE_MB} MB (${XZ_RATIO}%) - ${XZ_REDUCTION}%削減"
fi
echo ""

# 推奨
echo "========================================="
echo "推奨"
echo "========================================="
if [ -n "$XZ_SIZE" ] && [ "$XZ_SIZE" -gt 0 ]; then
    BEST_SIZE=$GZIP_SIZE
    BEST_METHOD="gzip"
    if [ "$BZIP2_SIZE" -lt "$BEST_SIZE" ]; then
        BEST_SIZE=$BZIP2_SIZE
        BEST_METHOD="bzip2"
    fi
    if [ "$XZ_SIZE" -lt "$BEST_SIZE" ]; then
        BEST_SIZE=$XZ_SIZE
        BEST_METHOD="xz"
    fi
    echo "最も高い圧縮率: $BEST_METHOD"
    echo ""
    echo "バランスを考慮した推奨:"
    BZIP2_DIFF=$(awk "BEGIN {printf \"%.0f\", 100 - ($BZIP2_SIZE * 100) / $GZIP_SIZE}")
    if [ "$BZIP2_SIZE" -lt "$GZIP_SIZE" ] && [ "$BZIP2_DIFF" -gt 5 ]; then
        echo "  → bzip2 が gzip より約 ${BZIP2_DIFF}% 小さく、処理時間の増加は許容範囲内です"
    else
        echo "  → gzip が速度と圧縮率のバランスが良いです"
    fi
else
    BZIP2_DIFF=$(awk "BEGIN {printf \"%.0f\", 100 - ($BZIP2_SIZE * 100) / $GZIP_SIZE}")
    if [ "$BZIP2_SIZE" -lt "$GZIP_SIZE" ] && [ "$BZIP2_DIFF" -gt 5 ]; then
        echo "  → bzip2 が gzip より約 ${BZIP2_DIFF}% 小さく、処理時間の増加は許容範囲内です"
    else
        echo "  → gzip が速度と圧縮率のバランスが良いです"
    fi
fi

# クリーンアップ
rm -rf "$TEMP_DIR"

