# Case 01: フォロワー数 Top10

## 1. シナリオ & データ規模
「誰が一番フォロワーを持っているか？」を集計し、上位10名を表示する。

- **users**: 100,000行
- **follows**: 1,000,000行

---

## 2. 現状 (Before)

### クエリ (Baseline)
[01_query_baseline.sql](./01_query_baseline.sql)

`users` を主軸に `follows` を LEFT JOIN し、全件グルーピングしてからソートする標準的な書き方。

### 実行計画 (EXPLAIN ANALYZE)
**Execution Time: ~1,703 ms**

```text
-> Limit: 10 row(s)  (actual time=1703..1703 rows=10 loops=1)
    -> Sort: follower_count DESC, limit input to 10 row(s) per chunk  (actual time=1703..1703 rows=10 loops=1)
        -> Table scan on <temporary>  (actual time=1688..1699 rows=100000 loops=1)
            -> Aggregate using temporary table  (actual time=1687..1687 rows=99999 loops=1)
                -> Left hash join (f.follow_to = u.id)  (cost=9.98e+9 rows=99.8e+9) (actual time=309..541 rows=999948 loops=1)
                    -> Table scan on u  (cost=10076 rows=100042) (actual time=0.477..21 rows=100000 loops=1)
                    -> Hash
                        -> Covering index scan on f using uniq_follow_pair  (cost=4.19 rows=997152) (actual time=1.35..133 rows=999941 loops=1)
```

### ボトルネック分析
1. **一時テーブル集計 (Aggregate using temporary table)**:
    - 適切なインデックスがないため、100万行のデータをメモリ上の一時テーブルに展開して集計・ソートしている。
2. **効率の悪い全件結合**:
    - 集計前（ランキング確定前）に `users` テーブルを結合している。99.9%の行はランキング外で捨てられるため、結合コストが無駄になっている。

---

## 3. 改善 (After)

### アプローチ
1. **遅延Join**: 先に `follows` テーブルだけでTop10のIDを確定させ、その10件に対してのみ `users` を結合する。
2. **ストリーム集計 (Stream Aggregation)**: 一時テーブルでの集計をやめ、インデックス順序を利用したストリーム集計に切り替える。そのために集計用インデックス (`follow_to`) を追加し、データを高速にカウントできるようにする。

### インデックス定義
[02_setup_indexes.sql](./02_setup_indexes.sql)

### クエリ (Improved)
[03_query_improved.sql](./03_query_improved.sql)

### 実行計画 (EXPLAIN ANALYZE)
**Execution Time: ~163 ms** (約 10倍高速化)

```text
-> Nested loop inner join  (cost=5.1 rows=0) (actual time=163..164 rows=10 loops=1)
    -> Sort: tf.follower_count DESC  (cost=2.6..2.6 rows=0) (actual time=163..163 rows=10 loops=1)
        -> Table scan on tf  (cost=2.5..2.5 rows=0) (actual time=163..163 rows=10 loops=1)
            -> Materialize CTE top_followers  (cost=0..0 rows=0) (actual time=163..163 rows=10 loops=1)
                -> Limit: 10 row(s)  (actual time=163..163 rows=10 loops=1)
                    -> Sort: follower_count DESC, limit input to 10 row(s) per chunk  (actual time=163..163 rows=10 loops=1)
                        -> Stream results  (cost=200240 rows=98580) (actual time=1.1..159 rows=99993 loops=1)
                            -> Group aggregate: count(0)  (cost=200240 rows=98580) (actual time=1.09..152 rows=99993 loops=1)
                                -> Covering index scan on follows using idx_follows_to  (cost=100525 rows=997152) (actual time=1.07..121 rows=999941 loops=1)
    -> Single-row index lookup on u using PRIMARY (id=tf.follow_to)  (cost=0.26 rows=1) (actual time=0.02..0.02 rows=1 loops=10)
```

### 結果まとめ

| 項目 | Before | After |
| :--- | :--- | :--- |
| **実行時間** | 1,703 ms | **163 ms** |
| **高速化率** | - | **約 10倍** |
| **集計方式** | Temporary Table (メモリ/ディスク) | **Stream Aggregation** (インデックス順次読込) |
| **結合回数** | 100,000回 (Full Hash Join) | **10回** (Nested Loop Join) |

---

## 4. さらなる改善案 (Architecture)

今回のような集計クエリ最適化に加え、アクセス頻度やデータ量がさらに増大した場合（例：数千万〜億件）のシステム設計案。

### A. 外部キャッシュの利用（Redis Sorted Set）
ランキング情報を Redis の ZSET (Sorted Set) で管理する。
- **メリット**: メモリ内操作のため圧倒的に高速 (`O(log N)` で取得可能)。DB負荷を完全にオフロードできる。
- **デメリット**: データ整合性の担保や、別途インフラ（Redis）の運用コストが必要。

### B. カウンターキャッシュ（RDB内）
`users` テーブル等に `follower_count` カラムを持たせ、フォロー時に増減させる。
- **メリット**: RDBだけで完結し、SQLで柔軟な検索（WHERE句）と組み合わせられる。
- **デメリット**: 書き込み時のロック競合リスクが高まる（Hot Spot問題）。
  - 短時間に大量の更新リクエストが集中すると、行ロック待ちでDBの接続スレッドが埋め尽くされ、サービス全体が重くなったり、タイムアウトエラーが多発する恐れがある。
