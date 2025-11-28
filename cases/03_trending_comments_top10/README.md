# Case 03: 急上昇ランキング（直近3日間のコメント数）

## 1. シナリオ & データ規模
「直近3日間（72時間）に投稿されたコメント数が多い作品」をランキング表示する。

- **works**: 1,000,000行
- **chapters**: 2,000,000行
- **episodes**: 4,000,000行
- **comments**: 500,000行 (うち直近3日間は約4,000件)

---

## 2. 現状 (Before)

### クエリ (Baseline)
[01_query_baseline.sql](./01_query_baseline.sql)

4つのテーブルを結合してから期間で絞り込み、集計する。

### 実行計画 (EXPLAIN ANALYZE)
**Execution Time: ~978 ms** (約 0.98秒)

```text
-> Limit: 10 row(s)  (actual time=978..978 rows=10 loops=1)
    -> Sort: comment_count DESC, limit input to 10 row(s) per chunk  (actual time=978..978 rows=10 loops=1)
        -> Table scan on <temporary>  (actual time=978..978 rows=3345 loops=1)
            -> Aggregate using temporary table  (actual time=978..978 rows=3345 loops=1)
                -> Nested loop inner join  (cost=504112 rows=165962) (actual time=11.4..971 rows=3353 loops=1)
                    -> Nested loop inner join  (cost=321554 rows=165962) (actual time=3.02..653 rows=3353 loops=1)
                        -> Nested loop inner join  (cost=143715 rows=165962) (actual time=1.86..400 rows=3353 loops=1)
                            -> Filter: (c.created_at >= <cache>((now() - interval 3 day)))  (cost=17165 rows=165962) (actual time=1.11..113 rows=3353 loops=1)
                                -> Table scan on c  (cost=17165 rows=497935) (actual time=1.05..96.8 rows=500000 loops=1)
                            -> Single-row index lookup on e using PRIMARY (id=c.episode_id)  (cost=0.663 rows=1) (actual time=0.0854..0.0854 rows=1 loops=3353)
                        -> Single-row index lookup on ch using PRIMARY (id=e.chapter_id)  (cost=0.972 rows=1) (actual time=0.0753..0.0753 rows=1 loops=3353)
                    -> Single-row index lookup on w using PRIMARY (id=ch.work_id)  (cost=1 rows=1) (actual time=0.0947..0.0947 rows=1 loops=3353)
```

### ボトルネック分析
1.  **テーブルフルスキャン**: `comments`テーブル（50万行）のフルスキャン (`Table scan on c`) が発生している。`created_at`にインデックスがないため、条件に合致する直近のコメント（約3,353件）を探すために全データを読み込んでいる。
2.  **結合コスト**: ヒットした約3,353件に対して毎回 `comments` -> `episodes` -> `chapters` -> `works` と3回JOINするため、合計約10,000回のIndex Lookupが発生している。

---

## 3. 改善 (After)

### アプローチ (Reduce-then-Join)
1.  **先行集計 (Pre-aggregation)**: `comments` テーブルだけで「直近3日間のエピソード別コメント数」を先に集計する。これにより、結合前にデータ量を大幅に削減し、一時テーブルへの書き込みオーバーヘッドを軽減する。
2.  **遅延結合 (Late Row Lookup)**: 集計済みの結果に対してのみ `episodes` -> `chapters` -> `works` を結合する。これにより、Index Lookupの回数を削減する。
3.  **インデックス利用のスキャン**: `comments.created_at` にインデックスを追加し、テーブルフルスキャンからインデックスを利用したスキャンへと変更させる。

### インデックス定義
[02_setup_indexes.sql](./02_setup_indexes.sql)

### クエリ (Improved)
[03_query_improved.sql](./03_query_improved.sql)

### 実行計画 (EXPLAIN ANALYZE)
**Execution Time: ~131 ms** (約 7.5倍高速化)

```text
-> Limit: 10 row(s)  (cost=1919 rows=0) (actual time=131..131 rows=10 loops=1)
    -> Nested loop inner join  (cost=1919 rows=0) (actual time=131..131 rows=10 loops=1)
        -> Sort: ws.cnt DESC  (cost=2.6..2.6 rows=0) (actual time=131..131 rows=10 loops=1)
            -> Table scan on ws  (cost=2.5..2.5 rows=0) (actual time=130..130 rows=3345 loops=1)
                -> Materialize CTE work_stats  (cost=0..0 rows=0) (actual time=130..130 rows=3345 loops=1)
                    -> Table scan on <temporary>  (actual time=129..129 rows=3345 loops=1)
                        -> Aggregate using temporary table  (actual time=129..129 rows=3345 loops=1)
                            -> Nested loop inner join  (cost=3028 rows=3353) (actual time=0.914..127 rows=3353 loops=1)
                                -> Nested loop inner join  (cost=1854 rows=3353) (actual time=0.785..81.8 rows=3353 loops=1)
                                    -> Filter: (c.created_at >= <cache>((now() - interval 3 day)))  (cost=681 rows=3353) (actual time=0.583..2.32 rows=3353 loops=1)
                                        -> Covering index range scan on c using idx_comments_created_at_episode_id over ('2025-11-25 03:36:50' <= created_at)  (cost=681 rows=3353) (actual time=0.553..1.68 rows=3353 loops=1)
                                    -> Single-row index lookup on e using PRIMARY (id=c.episode_id)  (cost=0.25 rows=1) (actual time=0.0235..0.0235 rows=1 loops=3353)
                                -> Single-row index lookup on ch using PRIMARY (id=e.chapter_id)  (cost=0.25 rows=1) (actual time=0.0131..0.0132 rows=1 loops=3353)
        -> Single-row index lookup on w using PRIMARY (id=ws.work_id)  (cost=0.571 rows=1) (actual time=0.0193..0.0193 rows=1 loops=10)
```

### 結果まとめ

| 項目 | Before | After |
| :--- | :--- | :--- |
| **実行時間** | 978 ms | **131 ms** |
| **高速化率** | - | **約 7.5倍** |
| **スキャン対象** | Comments Full Scan (500k) | **Comments Index Scan (3.3k)** |

---
