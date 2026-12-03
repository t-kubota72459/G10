# 2026年度 第4Q 生産管理システム実習 — Docker環境構築記録

- 作成日：2026年12月3日
- 更新日：2026年12月3日
- 版：Ver.0.3
- 対象：教員用の環境構築・検証記録（学生配布用手順書ではない）
- 関連資料：`G10_2026_project_policy.md`
- 授業用リポジトリ：[G10](https://github.com/t-kubota72459/G10)

## 1. 目的・基本方針

本科目では、KENTEIくんと三菱製PLCを管理対象とし、PC上のNode-REDで設備の状態監視、生産実績の収集・蓄積・可視化を行う。

2024年度は Raspberry Pi 上で Node-RED を稼働させ、2025年度は Docker を利用した。教員の経験では Docker の方がトラブルが少なかったため、2026年度も Docker を採用する。

Docker 自体の習得を主目的とせず、学生が生産管理システムの構築に集中できるよう、実行環境を統一し、作業データの保存・復旧を容易にする。教員用PCで標準環境を検証した後、学生用PCに展開する。

## 2. 学校のPC・ストレージ環境

| 項目 | 確認内容 |
|---|---|
| 学生用PC | 使用PCの固定は明示されていないが、実質的には毎回同じPCを使用 |
| I: ドライブ | NAS上のユーザー個人用フォルダ。各学生に割り当てられ、本人が読み書き可能 |
| ユーザーフォルダ | NASへのマッピングがあるとの教員説明。すべてのサブフォルダがNAS上にあるとは限らない |
| Desktop | ローカル |
| 学生用Docker環境 | 現時点では今回の環境は未展開 |
| ローカルデータの保持 | 学生用PCでログアウト・再起動後に保持されるかは未検証 |

学生が別のPCを使用する場合にも再開できるよう、NASをバックアップ・移行先として利用する方針とする。

## 3. 昨年度の教員用環境の調査

### 3.1 Docker Desktop の状態

2026年12月3日に教員用PCで Docker Desktop を久しぶりに起動したところ、昨年度の Compose プロジェクト `my-fa-system` が残っており、Node-RED と OpenPLC の両コンテナが稼働した。

```powershell
docker compose ls
```

```text
NAME                STATUS              CONFIG FILES
my-fa-system        running(2)          I:\docker-image\my-fa-system\docker-compose.yml
```

| 項目 | 確認結果 |
|---|---|
| Docker | Docker Desktop / WSL2 / x64 |
| Node-RED | v4.1.5 |
| Node.js | v20.20.0 |
| Node-RED 公開ポート | 1880 |
| OpenPLC 公開ポート | 8080、502（設定・画面から確認） |
| 追加ノード | 現在の `/data/package.json` に依存パッケージの登録なし |
| フロー | 現在の `/data` に昨年度の `flows.json` は見当たらない |

バージョンは今回起動したコンテナの値であり、昨年度の授業時点のバージョンとは限らない。

### 3.2 昨年度の Compose 設定

保存先：`I:\docker-image\my-fa-system\docker-compose.yml`

主要設定を以下に整理する（原文の文字化けしていたコメントは省略。OpenPLCのポート行は画面と設定の情報に基づいて整形したもので、原本の厳密な転記ではない）。

```yaml
services:
  openplc:
    build:
      context: .
      dockerfile: Dockerfile.openplc
    container_name: openplc
    ports:
      - "8080:8080"
      - "502:502"
    volumes:
      - ./openplc_v3_data:/workdir/OpenPLC_v3/scripts
    restart: unless-stopped

  node-red:
    image: nodered/node-red:latest
    container_name: node-red
    user: root
    ports:
      - "1880:1880"
    depends_on:
      - openplc
    volumes:
      - ./node_red_data:/data
    restart: unless-stopped
```

昨年度の環境は削除・更新せず、今年度の環境を別プロジェクトとして構築する。

## 4. NASへのバインドマウントの問題

### 4.1 調査結果

Windows側の `I:\docker-image\my-fa-system\node_red_data` は当初空だった。一方、コンテナ内の `/data` には `settings.js`、`package.json`、設定ファイル等が存在した。

```powershell
docker inspect node-red --format '{{json .Mounts}}'
docker exec node-red ls -la /data
docker exec node-red cat /data/package.json
docker logs --tail 50 node-red
```

`docker inspect` では `Type: bind`、`Source: I:\docker-image\my-fa-system\node_red_data`、`Destination: /data`、`RW: true` が確認された。しかし、実際のファイルの見え方は一致しなかった。起動ログには `Creating new flow file` と表示された。

### 4.2 双方向テスト

昨年度のプロジェクトディレクトリで以下を実行した。

```powershell
docker exec node-red touch /data/mount_test.txt
Get-ChildItem .\node_red_data -Force
Set-Content .\node_red_data\host_test.txt "test"
docker exec node-red ls -la /data
```

| テスト | 結果 |
|---|---|
| コンテナで作ったファイルをWindowsから確認 | 見えない |
| Windowsで作ったファイルをコンテナから確認 | 見えない |
| 各環境でのファイル作成 | 成功 |

今回の環境ではNASへのバインドマウントが意図どおりに機能していないことを確認した。I: がユーザー単位で割り当てられたネットワークドライブであることが原因の有力候補だが、詳細な原因の特定や昨年度のデータの復元は実施していない。NAS上のデータが消失したと断定しない。

## 5. 今年度の保存方式

Dockerの名前付きボリューム（Named Volume）を採用し、稼働中のデータをNASに直接マウントしない。NASは設定ファイル、バックアップ、提出物の保存に使用する。

```mermaid
flowchart TD
    PLC[三菱製PLC] -->|状態・実績情報| NR[Node-RED コンテナ]
    NR <--> V[名前付きボリューム /data]
    NR <--> B[PCのブラウザ]
    V -->|バックアップ| NAS[I: ドライブ / NAS]
    NAS -->|復元| V
```

上図のバックアップ・復元は教員用PCで検証済み（第8節）。PLC通信は未検証。

| データ | 保存先 |
|---|---|
| Dockerイメージ・コンテナ | ローカルのDocker管理領域 |
| Node-REDフロー・設定・追加ノード | 名前付きボリューム `/data` |
| 稼働中のSQLite DB（導入予定） | `/data` 配下 |
| Composeファイル | I: ドライブ（Windows側で読み込む） |
| バックアップ・成果物 | I: ドライブ |

### 5.1 Docker Desktop の保存先確認

Docker Desktop の **Settings → Resources → Advanced → Disk image location** を確認した。

```text
C:\Users\<ユーザー名>\AppData\Local\Docker\wsl
```

PowerShellで次のコマンドを実行した。

```powershell
$env:USERPROFILE
$env:LOCALAPPDATA
$env:APPDATA
Get-Item $env:USERPROFILE, "$env:USERPROFILE\AppData", $env:LOCALAPPDATA -Force |
    Format-List FullName,Attributes,LinkType,Target
```

教員用PCでは `USERPROFILE`、`AppData`、`AppData\Local` にジャンクションやシンボリックリンクは確認されず、通常のローカルディレクトリと判断した。Docker Desktop の保存先は変更しない。学生用PCについては別途確認する。

## 6. 今年度用の最小環境の構築（実施済み）

### 6.1 ディレクトリの作成

教員用PCの PowerShell で実行する。

```powershell
New-Item -ItemType Directory -Path I:\docker-image\g10-2026 -Force
cd I:\docker-image\g10-2026
notepad compose.yaml
```

### 6.2 compose.yaml

以下を保存する。今回採用した最小構成であり、追加ノードを含む最終配布版ではない。

```yaml
name: g10-2026

services:
  node-red:
    image: nodered/node-red:4.1.5
    ports:
      - "127.0.0.1:1881:1880"
    environment:
      TZ: Asia/Tokyo
    volumes:
      - node_red_data:/data

volumes:
  node_red_data:
```

| 設定 | 意図 |
|---|---|
| `name: g10-2026` | 昨年度のプロジェクトと分離 |
| `nodered/node-red:4.1.5` | 教員用PCで確認したバージョンに暫定固定 |
| `127.0.0.1:1881:1880` | 同一PCからのアクセスに限定し、昨年度の1880番と競合させない |
| `TZ: Asia/Tokyo` | 日本時間を使用 |
| `node_red_data:/data` | Docker管理領域に実行データを永続化 |
| `user: root` なし | 公式イメージの標準ユーザーを利用 |
| OpenPLC なし | 今回は実機PLCを管理対象とするため、学生用最小構成から除外 |
| `restart` 指定なし | 実習時に明示的に起動する |

ポート1881は教員用の検証設定である。学生配布版のポートは未確定。

### 6.3 起動・確認

```powershell
docker compose config
docker compose up -d
docker compose ps
```

ブラウザで [http://localhost:1881](http://localhost:1881) にアクセスする。昨年度の環境は [http://localhost:1880](http://localhost:1880) を使用する。

初期フローには `/data` にボリュームをマウントするよう促す警告コメントが表示された。コメントに名前付きボリューム利用時は無視できる旨が記載されている。今回の設定はこれに該当する。

必要に応じて次のコマンドで確認できる。

```powershell
docker volume ls
docker inspect (docker compose ps -q node-red) --format '{{json .Mounts}}'
```

想定ボリューム名：`g10-2026_node_red_data`。マウントの `Type` が `volume`、`Destination` が `/data` であることを確認する（今回の会話にはこのコマンドの実行結果は記録されていない）。

## 7. 永続化の検証（成功）

Node-REDで簡単なテストフローを作成・デプロイした後、コンテナを削除・再作成した。

```powershell
docker compose down
docker compose up -d
```

実行結果（抜粋）：

```text
Container g10-2026-node-red-1  Removed
Network g10-2026_default       Removed
Network g10-2026_default       Created
Container g10-2026-node-red-1  Started
```

ブラウザで再確認したところ、作成したフローが残っていた。教員用PCにおけるコンテナ再作成後のフロー永続化は確認済みである。

**注意：** `docker compose down -v` は名前付きボリュームも削除するため、通常の実習運用では使用しない。Docker Desktopの初期化やボリューム削除もデータ消失につながる。コンテナ再作成後の保持と、PC再起動・別PCへの移行後の保持は別の検証項目である。

## 8. NASへのバックアップ・復元（実装・基本検証済み）

操作キット Ver.0.2 を作成し、教員用PCの `I:\docker-image\g10-2026` に配置した。Docker Desktop を起動してから実行する。PowerShell 4本と、それらを呼ぶ CMD 4本で構成する。CMD はダブルクリックで起動でき、実行ポリシーを変更しない。初回は Compose コマンドの意味を学び、以降の定型操作は自動化する。

### 8.1 操作と実装仕様

| CMD | PowerShell | 動作 |
|---|---|---|
| `start.cmd` | `./start.ps1` | Node-RED 起動 |
| `stop.cmd` | `./stop.ps1` | `backup.ps1 -LeaveStopped` を呼び、停止・保存 |
| `backup.cmd` | `./backup.ps1` | 停止・保存し、成功時に元が稼働中なら再起動 |
| `restore.cmd` | `./restore.ps1` | 最新のバックアップを復元し、停止状態で終了 |

バックアップは `/data` 全体を補助コンテナで圧縮し、`docker cp` でWindows側の一時領域へ取得、NASへコピーする。SHA-256でコピーの一致を確認してから保存する。NASは直接マウントしない。ファイル名は `g10-2026-yyyyMMdd-HHmmss-fff-識別子.tar.gz`（UTC、日本時間より9時間前）。過去のバックアップは自動削除しない。

復元では `backups/` 直下の対象ファイルを名前の降順で選択する。`-Archive` で個別指定も可能。`RESTORE` 入力で確認し、アーカイブを検証、Node-REDを停止、既存データを `backups/before-restore/` に退避してから置換する。退避ファイルは自動選択の対象外。復元失敗時の自動ロールバックは未実装。失敗時は起動せず退避データを確認する。キャンセル時も CMD の Finished 表示だけでは成功と判断しない。

スクリプトは `g10-2026`、`nodered/node-red:4.1.5`、`g10-2026_node_red_data` を前提としている。イメージ変更時は各スクリプトの設定検証も更新する。

### 8.2 教員用PCでの実機検証（2026-12-03）

| 検証 | 結果 |
|---|---|
| `stop.cmd` を稼働中に実行 | 停止成功、NASに日時付きアーカイブ生成 |
| `start.cmd` | 起動成功、同一コンテナで再開 |
| テストフロー変更・デプロイ後に `restore.cmd` | 最新ファイル選択、RESTORE確認、自動停止、復元前退避、正常終了 |
| 復元後に `start.cmd` | 元のフローへの復旧を教員が確認 |
| 稼働中に `backup.cmd` | 新規アーカイブ生成、過去のアーカイブも保持。実行後の稼働状態は個別確認未実施 |
| 別PCへの移行 | 未検証 |
| SQLite・追加ノードを含む復元 | 未検証 |

上記は実際の画面・実行ログ・教員報告に基づく。スクリプトはこの検証で修正を要しなかった。学生アカウントでの実行可否は別途確認する。

### 8.3 通常運用とPC移行

通常はデプロイ後に `stop.cmd`、次回は `start.cmd`。任意の保存は `backup.cmd`。稼働中のバックアップでは通信・収集が中断する。復元テストで変更前へ戻す場合は変更後に `stop.cmd` を実行しない（最新バックアップが更新されるため）。

PC移行時は移動元で `stop.cmd`、移動先で同じ個人用NASフォルダを開き `restore.cmd`、`start.cmd` の順に実行する。移動先に互換性のあるDocker Desktop、同じCompose設定・イメージが必要。両PCで並行作業しない。フロー、設定、保存済み認証情報・キー、`/data` 内の追加ノードとSQLite DBはアーカイブ対象。メモリだけの変数、PLCプログラム、Windowsネットワーク設定、Docker本体は対象外。実機接続時は停止・復元前に安全を確認する。

## 9. GitHub管理と追加機能

教員報告により、G10リポジトリの `docker/` に操作キットを登録し、昨年度の `setup.md` と `network_config.md` をアーカイブして commit & push 済み。公開リポジトリには個人バックアップや認証情報を登録しない。`.gitignore` には `backups/`、`*.tar.gz`、`node_red_data/`、DB関連ファイル、`.env` を追加する方針（リポジトリ照会時点で `docker/.gitignore` は見つからず、追加未確認）。

```text
docker/
├── compose.yaml
├── README.md
├── start.cmd / start.ps1
├── stop.cmd / stop.ps1
├── backup.cmd / backup.ps1
├── restore.cmd / restore.ps1
└── archive/2025/   # 過年度資料の整理案
```

READMEに初回構築・日常操作・バックアップと復元の仕様を統合する。旧 `G10_2026_backup_restore_README.md` は統合後不要。詳細な学生向け初回構築教材 `setup.md` は必要に応じて整備し、`network_config.md` は必要になった段階で改訂する。過年度のファイアウォール全プロファイル許可はそのまま踏襲しない。現行ポート公開は localhost 限定。

| 機能 | 方針 |
|---|---|
| 三菱PLC通信 | `node-red-contrib-mcprotocol` を優先検証。機種・SLMP設定を確認 |
| ダッシュボード | `@flowfuse/node-red-dashboard` を候補とし、既存教材との互換性確認 |
| SQLite | `node-red-node-sqlite` を候補とし、DBは `/data` 配下に保存 |
| その他 | Modbus、メール、MQTT、クラウドは必要性に応じ検討。LINE Notifyは不採用 |
| 配布 | 動作確認済みバージョンを固定。Dockerfileは必要になれば追加 |

## 10. 進捗・未確認事項（2026年12月3日時点）

- [x] 昨年度環境・NASマウント問題の調査
- [x] 教員用PCで最小Compose環境の構築とフロー永続化
- [x] 操作キット8本の作成・教員用PCでの基本動作検証
- [x] NASへのバックアップ・復元と復元前退避
- [x] 昨年度資料のアーカイブ・操作キットの commit & push（教員報告）
- [ ] `.gitignore` の追加確認
- [ ] `backup.cmd` 実行後の稼働状態の個別確認
- [ ] Windows再起動・ログアウト後のデータ保持
- [ ] 別PCでの復元・学生アカウントでの実行
- [ ] PLC通信・Dashboard・SQLiteの導入検証
- [ ] 追加ノード・SQLite込みのバックアップ・復元
- [ ] 最終配布バージョン固定、学生用PCへの展開、今年度版setup.md整備

次は追加ノードを順次導入し、PLC実機通信・データ蓄積を検証する。学生PCでのDocker導入可否、ライセンス・管理者権限、実行ポリシー、ネットワーク設定も展開前に確認する。

## 11. 参考資料

以下は今後の実装・確認に利用する公式ドキュメントの入口。

- [Node-RED: Running under Docker](https://nodered.org/docs/getting-started/docker)
- [Docker: Volumes](https://docs.docker.com/engine/storage/volumes/)
- [Docker: Bind mounts](https://docs.docker.com/engine/storage/bind-mounts/)
- [Docker: WSL 2 backend](https://docs.docker.com/desktop/features/wsl/)
- [SQLite: How To Corrupt An SQLite Database File](https://www.sqlite.org/howtocorrupt.html)

---

本記録は教員との検討および提示されたPowerShell出力・画面・実施報告を基に作成した。未実施の操作や候補技術を検証済みとして扱わない。昨年度のDocker環境には変更を加えていない。公開用の記録では個人のユーザー名を一般化した。
