# Node-REDの基本操作

2026年度 第4Q｜第1回（12月10日）

## 今回の実習の流れ

まずは簡単なフローを動かし、データの加工、実際のセンサからの情報取得へと進む。①〜③を基本課題とし、④の可視化は進捗に応じて取り組む発展課題とする。

<center>
<img src="01_images/node_red_work_overview.png" width="70%" alt="Node-RED実習の流れ：基本操作、データ加工、センサ情報取得、可視化">
</center>

## 1. 実行環境の準備

今回はNode-REDを使って、データの取得・加工・表示を行う。PLCとの通信は後の実習で扱う。

[Docker環境のセットアップ・運用手順](https://github.com/t-kubota72459/G10/blob/docker-dist/docker/setup.md) の第2章に従って環境を構築する。GitHubアカウントは不要である。

Docker Desktopを起動し、Docker Engineが起動してから作業する。初回はイメージのダウンロードに時間がかかることがある。

<center>
<img src="01_images/docker_desktop_launch.png" width="50%" alt="Docker Desktopの起動">
</center>

<center>
<img src="01_images/docker_desktop_initial.png" width="50%" alt="Docker Desktopの初期画面">
</center>

構築後、Docker Desktopの Images、Containers、Volumes を開き、次のものが作成されていることを確認する。

| 項目 | 確認するもの |
|---|---|
| Images | nodered/node-red:4.1.5 |
| Containers | g10-2026-node-red-1（稼働中） |
| Volumes | g10-2026_node_red_data |

<center>
<img src="01_images/docker_images.png" width="60%" alt="Dockerのイメージ一覧">
</center>

<center>
<img src="01_images/docker_containers.png" width="60%" alt="Dockerのコンテナ一覧">
</center>

<center>
<img src="01_images/docker_volumes.png" width="60%" alt="Dockerのボリューム一覧">
</center>

### 2回目以降の起動

初回セットアップは毎回行う必要はない。次回からは、Docker Desktopを起動してDocker Engineの起動を待ち、エクスプローラーで `I:\G10\docker\start.cmd` をダブルクリックする。エラーがないことを確認してコマンド画面を閉じる。

## 2. Node-REDを開く

ブラウザで [http://localhost:1881](http://localhost:1881) を開く。

初回に更新通知の確認が表示された場合は「いいえ、通知を有効にしません」を選択する。新機能の案内は閉じてよい。

画面左側にはノードの一覧（パレット）、中央にはフローを編集する領域、右側には情報や動作結果を確認するサイドバーがある。

<center>
<img src="01_images/node_red_editor.png" width="70%" alt="Node-REDの編集画面">
</center>

## 3. 最初のフローを作る

### 3.1 ノードの配置と接続

1. パレットから inject ノードと debug ノードを中央の編集領域にドラッグする。
2. inject ノードの右側の端子から debug ノードの左側の端子へドラッグして接続する。

```mermaid
flowchart LR
    A[inject] --> B[debug]

    style A fill:#a6bbcf,stroke:#8299af,color:#222
    style B fill:#87a980,stroke:#698c62,color:#222
```

inject はメッセージを発生させるノード、debug は受け取ったメッセージを確認するためのノードである。

### 3.2 デプロイ（Deploy）

ノードに青い丸が付いているときは、その変更がまだ実行環境に反映されていない。画面右上の「デプロイ」をクリックして変更を反映する。

**フローを変更したら、必ずデプロイしてから動作確認すること。**

ノードの追加・削除、接続の変更、設定の変更を行った場合も同様である。

<center>
<img src="01_images/node_red_undeployed.png" width="50%" alt="未デプロイのノード">
</center>

### 3.3 動作確認

右側のデバッグサイドバーを開き、inject ノード左側のボタンをクリックする。デバッグサイドバーに数値が表示されることを確認する。

<center>
<img src="01_images/node_red_inject_debug.png" width="70%" alt="デバッグサイドバーの数値表示">
</center>

ここで表示される13桁程度の数値は、1970年1月1日 00:00:00 UTC（Coordinated Universal Time：協定世界時）からの経過ミリ秒である。クリックするたびに値が変化することを確認する。

## 4. メッセージとデータ型

Node-REDではノード間をメッセージ（`msg`）が流れる。`msg.payload` は、そのメッセージの主なデータを格納するプロパティである。

inject ノードをダブルクリックし、`msg.payload` の設定を「エポックからの経過ミリ秒」から `YYYY-MM-DDTHH:mm:ss.sssZ` 形式に変更する。「完了」をクリックし、デプロイしてから inject を操作する。

<center>
<img src="01_images/node_red_inject_datetime.png" width="60%" alt="injectノードの日時設定">
</center>

<center>
<img src="01_images/node_red_inject_datetime_result.png" width="70%" alt="日時文字列の表示結果">
</center>

| 設定 | 表示例 | データ型 |
|---|---|---|
| 経過ミリ秒 | `1796824474699` | number（数値） |
| 日時の文字列 | `2026-12-09T13:58:04.082Z` | string（文字列） |

末尾の Z はUTCを示す。日本標準時はUTCより9時間進んでいる。上の日時は日本時間の22時58分04秒に相当する。

デバッグサイドバーで、値だけでなくデータ型も確認すること。

### 起動・停止の練習

作成したフローを保存した状態でNode-REDを停止し、再び起動してみよう。エクスプローラーで `I:\G10\docker` を開く。

**停止の手順**

1. フローをデプロイ済みであることを確認する。
2. `stop.cmd` をダブルクリックする。
3. 処理が終了するまで待ち、`Backup saved:` と `Finished.` が表示されることを確認する。
4. 指示に従ってキーを押し、コマンド画面を閉じる。
5. ブラウザを再読み込みし、Node-REDにアクセスできなくなったことを確認する。

`stop.cmd` はNode-REDを停止し、作業データを個人用Iドライブにバックアップするためのスクリプトである。ブラウザを閉じるだけではNode-REDは停止しない。

**起動の手順**

1. Docker Desktopが起動していることを確認する。
2. `start.cmd` をダブルクリックする。
3. エラーがないことを確認してコマンド画面を閉じる。
4. ブラウザで [http://localhost:1881](http://localhost:1881) を開く（または再読み込みする）。
5. 作成したフローが残っていることを確認し、inject を操作して動作を確認する。

もう一度、停止と起動を自分で行ってみよう。エラーが出た場合は画面を閉じず教員に相談する。

詳細は [Docker環境のセットアップ・運用手順](https://github.com/t-kubota72459/G10/blob/docker-dist/docker/setup.md) の第3章を参照する。

## 5. function ノードでデータを加工する

inject と debug の間に function ノードを配置する。元の直接接続は削除し、次のように接続する。

```mermaid
flowchart LR
    A[inject] --> B[function]
    B[function] --> C[debug]

    style A fill:#a6bbcf,stroke:#8299af,color:#222
    style B fill:#f5b461,stroke:#d49b4d,color:#222
    style C fill:#87a980,stroke:#698c62,color:#222
```

function ノードをダブルクリックし、処理内容を次のように記述する。

```javascript
msg.payload = "ただいまの時刻：" + msg.payload;
return msg;
```

<center>
<img src="01_images/node_red_function_code.png" width="80%" alt="functionノードの処理内容">
</center>

`msg.payload` の内容を変更し、`return msg;` で次のノードへメッセージを渡している。

デプロイして inject を操作し、「ただいまの時刻：」に続いて日時が表示されることを確認する。

<center>
<img src="01_images/node_red_function_result.png" width="70%" alt="functionノードの処理結果">
</center>

文字列を自分で変更し、どのような結果になるか試してみよう。

## 6. ネットワーク上のセンサから情報を取得する

教員が用意したM5StickC PLUSは、センサの情報をHTTP（Hypertext Transfer Protocol）で提供する。今回は次の2種類の機器を利用する。

| 機器 | 取得できる情報 |
|---|---|
| PIR（Passive Infrared：受動型赤外線）センサ | 動体検知の有無 |
| ENV IV | 温度・湿度・気圧 |

<center>
<img src="01_images/node_red_sensor_devices.webp" width="55%" alt="ENV IVとPIRセンサを接続したM5StickC PLUS">
</center>

### 6.1 ブラウザで確認する

機器の画面に表示されているIP（Internet Protocol）アドレスを確認し、ブラウザで `http://IPアドレス/data` を開く。IPアドレスの部分は実際の数値に置き換える。

例えば `http://192.168.30.137/data` のように指定する。ただし、アドレスは変わることがあるため、当日の表示または教員の指示を優先する。

### 6.2 Node-REDから取得する

新しいフローを作成する。

```mermaid
flowchart LR
    A[inject] --> B[http request]
    B[http request] --> C[debug]

    style A fill:#a6bbcf,stroke:#8299af,color:#222
    style B fill:#e7b49e,stroke:#c58e76,color:#222
    style C fill:#87a980,stroke:#698c62,color:#222
```

http request ノードをダブルクリックし、次のように設定する。

| 設定項目 | 設定内容 |
|---|---|
| メソッド | GET |
| URL（Uniform Resource Locator） | `http://IPアドレス/data`（実際のアドレスに置換） |
| ペイロード | 無視 |
| 出力形式 | JSONオブジェクト |

<center>
<img src="01_images/node_red_http_request_config.png" width="60%" alt="http requestノードの設定">
</center>

デプロイし、inject をクリックしてデバッグサイドバーにセンサ情報が表示されることを確認する。もう一方のセンサについても同様に試す。

通信できない場合は、アドレス、機器の電源、ネットワーク接続、デプロイの有無を確認し、解決しない場合は教員に相談する。

## 7. JSON形式のデータを扱う

JSON（JavaScript Object Notation）は、データを文字列として表現し、システム間で交換するための形式の一つである。

ENV IVから取得するデータの例を示す。

```json
{
    "device": "env01",
    "temperature": 24.6,
    "humidity": 58.8,
    "pressure": 1007.5
}
```

波括弧 `{ }` で囲まれた部分はオブジェクトである。名前（キー）と値をコロンで結び、複数の項目をカンマで区切る。キーと文字列は二重引用符で囲む。

| 値の種類 | JSONでの例 |
|---|---|
| 文字列 | `"env01"` |
| 数値 | `24.6` |
| 真偽値 | `true`、`false` |
| null | `null` |
| 配列 | `[24.6, 24.7, 24.8]` |
| オブジェクト | `{"pir": 1}` |

JSONは文字列としての表現形式であり、JavaScriptのオブジェクトそのものとは区別する。今回はhttp request ノードでJSONオブジェクトを出力するよう設定しているので、受信したJSONが解析され、`msg.payload` にJavaScriptオブジェクトとして格納される。

### 7.1 必要な情報を取り出す

http request と debug の間に function ノードを追加する。

```javascript
msg.payload = msg.payload.temperature;
return msg;
```

ENV IVから温度だけが取り出せることを確認する。湿度（`humidity`）、気圧（`pressure`）についても試す。温度の単位は℃、湿度は%、気圧はhPaである。

PIRのデータは次のような形式である。

```json
{"device": "pir01", "pir": 1}
```

`pir` は数値で、1は動体検知あり、0は動体検知なしを示す。人数や在室の有無を直接示すものではない。

PIRの値だけを取り出すfunctionを自分で作成し、センサの前で手を動かした場合と、しばらく動かさなかった場合の結果を確認する。

## 8. 発展課題：Dashboardで監視画面を作る

Dashboard（ダッシュボード）は、取得したデータを数値、計器、グラフなどで表示する画面である。Node-REDではノードを組み合わせて、ブラウザで閲覧できる監視画面を作成できる。後の実習では、この仕組みを設備の稼働状態や生産実績の表示に利用する。

### 8.1 Dashboardの追加

今回は FlowFuse Dashboard（Dashboard 2.0）を利用する。

1. Node-REDの右上のメニューから「パレットの管理」を開く。
2. 「ノードを追加」のタブで `@flowfuse/node-red-dashboard` を検索する。
3. 教員の指示に従ってインストールする。旧版の `node-red-dashboard` と間違えないこと。
4. パレットに `ui-gauge`、`ui-text`、`ui-chart` などが追加されたことを確認する。

参考：[FlowFuse Dashboard公式ドキュメント](https://dashboard.flowfuse.com/)

### 8.2 温度をゲージで表示する

第7章で作成した温度を取り出すfunctionノードの出力に、ui-gauge ノードを追加する。debug ノードも残しておくと動作確認に便利である。

```mermaid
flowchart LR
    A[inject] --> B[http request]
    B[http request] --> C[function]
    C[function] --> D[debug]
    C[function] --> E[ui-gauge]

    style A fill:#a6bbcf,stroke:#8299af,color:#222
    style B fill:#e7b49e,stroke:#c58e76,color:#222
    style C fill:#f5b461,stroke:#d49b4d,color:#222
    style D fill:#87a980,stroke:#698c62,color:#222
    style E fill:#a5c9e0,stroke:#7da9c5,color:#222
```

ui-gauge ノードをダブルクリックし、表示先のグループを設定する。初めての場合は設定画面からグループ、ページ、Dashboardの基本設定（ui-base）を作成する。

| 設定 | 設定例 |
|---|---|
| Dashboardのパス | `/dashboard` |
| ページ名 | センサ監視 |
| ページのパス | `/sensors` |
| グループ名 | 環境情報 |
| ゲージのラベル | 温度 |
| 単位 | ℃ |
| 最小値・最大値 | 0・50 |

デプロイし、ブラウザの別タブで [http://localhost:1881/dashboard](http://localhost:1881/dashboard) を開く。設定したパスが異なる場合は、Dashboardの設定に合わせる。編集画面で inject をクリックし、ゲージの値が更新されることを確認する。

### 8.3 湿度・気圧・動体検知を表示する

http request ノードの出力から分岐させ、それぞれのfunctionノードで必要な項目を取り出す。温度を取り出した後の数値から湿度や気圧を取り出すことはできないので注意する。

| 表示項目 | 取り出す値 | 表示ノードの例 |
|---|---|---|
| 温度 | `msg.payload.temperature` | ui-gauge |
| 湿度 | `msg.payload.humidity` | ui-gauge（0〜100、%） |
| 気圧 | `msg.payload.pressure` | ui-text（hPa） |
| 動体検知 | `msg.payload.pir` | ui-text |

PIRセンサは別のhttp request ノードで取得し、function ノードで次のように表示用の文字列に変換する。

```javascript
msg.payload = msg.payload.pir === 1 ? "動体検知あり" : "動体検知なし";
return msg;
```

### 8.4 自動更新とグラフ表示

温度を取り出すfunctionノードから ui-chart にも接続し、折れ線グラフを選択する。時刻を横軸、温度を縦軸として表示する。inject を数回クリックし、値が追加されることを確認する。

次に、教員の指示に従って inject の繰り返し設定を有効にする。共有センサへのアクセス間隔は教員が指定する。短すぎる間隔で連続アクセスしないこと。デプロイ後、画面を操作しなくても値が更新されることを確認する。

どのような配置や表示方法なら、設備の状態をひと目で把握できるか考え、自分なりの監視画面を作ってみよう。

## 9. 終了処理

次のことを確認する。

- [ ] ノードを配置・接続し、デプロイできた。
- [ ] デバッグサイドバーで値とデータ型を確認できた。
- [ ] function ノードでデータを加工できた。
- [ ] センサ情報を取得し、必要な項目を取り出せた。
- [ ] 停止・再起動後もフローが残ることを確認できた。
- [ ] （発展）Dashboardでセンサ情報を表示できた。

### 毎回の実習開始時・終了時の操作

| タイミング | 操作するファイル | 役割 |
|---|---|---|
| 実習開始時 | `start.cmd` | Node-REDの起動 |
| 実習終了時 | `stop.cmd` | Node-REDの停止と作業データのバックアップ |

どちらも `I:\G10\docker` にある。

**実習開始時**

1. Docker Desktopを起動し、Docker Engineの起動を待つ。
2. `start.cmd` をダブルクリックし、エラーがないことを確認する。
3. ブラウザで [http://localhost:1881](http://localhost:1881) を開く。

**実習終了時**

1. フローをデプロイする。
2. `stop.cmd` をダブルクリックする。
3. `Backup saved:` と `Finished.` を確認してからログアウトする。

**バックアップの正常終了を確認してからログアウトすること。** エラーが出た場合は画面を閉じず教員に相談する。

Dockerのボリューム削除や初期化、独自の復元操作は行わないこと。
