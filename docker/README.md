# 生産管理システム実習 — Docker / Node-RED 環境

2026年度 第4Q｜操作キット Ver.0.2｜2026-12-03

Docker Desktop 上で Node-RED を実行するための共通環境です。作業データはローカルの名前付きボリュームに保持し、授業終了時に I ドライブ（NAS）へバックアップします。

現時点では教員用PCで基本動作を検証済みです。学生用PCへの展開、PLC通信、Dashboard、SQLite の導入は別途検証します。

## 1. 配置・初回起動

Docker Desktop（Windows / WSL2）を起動し、Engine が利用可能であることを確認してください。PowerShell 5.1 以降を使用します。学校の管理方針に従って導入してください。

このディレクトリの `compose.yaml`、`.cmd` 4本、`.ps1` 4本を同じ作業フォルダに配置します。教員用の検証時は `I:\docker-image\g10-2026` を使用しています。既存の設定や `backups` を無条件に上書き・削除しないでください。

```text
 g10-2026/
 ├── compose.yaml
 ├── README.md
 ├── start.cmd    / start.ps1
 ├── stop.cmd     / stop.ps1
 ├── backup.cmd   / backup.ps1
 ├── restore.cmd  / restore.ps1
 └── backups/                 # 自動生成・Git管理対象外
     ├── g10-2026-日時-識別子.tar.gz
     └── before-restore/      # 復元前の退避（必要時）
```

初回は作業フォルダで PowerShell を開き、次のコマンドを実行します。

```powershell
docker compose config
docker compose up -d
docker compose ps
```

