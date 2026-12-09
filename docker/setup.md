# Docker環境のセットアップ・運用手順

2026年度 第4Q 生産管理システム実習（G10）  
2026年12月3日｜Ver.0.2（案）

## 1. 目的

本実習では、PC上でNode-REDを動作させ、後の実習でPLCから設備の状態や生産実績を取得する。

今回は、そのための実行環境を構築し、自分でNode-REDを起動・停止できるようにする。

| 使用するもの | 役割 |
|---|---|
| Git / GitHub | 教材・環境設定ファイルの取得 |
| Docker Desktop | Node-REDの実行環境 |
| Node-RED | 生産管理システムの構築 |

WSLとDocker Desktopは実習用PCに導入済みである。Gitの操作は教材取得（`git clone`）のみを扱う。GitHubアカウントは不要である。

## 2. 初回セットアップ

### 2.1 Gitの準備

Windows PowerShellを開き、次のコマンドを実行する。

```powershell
git --version
```

バージョン番号が表示されれば、インストールは不要である。Gitが見つからない場合は次のコマンドを実行する。

```powershell
winget install --id Git.Git -e --source winget
```

インストール完了後、PowerShellを閉じて開き直し、再度 `git --version` を実行する。

インストールできない場合は教員に申し出る。学校のPCの設定や権限を独自に変更しない。

### 2.2 教材の取得

PowerShellで次のコマンドを実行する。

```powershell
cd I:\
git clone -b docker-dist --single-branch --depth 1 https://github.com/t-kubota72459/G10.git
```

個人用Iドライブに `G10` フォルダが作成される。エクスプローラーで `I:\G10\docker` を開き、`compose.yaml`、`start.cmd`、`stop.cmd` があることを確認する。

すでに `I:\G10` が存在する場合は、削除や上書きをせず教員に相談する。教材の取得は初回のみ行う。

### 2.3 Node-RED実行環境の構築

Docker Desktopを起動し、Docker Engineが起動するまで待つ。

PowerShellで次のコマンドを順番に実行する。

```powershell
cd I:\G10\docker
docker compose config
docker compose up -d
docker compose ps
```

初回は必要なイメージがダウンロードされる。`docker compose ps` の結果で `node-red` が稼働中（Up）であることを確認する。

ブラウザで次のURLを開く。

[http://localhost:1881](http://localhost:1881)

Node-REDの編集画面が表示されれば、初回セットアップは完了である。起動直後に表示されない場合は少し待って再読み込みする。

## 3. 起動・停止の練習

以降はエクスプローラーから操作する。フォルダは `I:\G10\docker` である。

### 3.1 簡単なフローの作成

1. Node-REDの編集画面に inject ノードと debug ノードを配置する。
2. inject ノードの出力と debug ノードの入力を接続する。
3. 画面右上の「デプロイ」をクリックする。
4. debugサイドバーを開き、inject ノード左側のボタンをクリックしてメッセージが表示されることを確認する。

```text
[inject] ──────> [debug]
```

### 3.2 停止

1. フローをデプロイ済みであることを確認する。
2. エクスプローラーで `I:\G10\docker\stop.cmd` をダブルクリックする。
3. 処理が終了するまで待つ。`Backup saved:` と `Finished.` の表示を確認する。エラーがあれば教員に申し出る。
4. 指示に従ってキーを押し、コマンド画面を閉じる。
5. ブラウザを再読み込みし、Node-REDにアクセスできなくなったことを確認する。

正常終了時にはNode-REDの作業データがIドライブに自動バックアップされる。PLCプロジェクトは別途保存する。今回はバックアップの仕組みや復元操作を学ぶ必要はない。

### 3.3 起動

1. エクスプローラーで `I:\G10\docker\start.cmd` をダブルクリックする。
2. エラーがないことを確認してコマンド画面を閉じる。
3. ブラウザで [http://localhost:1881](http://localhost:1881) を開く（または再読み込みする）。
4. 先ほど作成したフローが残っていることを確認する。
5. inject ノードを操作し、debugサイドバーにメッセージが表示されることを確認する。

### 3.4 繰り返し練習

もう一度、停止→起動を行う。今度は自分で操作し、Node-REDが正常に再開することを確認する。

## 4. 毎回の実習における操作

初回セットアップを繰り返す必要はない。

### 実習開始時

1. Docker Desktopを起動する。
2. `I:\G10\docker\start.cmd` をダブルクリックする。
3. ブラウザで [http://localhost:1881](http://localhost:1881) を開く。

### 実習終了時

1. Node-REDのフローをデプロイする。
2. `I:\G10\docker\stop.cmd` をダブルクリックする。
3. 正常終了（`Backup saved:`、`Finished.`）を確認してからログアウトする。

| ファイル | 操作 |
|---|---|
| `start.cmd` | 実習開始時にダブルクリック |
| `stop.cmd` | 実習終了時にダブルクリック |

`backup.cmd`、`restore.cmd` は必要になった段階で扱う。教員の指示なしに復元やデータの削除を行わない。

## 5. うまく動作しないとき

- Docker Desktopが起動しているか確認する。
- Iドライブにアクセスできるか確認する。
- `http://localhost:1881` にアクセスしているか確認する。
- コマンド画面にエラーがある場合は、画面を閉じずに教員に相談する。

Docker Desktopの初期化、ボリュームの削除、PowerShellの実行ポリシー変更などは独自に行わない。

## 6. 完了確認

- [ ] Gitで教材を取得できた（教員指定の代替方法でも可）。
- [ ] Node-REDの編集画面を表示できた。
- [ ] 簡単なフローを作成し、デプロイできた。
- [ ] `stop.cmd` で停止できた。
- [ ] `start.cmd` で起動し、フローが残っていることを確認できた。
- [ ] 自分で起動・停止を繰り返すことができた。

以上で今回のDocker環境の準備は完了である。実習終了時は `stop.cmd` で停止する。

詳細な技術情報は [Docker環境README](README.md) を参照する。
