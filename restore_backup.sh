#!/bin/bash

# バックアップ復元スクリプト
# 使用方法: ./restore_backup.sh [復元先ディレクトリ] [バックアップファイル名（オプション）]

# バックアップ先ディレクトリ
BACKUP_DIR="/media/potato/KioxiaSSD/backup/"

# 復元先ディレクトリ（引数で指定、なければ現在のディレクトリ）
RESTORE_TO="${1:-./restored}"

# 指定されたバックアップファイル（引数で指定、なければ最新のフルバックアップ）
if [ -n "$2" ]; then
    BACKUP_FILE="$2"
else
    # 最新のフルバックアップを検索
    BACKUP_FILE=$(ls -t "${BACKUP_DIR}backup_full_"*.tar.gz 2>/dev/null | head -1)
    if [ -z "$BACKUP_FILE" ]; then
        echo "エラー: フルバックアップが見つかりません。"
        exit 1
    fi
fi

# バックアップファイルが存在するか確認
if [ ! -f "$BACKUP_FILE" ]; then
    echo "エラー: バックアップファイルが見つかりません: $BACKUP_FILE"
    exit 1
fi

echo "復元を開始します..."
echo "バックアップファイル: $BACKUP_FILE"
echo "復元先: $RESTORE_TO"
echo ""

# 復元先ディレクトリを作成
mkdir -p "$RESTORE_TO"

# フルバックアップか差分バックアップかを判定
if [[ "$BACKUP_FILE" == *"backup_full_"* ]]; then
    echo "フルバックアップを復元中..."

    # フルバックアップを復元
    tar -xzf "$BACKUP_FILE" -C "$RESTORE_TO"

    if [ $? -eq 0 ]; then
        echo "フルバックアップの復元が完了しました。"

        # このフルバックアップ以降の差分バックアップを検索
        FULL_DATE=$(basename "$BACKUP_FILE" | sed 's/backup_full_\(.*\)\.tar\.gz/\1/')
        # フルバックアップのタイムスタンプを取得
        FULL_TIMESTAMP=$(date -d "${FULL_DATE//_/ }" +%s 2>/dev/null || echo "0")

        # すべての差分バックアップを時系列順にソートして、フルバックアップより後のものを抽出
        INCREMENTAL_BACKUPS=""
        for inc_file in "${BACKUP_DIR}backup_inc_"*.tar.gz; do
            if [ -f "$inc_file" ]; then
                INC_DATE=$(basename "$inc_file" | sed 's/backup_inc_\(.*\)\.tar\.gz/\1/')
                INC_TIMESTAMP=$(date -d "${INC_DATE//_/ }" +%s 2>/dev/null || echo "0")
                if [ "$INC_TIMESTAMP" -gt "$FULL_TIMESTAMP" ]; then
                    INCREMENTAL_BACKUPS="${INCREMENTAL_BACKUPS}${inc_file}\n"
                fi
            fi
        done
        # 時系列順にソート
        INCREMENTAL_BACKUPS=$(echo -e "$INCREMENTAL_BACKUPS" | sort)

        if [ -n "$INCREMENTAL_BACKUPS" ]; then
            echo ""
            echo "差分バックアップを適用します..."
            echo "$INCREMENTAL_BACKUPS" | while read inc_file; do
                if [ -f "$inc_file" ]; then
                    echo "適用中: $(basename "$inc_file")"
                    tar -xzf "$inc_file" -C "$RESTORE_TO"
                fi
            done
            echo "すべての差分バックアップの適用が完了しました。"
        fi
    else
        echo "エラー: 復元に失敗しました。"
        exit 1
    fi
else
    echo "警告: 差分バックアップのみを指定しています。"
    echo "差分バックアップを復元するには、まず対応するフルバックアップを復元する必要があります。"
    echo ""
    echo "対応するフルバックアップを検索中..."

    # この差分バックアップより前の最新のフルバックアップを検索
    INC_DATE=$(basename "$BACKUP_FILE" | sed 's/backup_inc_\(.*\)\.tar\.gz/\1/')
    INC_TIMESTAMP=$(date -d "${INC_DATE//_/ }" +%s 2>/dev/null || echo "0")

    LATEST_FULL=""
    LATEST_FULL_TIMESTAMP=0
    for full_file in "${BACKUP_DIR}backup_full_"*.tar.gz; do
        if [ -f "$full_file" ]; then
            FULL_DATE=$(basename "$full_file" | sed 's/backup_full_\(.*\)\.tar\.gz/\1/')
            FULL_TIMESTAMP=$(date -d "${FULL_DATE//_/ }" +%s 2>/dev/null || echo "0")
            if [ "$FULL_TIMESTAMP" -le "$INC_TIMESTAMP" ] && [ "$FULL_TIMESTAMP" -gt "$LATEST_FULL_TIMESTAMP" ]; then
                LATEST_FULL="$full_file"
                LATEST_FULL_TIMESTAMP="$FULL_TIMESTAMP"
            fi
        fi
    done

    if [ -n "$LATEST_FULL" ]; then
        echo "見つかりました: $(basename "$LATEST_FULL")"
        echo ""
        echo "まずフルバックアップを復元します..."
        tar -xzf "$LATEST_FULL" -C "$RESTORE_TO"

        if [ $? -eq 0 ]; then
            echo "フルバックアップの復元が完了しました。"
            echo ""
            echo "指定された差分バックアップを適用します..."
            tar -xzf "$BACKUP_FILE" -C "$RESTORE_TO"
            echo "復元が完了しました。"
        else
            echo "エラー: フルバックアップの復元に失敗しました。"
            exit 1
        fi
    else
        echo "エラー: 対応するフルバックアップが見つかりません。"
        exit 1
    fi
fi

echo ""
echo "復元が完了しました。復元先: $RESTORE_TO"

