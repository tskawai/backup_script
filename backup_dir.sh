#!/bin/bash

# エラー時に即座に終了
set -euo pipefail

# バックアップ元ディレクトリ（配列で複数指定可能）
# 例: SOURCES=("/home/potato/Program" "/home/potato/Documents" "/etc")
SOURCES=(
    "/home/potato/Program"
    # 複数のディレクトリを追加する場合は、以下のようにコメントを外して追加してください
    # "/home/potato/Documents"
    # "/home/potato/Downloads"
)

# バックアップ先ディレクトリ
DESTINATION="/media/potato/KioxiaSSD/backup/"

# ログファイル
LOG_FILE="${DESTINATION}backup.log"

# 日付をファイル名に含める（YYYY-MM-DD形式）
DATE=$(date +%Y-%m-%d_%H-%M-%S)

# ログ出力関数
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S'): $1" | tee -a "$LOG_FILE" 2>/dev/null || echo "$(date '+%Y-%m-%d %H:%M:%S'): $1"
}

# エラー処理関数
error_exit() {
    log "エラー: $1"
    exit 1
}

# 警告処理関数（エラーで終了せずに続行）
warn() {
    log "警告: $1"
}

# ディレクトリ名から安全なファイル名を生成する関数
get_safe_name() {
    echo "$1" | sed 's|/|_|g' | sed 's|^_||' | sed 's|_$||'
}

# 単一ディレクトリのバックアップを実行する関数
backup_directory() {
    local SOURCE="$1"
    local SOURCE_NAME=$(get_safe_name "$SOURCE")
    local SNAPSHOT_FILE="${DESTINATION}.backup_${SOURCE_NAME}.snar"
    local BACKUP_TYPE=""
    local BACKUP_FILE=""

    log "========================================="
    log "バックアップ対象: $SOURCE"

    # バックアップ元ディレクトリの存在確認
    if [ ! -d "$SOURCE" ]; then
        warn "バックアップ元ディレクトリが存在しません: $SOURCE (スキップします)"
        return 1
    fi

    # スナップショットファイルの整合性チェック（存在する場合）
    if [ -f "$SNAPSHOT_FILE" ] && [ ! -s "$SNAPSHOT_FILE" ]; then
        warn "スナップショットファイルが空です。フルバックアップを実行します。"
        rm -f "$SNAPSHOT_FILE"
    fi

    # フルバックアップか差分バックアップかを判定
    if [ ! -f "$SNAPSHOT_FILE" ]; then
        # スナップショットファイルが存在しない場合はフルバックアップ
        BACKUP_TYPE="full"
        BACKUP_FILE="${DESTINATION}backup_${SOURCE_NAME}_full_${DATE}.tar.gz"
        log "フルバックアップを開始します..."

        # フルバックアップを実行（スナップショットファイルも作成）
        if ! tar -czf "$BACKUP_FILE" \
            --listed-incremental="$SNAPSHOT_FILE" \
            -C "$(dirname "$SOURCE")" "$(basename "$SOURCE")" 2>>"${DESTINATION}backup_error.log"; then
            warn "フルバックアップの作成に失敗しました: $SOURCE"
            return 1
        fi
    else
        # スナップショットファイルが存在する場合は差分バックアップ
        BACKUP_TYPE="inc"
        BACKUP_FILE="${DESTINATION}backup_${SOURCE_NAME}_inc_${DATE}.tar.gz"
        log "差分バックアップを開始します..."

        # 差分バックアップを実行（既存のスナップショットファイルを使用）
        if ! tar -czf "$BACKUP_FILE" \
            --listed-incremental="$SNAPSHOT_FILE" \
            -C "$(dirname "$SOURCE")" "$(basename "$SOURCE")" 2>>"${DESTINATION}backup_error.log"; then
            warn "差分バックアップの作成に失敗しました: $SOURCE"
            return 1
        fi

        # 差分バックアップが空の場合（変更がない場合）
        if [ ! -s "$BACKUP_FILE" ]; then
            rm -f "$BACKUP_FILE"
            log "変更がありませんでした。バックアップをスキップします。"
            return 0
        fi
    fi

    # バックアップファイルの存在確認
    if [ ! -f "$BACKUP_FILE" ]; then
        warn "バックアップファイルが作成されませんでした: $BACKUP_FILE"
        return 1
    fi

    # バックアップファイルの整合性確認（tarでテスト）
    if ! tar -tzf "$BACKUP_FILE" >/dev/null 2>&1; then
        rm -f "$BACKUP_FILE"
        warn "バックアップファイルが破損しています。削除しました: $BACKUP_FILE"
        return 1
    fi

    # バックアップ成功
    BACKUP_SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
    log "${BACKUP_TYPE}バックアップ成功 - $BACKUP_FILE (サイズ: $BACKUP_SIZE)"

    # 古いバックアップを削除（30日以上前のものを削除）
    find "$DESTINATION" -name "backup_${SOURCE_NAME}_*.tar.gz" -mtime +30 -delete 2>/dev/null || true

    # 古いスナップショットファイルも削除（フルバックアップが削除された場合に備えて）
    LATEST_FULL=$(ls -t "${DESTINATION}backup_${SOURCE_NAME}_full_"*.tar.gz 2>/dev/null | head -1)
    if [ -z "$LATEST_FULL" ]; then
        log "警告: フルバックアップが見つかりません。次回はフルバックアップが実行されます。"
        rm -f "$SNAPSHOT_FILE"
    fi

    return 0
}

# バックアップ元ディレクトリの確認
if [ ${#SOURCES[@]} -eq 0 ]; then
    error_exit "バックアップ元ディレクトリが指定されていません"
fi

# バックアップ先ディレクトリが存在しない場合は作成
if ! mkdir -p "$DESTINATION" 2>/dev/null; then
    error_exit "バックアップ先ディレクトリを作成できません: $DESTINATION"
fi

# バックアップ先の書き込み権限確認
if [ ! -w "$DESTINATION" ]; then
    error_exit "バックアップ先ディレクトリに書き込み権限がありません: $DESTINATION"
fi

# ディスク容量の簡易チェック（最低1GBの空き容量が必要）
AVAILABLE_SPACE=$(df "$DESTINATION" 2>/dev/null | awk 'NR==2 {print $4}' || echo "0")
if [ -z "$AVAILABLE_SPACE" ] || [ "$AVAILABLE_SPACE" = "0" ]; then
    log "警告: ディスク容量の確認に失敗しました。バックアップを続行します。"
elif [ "$AVAILABLE_SPACE" -lt 1048576 ]; then  # 1GB = 1048576 KB
    error_exit "バックアップ先のディスク容量が不足しています（空き容量: $(($AVAILABLE_SPACE / 1024))MB）"
fi

# 各ディレクトリをバックアップ
SUCCESS_COUNT=0
FAIL_COUNT=0
TOTAL_COUNT=${#SOURCES[@]}

log "========================================="
log "バックアップ処理を開始します（対象: ${TOTAL_COUNT}個のディレクトリ）"
log "========================================="

for SOURCE in "${SOURCES[@]}"; do
    if backup_directory "$SOURCE"; then
        SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
    else
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
done

log "========================================="
log "バックアップ処理が完了しました"
log "成功: ${SUCCESS_COUNT}個 / 失敗: ${FAIL_COUNT}個 / 合計: ${TOTAL_COUNT}個"
log "========================================="

# すべて失敗した場合はエラーで終了
if [ $SUCCESS_COUNT -eq 0 ] && [ $FAIL_COUNT -gt 0 ]; then
    error_exit "すべてのバックアップが失敗しました"
fi

exit 0
