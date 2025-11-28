# Case 04: 最大テキスト長の作品1件

## 1. シナリオ & データ規模
「全作品の中で、最も文字数が多いエピソードを持つ作品」を1件だけ取得する。

- **works**: 1,000,000行
- **chapters**: 2,000,000行
- **episodes**: 4,000,000行

---

## 2. 現状 (Before)

### クエリ (Baseline)
[01_query_baseline.sql](./01_query_baseline.sql)

関数 `CHAR_LENGTH(body)` で文字数を計算し、全件ソートする。

### 実行計画 (EXPLAIN ANALYZE)
**Execution Time: ~18,977 ms** (約 19秒)

```text
-> Limit: 1 row(s)  (cost=8.78e+6 rows=1) (actual time=19496..19496 rows=1 loops=1)
    -> Nested loop inner join  (cost=8.78e+6 rows=3.84e+6) (actual time=19496..19496 rows=1 loops=1)
        -> Nested loop inner join  (cost=4.55e+6 rows=3.84e+6) (actual time=19495..19495 rows=1 loops=1)
            -> Sort: len DESC  (cost=427757 rows=3.84e+6) (actual time=19492..19492 rows=1 loops=1)
                -> Table scan on e  (cost=427757 rows=3.84e+6) (actual time=1.77..7464 rows=4e+6 loops=1)
            -> Single-row index lookup on ch using PRIMARY (id=e.chapter_id)  (cost=0.972 rows=1) (actual time=2.24..2.24 rows=1 loops=1)
        -> Single-row index lookup on w using PRIMARY (id=ch.work_id)  (cost=1 rows=1) (actual time=1.43..1.43 rows=1 loops=1)
```

### ボトルネック分析
1.  **フルスキャン & I/O負荷**: `episodes`テーブルの全件スキャンが発生。特に大容量の `body` (TEXT型) を全件読み込むため、大量のディスクI/Oとメモリ帯域を消費している。
2.  **計算 & FileSort**: 全400万行に対して `CHAR_LENGTH(body)` を計算し、その結果をソートしている。実行計画の `Sort` ノードだけで処理時間の大部分を消費している。

---

## 3. 改善 (After)

### アプローチ (Functional Index + Late Row Lookup)
1.  **関数インデックス (Functional Index)**: `CHAR_LENGTH(body)` に直接インデックスを貼る。これにより、関数式の計算結果にインデックスが効き、逆順スキャン (`ORDER BY CHAR_LENGTH(body) DESC`) が可能になる。
2.  **遅延結合 (Late Row Lookup)**: 先に `episodes` 単体で最大長の1行を特定し、その後に結合する。これにより、結合前にデータ量を削減し、Index Lookupの回数を最小化する。

### インデックス定義
[02_setup_indexes.sql](./02_setup_indexes.sql)

### クエリ (Improved)
[03_query_improved.sql](./03_query_improved.sql)

### 実行計画 (EXPLAIN ANALYZE)
**Execution Time: ~0.16 ms**

```text
-> Rows fetched before execution  (cost=0..0 rows=1) (actual time=167e-6..209e-6 rows=1 loops=1)
```

### 結果まとめ

| 項目 | Before | After |
| :--- | :--- | :--- |
| **実行時間** | 18,977 ms | **0.16 ms** |
| **高速化率** | - | **約 118,000倍** |
| **スキャン対象** | Episodes Full Scan (4M) | **Index Scan (1 row)** |
| **結合回数** | 2回 (Top1のみ結合) | 2回 (Top1のみ結合) |

> **Note**: Afterの実行計画が `Rows fetched before execution` となっているのは、MySQLがクエリ実行前に関数インデックスから定数として結果を取得できたことを示している。結合処理すら発生する前に答えが出ている状態だと見て取れる。

---
