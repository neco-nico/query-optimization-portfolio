# Case 02: ジャンル別 平均評価 Top10

## 1. シナリオ & データ規模
「特定ジャンル（Category ID = 1）の作品の中で、平均評価が高いもの」を取得する。

- **works**: 1,000,000行 (genre_id: 1~50)
- **reviews**: 1,000,000行

---

## 2. 現状 (Before)

### クエリ (Baseline)
[01_query_baseline.sql](./01_query_baseline.sql)

`works` と `reviews` を結合してから `genre_id` で絞り込む。

### 実行計画 (EXPLAIN ANALYZE)
**Execution Time: ~2,596 ms** (約 2.6秒)

```text
-> Limit: 10 row(s)  (actual time=2516..2516 rows=10 loops=1)
    -> Sort: avg_rating DESC, limit input to 10 row(s) per chunk  (actual time=2516..2516 rows=10 loops=1)
        -> Table scan on <temporary>  (actual time=2513..2514 rows=11839 loops=1)
            -> Aggregate using temporary table  (actual time=2513..2513 rows=11839 loops=1)
                -> Nested loop inner join  (cost=1.2e+6 rows=99258) (actual time=30.3..2487 rows=19713 loops=1)
                    -> Table scan on r  (cost=106660 rows=992579) (actual time=6.78..447 rows=1e+6 loops=1)
                    -> Filter: (w.genre_id = 1)  (cost=1 rows=0.1) (actual time=0.00199..0.00199 rows=0.0197 loops=1e+6)
                        -> Single-row index lookup on w using PRIMARY (id=r.work_id)  (cost=1 rows=1) (actual time=0.00188..0.00189 rows=1 loops=1e+6)
```

### ボトルネック分析
1.  **レビュー全件スキャン**: 実行計画の `Table scan on r` では `rows=1e+6` (100万行) となっており、インデックスを使わずにテーブル全体を読み込んでいることがわかる。これにより、後続の処理量が膨大になっている。
2.  **非効率なループ結合 (Nested Loop Join)**: 処理時間の大半を占めており、100万件のレビューそれぞれに対して `works` テーブルへの結合を試行しているため、100万回のループが回っている非効率なクエリとなっている。
3.  **結合キーのインデックス欠如**: `reviews` テーブルの結合キー `work_id` にインデックスがなく、結合時に使える検索手段がないため、フルテーブルスキャンがおこなわれている。 

---

## 3. 改善 (After)

### アプローチ
1.  **インデックス活用による効率的な絞り込み**: `genre_id` にインデックスを追加することで、オプティマイザが実行計画において `works` テーブルでの絞り込みを優先するので、結果的に結合処理の前に処理対象（約2万件）を最小限にできる。
2.  **結合キーへのインデックス追加とカバリング**: `reviews` テーブルの結合キー `work_id` にインデックスを追加して全件スキャンを回避する。さらに `rating` も含めたカバリングインデックスとすることで、テーブルデータへのアクセス自体を不要にする。

### インデックス定義
[02_setup_indexes.sql](./02_setup_indexes.sql)

### 実行計画 (EXPLAIN ANALYZE)
**Execution Time: ~210 ms** (約 12倍高速化)

```text
-> Limit: 10 row(s)  (actual time=210..210 rows=10 loops=1)
    -> Sort: avg_rating DESC, limit input to 10 row(s) per chunk  (actual time=210..210 rows=10 loops=1)
        -> Stream results  (cost=57141 rows=62414) (actual time=5.12..208 rows=11839 loops=1)
            -> Group aggregate: avg(r.rating)  (cost=57141 rows=62414) (actual time=5.11..204 rows=11839 loops=1)
                -> Nested loop inner join  (cost=50900 rows=62414) (actual time=5.1..202 rows=19713 loops=1)
                    -> Index lookup on w using idx_works_genre (genre_id=1)  (cost=6787 rows=37820) (actual time=4.96..130 rows=19939 loops=1)
                    -> Covering index lookup on r using idx_reviews_covering (work_id=w.id)  (cost=1 rows=1.65) (actual time=0.00327..0.00348 rows=0.989 loops=19939)
```

### 結果まとめ

| 項目 | Before | After |
| :--- | :--- | :--- |
| **実行時間** | ~2,500 ms | **~210 ms** |
| **高速化率** | - | **約 12倍** |
| **スキャン対象** | Reviews Full Scan (1M) | **Works Index Scan (20k)** |

---
