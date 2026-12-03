# G10 2026 Docker 操作キット（試作版 0.2）

2026-12-03 / 教員用検証・学生への展開準備

## 配置

ZIPを展開し、既存の `I:\docker-image\g10-2026` に `.ps1` 4本と `.cmd` 4本を配置する。`compose.yaml` は確認用の現行構成も同梱しているが、既存ファイルを無条件に上書きしない。既存の backups フォルダは保持する。

Docker Desktop を起動して Engine が利用可能になってから操作する。管理者権限は通常不要だが、学校のポリシーに従う。

## 操作

| ダブルクリック | PowerShell | 動作 |
|---|---|---|
| start.cmd | ` .\start.ps1` | Node-RED 起動 |
| stop.cmd | ` .\stop.ps1` | 停止して NAS に保存（停止のまま） |
| backup.cmd | ` .\backup.ps1` | 一時停止して保存、成功後に元の稼働状態へ戻す |
| restore.cmd | ` .\restore.ps1` | 最新バックアップを復元、停止のまま |

ブラウザ: http://localhost:1881 （教員用の現行ポート）。学生用のポート変更は別途検討する。

初回は PowerShell で `docker compose up -d`、`docker compose ps`、`docker compose stop`、`docker compose down` の意味を確認する。`down -v` は使用しない。

## 注意

- 作業終了前にフローをデプロイする。実機に接続した状態での停止・復元は安全を確認して行う。
- stop.cmd は backup.ps1 -LeaveStopped を呼ぶ。事前に stop する必要はない。成功表示と backups 内のファイルを確認してからログアウトする。
- backup は /data 全体を日時付き tar.gz に保存する。NAS を直接コンテナにマウントしない。バックアップには認証情報も含まれ得るので個人領域で管理する。
- restore は RESTORE と入力して確認する。既存データを backups/before-restore に退避してから置き換える。復元後は start.cmd を実行する。復元失敗時の自動ロールバックはない。失敗した場合は起動せず教員に相談する。
- 別 PC では Docker Desktop、同一の Compose 設定、互換性のあるイメージが必要。I ドライブの同じフォルダを利用する。移動元で stop.cmd、移動先で restore.cmd、start.cmd の順。両 PC で並行作業しない。
- .cmd は PowerShell の実行ポリシーを変更しない。ブロックされた場合は学校の管理方針に従う。ダウンロード由来のブロックは信頼できるファイルと確認した上で管理者に相談する。ポリシーを一律緩和しない。
- コマンドウィンドウは pause で停止する。エラー表示を確認する。復元のキャンセルも正常終了扱いであり、Finished は復元成功を保証しない。
- 対象は g10-2026 / Node-RED 4.1.5 / g10-2026_node_red_data。昨年度のプロジェクトは操作しない。イメージを変更した場合はスクリプトも見直す。

## 教員用検証

1. start.cmd で起動し、テストフローをデプロイする。
2. backup.cmd を実行し、アーカイブ生成と再起動を確認する。
3. stop.cmd を実行し、別のアーカイブが生成され、コンテナが停止することを確認する。
4. start.cmd で起動し、コメントを追加してデプロイする。
5. restore.cmd で RESTORE と入力し、復元前の退避と停止状態を確認する。
6. start.cmd で起動し、コメントが消えてバックアップ時点に戻ることを確認する。
7. 別 PC でも同様に復元を検証する。学生用 PC の実行ポリシー、Docker の導入可否も確認する。

既存 backup.ps1 / restore.ps1 の詳細は同梱の G10_2026_backup_restore_README.md 参照。今回のキットは Windows/Docker 実機未検証。基本環境の永続化のみ教員 PC で確認済み。
