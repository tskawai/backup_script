# バックアップスクリプト

このスクリプトは、指定したディレクトリを圧縮してバックアップを取るためのものです。cron と組み合わせて定期的に実行できます。

## 機能

- **複数ディレクトリ対応**: 複数のディレクトリを同時にバックアップ可能
- **差分バックアップ対応**: 初回はフルバックアップ、以降は変更されたファイルのみをバックアップ
- 指定ディレクトリを tar.gz 形式で圧縮してバックアップ
- 日時を含むファイル名で保存（ディレクトリ名も含む）
  - フルバックアップ: `backup_home_potato_Program_full_2024-01-15_14-30-00.tar.gz`
  - 差分バックアップ: `backup_home_potato_Program_inc_2024-01-15_14-30-00.tar.gz`
- 各ディレクトリごとに独立したスナップショットファイルで差分を管理
- バックアップ実行ログの記録
- 古いバックアップの自動削除機能（30 日以上前）
- 変更がない場合はバックアップをスキップ
- 1 つのディレクトリでエラーが発生しても他のディレクトリのバックアップは続行

## 使用方法

### 基本的な実行

```bash
./backup_dir.sh
```

### cron での定期実行

crontab を編集して定期実行を設定します：

```bash
crontab -e
```

例：毎日午前 2 時に実行

```
0 2 * * * /home/potato/Program/shell_script/backup_script/backup_dir.sh
```

例：毎週日曜日の午前 3 時に実行

```
0 3 * * 0 /home/potato/Program/shell_script/backup_script/backup_dir.sh
```

## 圧縮方法の選択肢

現在のスクリプトは **tar.gz (gzip)** を使用しています。他の圧縮方法に変更する場合は、以下のように修正できます：

### テキストファイルの圧縮率の目安

テキストファイル（ソースコード、設定ファイル、ログファイルなど）の場合、一般的な圧縮率は以下の通りです：

| 圧縮方法  | 圧縮率 | 削減率 | 処理速度 | 推奨用途                   |
| --------- | ------ | ------ | -------- | -------------------------- |
| **gzip**  | 20-40% | 60-80% | 速い     | バランス重視（現在の設定） |
| **bzip2** | 15-30% | 70-85% | やや遅い | より高い圧縮率が必要な場合 |
| **xz**    | 10-25% | 75-90% | 最も遅い | 最高の圧縮率が必要な場合   |
| **zip**   | 30-50% | 50-70% | 速い     | Windows 互換性が必要な場合 |

**例**: 100MB のテキストファイルの場合

- gzip: 約 20-40MB（60-80%削減）
- bzip2: 約 15-30MB（70-85%削減）
- xz: 約 10-25MB（75-90%削減）

### 1. tar.gz (gzip) - 現在の設定（推奨）

**メリット**:

- バランスが良い（処理速度と圧縮率のバランスが優れている）
- 最も一般的で互換性が高い
- テキストファイルで約 60-80%の圧縮率

**デメリット**:

- bzip2 や xz より圧縮率は低い

```bash
tar -czf "$BACKUP_FILE" -C "$(dirname "$SOURCE")" "$(basename "$SOURCE")"
```

### 2. tar.bz2 (bzip2)

**メリット**:

- gzip より約 10-20%高い圧縮率
- テキストファイルで約 70-85%の圧縮率

**デメリット**:

- 処理がやや遅い（gzip の 2-3 倍の時間）

```bash
tar -cjf "$BACKUP_FILE" -C "$(dirname "$SOURCE")" "$(basename "$SOURCE")"
```

ファイル名も変更：

```bash
BACKUP_FILE="${DESTINATION}backup_${SOURCE_NAME}_${BACKUP_TYPE}_${DATE}.tar.bz2"
```

### 3. tar.xz

**メリット**:

- 最も高い圧縮率
- テキストファイルで約 75-90%の圧縮率

**デメリット**:

- 処理が最も遅い（gzip の 5-10 倍の時間）
- メモリ使用量が多い