ブラウザで [http://localhost:1881](http://localhost:1881) を開きます（現行の検証用ポート）。学生用の最終ポートは別途決定します。

初回実習では `docker compose stop`（停止）、`docker compose down`（コンテナ・ネットワークの削除）の意味も確認します。名前付きボリュームは通常の `down` では保持されます。**`docker compose down -v` は実行しないでください。**

## 2. 日常操作

Docker Desktop を起動してから、エクスプローラーで `.cmd` をダブルクリックするか、作業フォルダで PowerShell コマンドを実行します。

| 操作 | ダブルクリック | PowerShell | 動作 |
|---|---|---|---|
| 実習開始 | `start.cmd` | ` .\start.ps1` | Node-RED を起動 |
| 実習終了 | `stop.cmd` | ` .\stop.ps1` | 停止 → NASへ保存 → 停止のまま |
| 任意の保存 | `backup.cmd` | ` .\backup.ps1` | 停止 → 保存 → 成功時に元の稼働状態へ戻す |
| 復元 | `restore.cmd` | ` .\restore.ps1` | 最新バックアップから復元 → 停止のまま |

通常の授業では、開始時に `start.cmd`、終了時に `stop.cmd` を使います。終了前には必ずフローをデプロイし、保存成功の表示と `backups` 内のファイルを確認してからログアウトしてください。事前に手動で停止する必要はありません。

`backup.cmd` は稼働中にも実行できますが、その間は PLC 通信・データ収集が中断します。実機接続中は安全を確認してから操作してください。

## 3. バックアップから復元する

1. `restore.cmd` を実行します（事前停止は不要）。
2. 表示される復元元ファイルと復元先を確認します。
3. 実行する場合は大文字で `RESTORE` と入力します。それ以外はキャンセルです。
4. `Restore complete.` を確認します。復元後は停止状態です。
5. `start.cmd` で起動し、ブラウザでフローを確認します。

復元前に既存データは `backups/before-restore/` に退避されます。通常は `backups/` 直下の最新ファイルが選択され、退避フォルダは自動選択の対象外です。変更前に戻したい場合、復元直前に `stop.cmd` を実行すると新しいバックアップが作成されるため注意してください。

過去のファイルを指定する場合は PowerShell で実行します。

```powershell
.\restore.ps1 -Archive '.\backups\実際のファイル名.tar.gz'
```

`Finished` の表示だけで復元成功とは判断しないでください。キャンセルも正常終了扱いになります。失敗時の自動ロールバックはありません。エラーが出た場合は起動せず、教員に相談してください。

## 4. 別のPCに移行する

移動元でデプロイ後に `stop.cmd` を実行し、バックアップ成功を確認します。移動先で Docker Desktop を起動し、同じ個人用 I ドライブの作業フォルダを開き、`restore.cmd` → `start.cmd` の順に実行します。

移動先には同一の Compose 設定、互換性のある Docker 環境・イメージ（追加ノードのネイティブ依存関係については同一アーキテクチャ）が必要です。両PCで並行作業しないでください。別PCでの実機検証は今後実施します。

## 5. 保存方式と技術仕様（参考）

| 項目 | 現行設定 |
|---|---|
| Compose プロジェクト | `g10-2026` |
| Node-RED イメージ | `nodered/node-red:4.1.5` |
| 名前付きボリューム | `g10-2026_node_red_data` → `/data` |
| ポート | `127.0.0.1:1881:1880`（PC内のみ） |
| タイムゾーン | `Asia/Tokyo` |

NAS をコンテナへ直接マウントしません。バックアップ時は Node-RED を停止し、補助コンテナで `/data` 全体を圧縮します。`docker cp` で Windows の一時領域へ取り出し、Windows 経由で NAS へコピーします。SHA-256 でコピーの一致を確認し、成功したファイルだけを日時付きの `.tar.gz` として確定します。

ファイル名の日時は **UTC（日本時間より9時間前）** です。過去のバックアップは上書き・自動削除しません。保存容量・保持期間は別途検討します。

復元時はアーカイブを補助コンテナで展開検証し、既存ボリュームがあれば停止・退避してから `/data` を置き換えます。ボリュームがなければ Compose で作成します。通常の復元対象は `settings.js` を含むバックアップで、未初期化状態の退避アーカイブは手動確認用です。

フロー・設定・保存済み認証情報や暗号化キー・`/data` 内の追加ノードおよび SQLite DB は保存対象です。メモリ上だけの変数、`/data` 外のファイル、PLC プログラム、Windows のネットワーク設定、Docker Desktop 本体は対象外です。SQLite・追加ノードを含む復元は導入後に再検証します。

PowerShell の追加オプション：

```powershell
.\backup.ps1 -LeaveStopped  # 保存後も停止（stop.ps1 と同等の保存処理）
Get-ExecutionPolicy -List  # 実行ポリシーの確認
```

## 6. 注意事項

- 自分の信頼できるバックアップだけを復元してください。認証情報を含み得るため `backups/` や個人の DB は GitHub に登録しないでください。
- スクリプトの同時実行、復元中の起動、`docker compose down -v` を避けてください。ローカルと NAS の空き容量も必要です。
- `.cmd` は実行ポリシーを変更しません。実行が拒否された場合は学校の管理方針に従い、一律の緩和は行わないでください。
- `.cmd` は結果確認のため `pause` します。バックアップ失敗時は停止したままの場合があります。
- 現行スクリプトは上表のプロジェクト名・イメージ・ボリュームを前提としています。イメージ等を変更するときはスクリプトも見直してください。
- 現行ポートは localhost 限定です。他の端末からのアクセスは別途ネットワーク設定・認証・学校の許可を検討します。

## 7. 検証状況（教員用）

2026-12-03 の教員用PCでの検証結果：

- [x] Node-RED の起動、コンテナ再作成後のフロー保持
- [x] `stop.cmd` による停止と NAS 保存
- [x] `start.cmd` による再開
- [x] `restore.cmd` による最新ファイル選択、停止、退避、復元、復元後のフロー確認
- [x] `backup.cmd` による新しいアーカイブ生成
- [ ] `backup.cmd` 実行後の稼働状態の個別確認
- [ ] Windows 再起動後の保持、別PC移行、学生アカウントでの実行
- [ ] PLC 通信・Dashboard・SQLite 導入、および追加機能を含むバックアップ・復元

参考：[Node-RED Docker](https://nodered.org/docs/getting-started/docker) / [Docker volumes](https://docs.docker.com/engine/storage/volumes/) / [docker cp](https://docs.docker.com/reference/cli/docker/container/cp/) / [docker compose config](https://docs.docker.com/reference/cli/docker/compose/config/)
