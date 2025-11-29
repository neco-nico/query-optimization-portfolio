
## 🗂️ このリポジトリについて

- 実行計画に基づいてスロークエリを最適化する技術を実証するためのレポジトリです
- クエリ改善スキルの可視化により、転職などの場面におけるミスマッチを防ぐために作成しました
- 実際に実行計画のどこを見て、どう判断してクエリ改善をしたか記載しています。

## 📦 ケーススタディ一覧

| ディレクトリ | シナリオ | 工夫したポイント・最適化手法 |
| :--- | :--- | :--- |
| [`cases/01_followers_top10`](./cases/01_followers_top10/README.md) | フォロワー数ランキング | ・一時テーブル集計からインデックスを利用したストリーム集計への変更<br>・先行絞り込みで結合コストを削減 |
| [`cases/02_average_rating_top10`](./cases/02_average_rating_top10/README.md) | 平均評価ランキング | ・集計値の事前計算<br>・カバリングインデックスの追加 |
| [`cases/03_trending_comments_top10`](./cases/03_trending_comments_top10/README.md) | 急上昇ランキング（直近3日） | ・**複合インデックス** による範囲検索の高速化<br>・**Reduce-then-Join** パターンで結合前のデータ量を削減 |
| [`cases/04_max_text_length`](./cases/04_max_text_length/README.md) | 最大テキスト長の作品取得 | ・**関数インデックス** で計算結果をインデックス化<br>・**Const Table Optimization** により実行時間を10万倍以上高速化 |
| [`cases/05_keyset_pagination`](./cases/05_keyset_pagination/README.md) | 巨大テーブルのページネーション | ・**Keyset Pagination (Seek Method)** の実装<br>・OFFSETによるスキャン遅延を完全に排除 |

## 🚀 スタートアップガイド

手元の環境で実際にクエリを実行し、パフォーマンス改善を体験するための手順です。

### 1. リポジトリの取得
まずはコードを取得してディレクトリへ移動します。

```bash
git clone https://github.com/neco-nico/query-optimization-portfolio.git
cd query-optimization-portfolio
```

### 2. 環境変数ファイルの準備
サンプルである `.env.example` をコピーして編集します。

```bash
cp .env.example .env
```

### 3. 環境構築 (Docker)
データベースを起動し、初期データを生成します。

```bash
docker-compose up -d
```

### 4. MySQLへのアクセス
コンテナ内のMySQLに接続します。

```bash
docker-compose exec mysql mysql -u root -proot tuning_practice
```

### 5. クエリの実行と計測
各ケースのディレクトリにあるSQLを実行して、`EXPLAIN ANALYZE` の結果を確認します。

## 📊 測定方法

単なるレイテンシではなく、論理的な改善を証明するために以下の指標を使用します。

1.  **実行計画 (Execution Analyze)**: `Full Table Scan` が `Index Range Scan` に変わったか、`Nested Loop` の回数が減ったかなどを確認。
2.  **実行時間 (Actual Time)**: `EXPLAIN ANALYZE` による実測値。
3.  **スキャン行数 vs 結果行数**: 必要なデータだけを読み取れているか。

## 🛠️ 技術スタック
- **Database:** MySQL 8.0 (InnoDB Engine)
- **Environment:** Docker & Docker Compose

## 🚑 トラブルシューティング
1. データが非常に大きいため、容量に関するエラーログが出力された場合は、Dockerのディスク割り当て量を上げてください。
2. `make up` コマンド実行で何度もエラーが出てしまう時は `make reset` コマンドを実行してください。
3. データ生成完了時にはコンテナのログに `Large Scale Data generation completed.` と表示されてから作業をしてください。