```bash
tar -cJf "$BACKUP_FILE" -C "$(dirname "$SOURCE")" "$(basename "$SOURCE")"
```

ファイル名も変更：

```bash
BACKUP_FILE="${DESTINATION}backup_${SOURCE_NAME}_${BACKUP_TYPE}_${DATE}.tar.xz"
```

### 4. zip

**メリット**:

- Windows でも開ける、互換性が高い
- 処理速度は速い

**デメリット**:

- 圧縮率は低め（テキストファイルで約 50-70%）

```bash
zip -r "$BACKUP_FILE" "$SOURCE"
```

ファイル名も変更：

```bash
BACKUP_FILE="${DESTINATION}backup_${SOURCE_NAME}_${BACKUP_TYPE}_${DATE}.zip"
```

### 圧縮率のテスト

実際のデータで圧縮率をテストしたい場合は、`test_compression.sh` スクリプトを使用できます：

```bash
# テスト対象ディレクトリを指定（デフォルト: /home/potato/Program）
./test_compression.sh [テスト対象ディレクトリ]

# 例: 小さなサンプルディレクトリでテスト
./test_compression.sh /home/potato/Program/shell_script
```

このスクリプトは、gzip、bzip2、xz の圧縮率と処理時間を比較して表示します。

## 設定のカスタマイズ

### バックアップ元・先の変更

スクリプト内の以下の変数を編集してください：

```bash
# バックアップ元ディレクトリ（配列で複数指定可能）
SOURCES=(
    "/home/potato/Program"
    "/home/potato/Documents"
    "/home/potato/Downloads"
)

# バックアップ先ディレクトリ
DESTINATION="/media/potato/KioxiaSSD/backup/"
```

### 複数ディレクトリのバックアップ

このスクリプトは複数のディレクトリを同時にバックアップできます。各ディレクトリごとに：

- 個別のバックアップファイルが作成されます
- 個別のスナップショットファイルで差分を管理します
- ファイル名にはディレクトリ名が含まれます（例: `backup_home_potato_Program_full_2024-01-15_14-30-00.tar.gz`）

**例：複数ディレクトリを指定**

```bash
SOURCES=(
    "/home/potato/Program"
    "/home/potato/Documents"
    "/etc"
    "/var/log"
)
```

各ディレクトリは独立してバックアップされるため、1 つのディレクトリでエラーが発生しても他のディレクトリのバックアップは続行されます。

### 除外パスの追加

特定のファイルやディレクトリを除外する場合：

```bash
tar -czf "$BACKUP_FILE" \
  --exclude="node_modules" \
  --exclude="*.log" \
  --exclude=".git" \
  -C "$(dirname "$SOURCE")" "$(basename "$SOURCE")"
```

### 古いバックアップの自動削除

スクリプトは自動的に 30 日以上前のバックアップを削除します。各ディレクトリごとに個別に削除されるため、特定のディレクトリのバックアップのみを削除することも可能です。

日数を変更する場合は、`backup_directory` 関数内の以下の行を編集してください：

```bash
find "$DESTINATION" -name "backup_${SOURCE_NAME}_*.tar.gz" -mtime +30 -delete
```

`+30` の部分を変更してください（例: `+7` で 7 日以上前）。

## バックアップの復元

### 自動復元スクリプトを使用（推奨）

復元スクリプト `restore_backup.sh` を使用すると、フルバックアップとすべての差分バックアップを自動的に適用します。

```bash
# 最新のフルバックアップとすべての差分バックアップを復元
./restore_backup.sh [復元先ディレクトリ]

# 例: 現在のディレクトリのrestoredフォルダに復元
./restore_backup.sh ./restored

# 特定のフルバックアップから復元
./restore_backup.sh ./restored /media/potato/KioxiaSSD/backup/backup_home_potato_Program_full_2024-01-15_14-30-00.tar.gz

# 複数ディレクトリをバックアップしている場合、各ディレクトリごとに復元する必要があります
./restore_backup.sh ./restored_program /media/potato/KioxiaSSD/backup/backup_home_potato_Program_full_2024-01-15_14-30-00.tar.gz
./restore_backup.sh ./restored_documents /media/potato/KioxiaSSD/backup/backup_home_potato_Documents_full_2024-01-15_14-30-00.tar.gz
```

### 手動で復元する場合

差分バックアップを使用している場合、**フルバックアップとすべての差分バックアップを順番に適用**する必要があります。

**単一ディレクトリの場合:**

```bash
# 1. フルバックアップを復元
tar -xzf backup_home_potato_Program_full_2024-01-15_14-30-00.tar.gz -C /path/to/restore/

# 2. その後の差分バックアップを時系列順に適用
tar -xzf backup_home_potato_Program_inc_2024-01-15_18-00-00.tar.gz -C /path/to/restore/
tar -xzf backup_home_potato_Program_inc_2024-01-16_02-00-00.tar.gz -C /path/to/restore/
# ... 以降の差分バックアップも順番に適用
```

**複数ディレクトリをバックアップしている場合:**
各ディレクトリごとに個別のバックアップファイルが作成されているため、復元するディレクトリごとに上記の手順を繰り返してください。

**重要**:

- 差分バックアップは、対応するフルバックアップと組み合わせて使用する必要があります
- フルバックアップが削除された場合、その後の差分バックアップは使用できません
- 各ディレクトリのバックアップは独立しているため、特定のディレクトリのみを復元することも可能です

### バックアップの内容を確認

```bash
# アーカイブの内容を確認
tar -tzf backup_home_potato_Program_full_2024-01-15_14-30-00.tar.gz
tar -tzf backup_home_potato_Program_inc_2024-01-15_18-00-00.tar.gz

# 複数ディレクトリをバックアップしている場合、各ディレクトリごとに確認
tar -tzf backup_home_potato_Documents_full_2024-01-15_14-30-00.tar.gz
```

## 差分バックアップの仕組み

1. **初回実行**: 各ディレクトリごとのスナップショットファイル（`.backup_<ディレクトリ名>.snar`）が存在しないため、フルバックアップを実行します。
2. **2 回目以降**: 各ディレクトリのスナップショットファイルを参照して、前回のバックアップ以降に変更されたファイルのみをバックアップします。
3. **変更がない場合**: 差分バックアップファイルは作成されず、ログに記録されます。

### スナップショットファイルの管理

複数ディレクトリをバックアップしている場合、各ディレクトリごとに個別のスナップショットファイルが作成されます：

- `/home/potato/Program` → `.backup_home_potato_Program.snar`
- `/home/potato/Documents` → `.backup_home_potato_Documents.snar`
- `/etc` → `.backup_etc.snar`

### フルバックアップを再作成する場合

特定のディレクトリのスナップショットファイルを削除すると、次回実行時にそのディレクトリのフルバックアップが作成されます：

```bash
# 特定のディレクトリのフルバックアップを再作成
rm /media/potato/KioxiaSSD/backup/.backup_home_potato_Program.snar

# すべてのディレクトリのフルバックアップを再作成
rm /media/potato/KioxiaSSD/backup/.backup_*.snar
```

または、定期的にフルバックアップを取るように cron を設定することもできます（例: 毎週日曜日にフルバックアップ、平日は差分バックアップ）。

## ログファイル

バックアップの実行結果は `backup.log` に記録されます：

**単一ディレクトリの場合:**

```
2024-01-15 14:30:00: フルバックアップを開始します...
2024-01-15 14:35:23: fullバックアップ成功 - /media/potato/KioxiaSSD/backup/backup_home_potato_Program_full_2024-01-15_14-30-00.tar.gz (サイズ: 1.2G)
2024-01-15 18:00:00: 差分バックアップを開始します...
2024-01-15 18:02:15: incバックアップ成功 - /media/potato/KioxiaSSD/backup/backup_home_potato_Program_inc_2024-01-15_18-00-00.tar.gz (サイズ: 45M)
2024-01-16 02:00:00: 変更がありませんでした。バックアップをスキップします。
```