## 📚 学習に使用した教材
- [スッキリわかるSQL入門](https://www.amazon.co.jp/%E3%82%B9%E3%83%83%E3%82%AD%E3%83%AA%E3%82%8F%E3%81%8B%E3%82%8BSQL%E5%85%A5%E9%96%80-%E7%AC%AC3%E7%89%88-%E3%83%89%E3%83%AA%E3%83%AB256%E5%95%8F%E4%BB%98%E3%81%8D-%E3%82%B9%E3%83%83%E3%82%AD%E3%83%AA%E3%82%8F%E3%81%8B%E3%82%8B%E5%85%A5%E9%96%80%E3%82%B7%E3%83%AA%E3%83%BC%E3%82%BA-%E4%B8%AD%E5%B1%B1/dp/4295013390/ref=sr_1_4?adgrpid=51361540737&dib=eyJ2IjoiMSJ9.xInwby6L9meVu-DcOzcsfK6z5ePG5-SuA18Than2xNLRyg3bG6c1JcfdLMsmEKlitxDJG3cb2SIG5eWIvfSeUAbiXSvmxLSaUMsjmORqqaFZUlD6Dyygs059xKl6LIB8Fuv8iaXQyXwDeVoaO7JjKEdmMjOOBZ4mX7LIYLb4MMIFWtfGx-c2N8ZqisGvKd8vhYrNRQtlGrh6e4Pvy4ZnbzkYjSNbeRZdwXZqXgblD0IU20wMwiCFnRBFO-FuLqYzels0PeYgK65wsb7KHQa5XtPHQc3fbnWEqr03sOScuPo.1FDQXQSje_nIaFo1nCvgfcTq43dhbVvEuWRgyncpeQA&dib_tag=se&hvadid=678984754944&hvdev=c&hvexpln=0&hvlocphy=9172585&hvnetw=g&hvocijid=1161531435304351719--&hvqmt=e&hvrand=1161531435304351719&hvtargid=kwd-333587866250&hydadcr=27265_14738572&jp-ad-ap=0&keywords=%E3%82%B9%E3%83%83%E3%82%AD%E3%83%AA%E3%82%8F%E3%81%8B%E3%82%8Bsql%E5%85%A5%E9%96%80&mcid=d0a36a969c623000b827e616c6f58983&qid=1764326185&sr=8-4)
- [SQL 実践入門](https://www.amazon.co.jp/SQL%E5%AE%9F%E8%B7%B5%E5%85%A5%E9%96%80-%E2%94%80%E2%94%80%E9%AB%98%E9%80%9F%E3%81%A7%E3%82%8F%E3%81%8B%E3%82%8A%E3%82%84%E3%81%99%E3%81%84%E3%82%AF%E3%82%A8%E3%83%AA%E3%81%AE%E6%9B%B8%E3%81%8D%E6%96%B9-WEB-PRESS-plus-ebook/dp/B07JHRL1D3/ref=sr_1_5?__mk_ja_JP=%E3%82%AB%E3%82%BF%E3%82%AB%E3%83%8A&crid=9GYERGDT2X2W&dib=eyJ2IjoiMSJ9.rmEZ9ujAB6BlBB_vaP7lzJREI9iI2oAiBjLqg35TaroRALKK27_-AONB9wy6J7uspqa1d2-HkEeYlLWkwOj6BydR2kevj0cAU9ShhBzDCEG89PBFKM7Ne42KfnzYaTmSyR4q1IQiQlEqPXvvDdOF683lThgvziCjYVY-FdkXOIwR5TxujY8hmOtxfJtIeMcOksnQwD1pKT55MIekWzvGVwQMkx2YkerHkMM78VX1g10-WsfNfmMH_36_6vdMtCPbsvun778GOu3xxNnuKotjpfJj_hvxkP7eaMb2q8i1AJI.SHMdcYu4mGTpy_oAHxt_9A7wuvR7dlr_PUefkgV10Dk&dib_tag=se&keywords=sql%E5%AE%9F%E8%B7%B5%E5%85%A5%E9%96%80&qid=1764326248&sprefix=sql+%E5%AE%9F%E8%B7%B5%E5%85%A5%E9%96%80%2Caps%2C232&sr=8-5)
- [SQL アンチパターン](https://www.amazon.co.jp/SQL%E3%82%A2%E3%83%B3%E3%83%81%E3%83%91%E3%82%BF%E3%83%BC%E3%83%B3-Bill-Karwin/dp/4873115892/ref=sr_1_2?__mk_ja_JP=%E3%82%AB%E3%82%BF%E3%82%AB%E3%83%8A&crid=1R4LSS4D47XF2&dib=eyJ2IjoiMSJ9.9IeywlQxYs5J_6RdRy7fJcj5VyjGejHA_ZtJ7XMmz0xBr9riXYtpbXz7v8_LJD7ZAz8UZ5SCM-jm7kUQGQ6yKpQyyGRHlUXf9z6rNvwi-oM7qE-qa09YEQ_UehFlJVFN6ei59f4Zn5TzK91yGgGFNMhAScVVsk761IHdpQKYvsj6lSeY_484CG-fxUJrEh4sMc4zTDR3jYEGbYNQGWsuFWIFJJfEpAS_IPWWjK8N_fG-16vERndciCs2g_SV14ljoQdCg164fHVibVXNpDS2SbWU-7BiJoBkUEt63Q9EUyk.UKEsKkbat5DysusAATbh4nLsLNrHQyM31Hecn8fIlFA&dib_tag=se&keywords=sql%E3%82%A2%E3%83%B3%E3%83%81%E3%83%91%E3%82%BF%E3%83%BC%E3%83%B3&qid=1764326271&sprefix=sql+%E3%82%A2%E3%83%B3%E3%83%81%E3%83%91%E3%82%BF%E3%83%BC%E3%83%B3%2Caps%2C208&sr=8-2)
- [SQL パフォーマンス詳解](https://www.amazon.co.jp/SQL%E3%83%91%E3%83%95%E3%82%A9%E3%83%BC%E3%83%9E%E3%83%B3%E3%82%B9%E8%A9%B3%E8%A7%A3-Markus-Winand/dp/3950307842/ref=sr_1_1?__mk_ja_JP=%E3%82%AB%E3%82%BF%E3%82%AB%E3%83%8A&crid=2RK2YP78T40JK&dib=eyJ2IjoiMSJ9.07kZnizegSOlIQkTgBgHLOmT4CpN-Te9Dm8ii-wvOS-CxRSrcDVAgBi2r8NbGLSc6eznhmqDLoIadpfKOEQO6fPNubs35-x_ed4UkPp6HWVoVKQa0gKApzXO_Gph2-ZWlyDu2zdb_-N4dUuwfJ2CBqlVPhN6PeW3OgI5SA09JVU.PTOc-eL3dY2yqjvD7bA8OI4XK71UP-YWSx-pE84-HVk&dib_tag=se&keywords=SQL+%E3%83%91%E3%83%95%E3%82%A9%E3%83%BC%E3%83%9E%E3%83%B3%E3%82%B9%E8%A9%B3%E8%A7%A3&qid=1764326289&sprefix=sql+%E3%83%91%E3%83%95%E3%82%A9%E3%83%BC%E3%83%9E%E3%83%B3%E3%82%B9%E8%A9%B3%E8%A7%A3%2Caps%2C211&sr=8-1)
- [Effective SQL](https://www.amazon.co.jp/Effective-SQL-JohnL-Viescas-ebook/dp/B076Z8BC4Y/ref=sr_1_1?__mk_ja_JP=%E3%82%AB%E3%82%BF%E3%82%AB%E3%83%8A&crid=2VFLJ904VR1MY&dib=eyJ2IjoiMSJ9.rh5hKRmTMk6DmnPmtgwdKpGuCmMjSbY5hvFsdOeEXKu_TAw5U6uS-ZxgfB4PQgZIfgFIJsRqhLfBmjFl_52C5hdOBGjn3hGSDjez718xBNk9SczC2b7zolI036qL1DGFGCMNIx0nuQyRzATOjO1DtrywG6Or-Q2h2rpsiKS5xMzf7GncIDweWKqj8JPZRpmXW6tdYNycBnI4xa7BFbfiCfQNadmbkOhqopdFJOQY2IUNz-Wf6s1kKrou9Nqr-HIyVxtN054MSl_qmi1CAfZ-yx9mlYzrGFdVxHzEwmyli5M.HaLTh5jMj9ReC0xeM_JVI3YAOs7YZGTHCH3hMPcAhBY&dib_tag=se&keywords=Effective+SQL%5D&qid=1764326306&sprefix=effective+sql+%2Caps%2C225&sr=8-1)
- ハンズオン教材
  - [SQLBolt](https://sqlbolt.com/)
  - [SeekQueryLab](https://github.com/mconfjp/SeekQueryLab)