**複数ディレクトリの場合:**

```
2024-01-15 14:30:00: =========================================
2024-01-15 14:30:00: バックアップ処理を開始します（対象: 3個のディレクトリ）
2024-01-15 14:30:00: =========================================
2024-01-15 14:30:00: =========================================
2024-01-15 14:30:00: バックアップ対象: /home/potato/Program
2024-01-15 14:30:00: フルバックアップを開始します...
2024-01-15 14:35:23: fullバックアップ成功 - /media/potato/KioxiaSSD/backup/backup_home_potato_Program_full_2024-01-15_14-30-00.tar.gz (サイズ: 1.2G)
2024-01-15 14:35:24: =========================================
2024-01-15 14:35:24: バックアップ対象: /home/potato/Documents
2024-01-15 14:35:24: フルバックアップを開始します...
2024-01-15 14:38:45: fullバックアップ成功 - /media/potato/KioxiaSSD/backup/backup_home_potato_Documents_full_2024-01-15_14-35-24.tar.gz (サイズ: 850M)
2024-01-15 14:38:46: =========================================
2024-01-15 14:38:46: バックアップ対象: /etc
2024-01-15 14:38:46: フルバックアップを開始します...
2024-01-15 14:40:12: fullバックアップ成功 - /media/potato/KioxiaSSD/backup/backup_etc_full_2024-01-15_14-38-46.tar.gz (サイズ: 120M)
2024-01-15 14:40:12: =========================================
2024-01-15 14:40:12: バックアップ処理が完了しました
2024-01-15 14:40:12: 成功: 3個 / 失敗: 0個 / 合計: 3個
2024-01-15 14:40:12: =========================================
```

## スクリプトの安全性チェック

このスクリプトには以下の安全性チェックが実装されています：

1. **バックアップ元ディレクトリの存在確認**: バックアップ元が存在しない場合はエラーで終了
2. **バックアップ先の書き込み権限確認**: 書き込み権限がない場合はエラーで終了
3. **ディスク容量チェック**: 最低 1GB の空き容量が必要（不足している場合はエラーで終了）
4. **バックアップファイルの整合性確認**: 作成されたバックアップファイルが正しく作成されたか確認
5. **スナップショットファイルの整合性チェック**: 破損している場合は自動的にフルバックアップに切り替え
6. **エラーログの記録**: tar コマンドのエラーは `backup_error.log` に記録

## トラブルシューティング

### 権限エラーが発生する場合

スクリプトに実行権限を付与してください：

```bash
chmod +x backup_dir.sh
```

### ディスク容量不足の場合

スクリプトは自動的に 1GB 以上の空き容量をチェックします。不足している場合は：

- 古いバックアップを削除する
- `DESTINATION` を変更する
- ディスク容量を増やす

### バックアップ先がマウントされていない場合

cron 実行時に外部ドライブがマウントされていない可能性があります。以下のいずれかの方法で対処できます：

1. **マウント確認を追加**: cron の前にマウント確認スクリプトを実行
2. **マウントスクリプトを実行**: バックアップ前にマウントを確実にする

例：crontab でマウント確認を追加

```bash
0 2 * * * mountpoint -q /media/potato/KioxiaSSD || mount /dev/sdX1 /media/potato/KioxiaSSD && /home/potato/Program/shell_script/backup_script/backup_dir.sh
```

### バックアップファイルが破損している場合

スクリプトは自動的にバックアップファイルの整合性を確認します。破損が検出された場合は：

- 破損したファイルは自動的に削除されます
- エラーログに記録されます
- 次回のバックアップで再試行されます

### エラーログの確認

バックアップエラーの詳細は `backup_error.log` に記録されます：

```bash
cat /media/potato/KioxiaSSD/backup/backup_error.log
```

## ライセンス

このプロジェクトは [MIT License](LICENSE) の下で公開されています。

Copyright (c) 2025 Toshihide KAWAI

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
