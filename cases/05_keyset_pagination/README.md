# Case 05: ページネーション最適化 (OFFSET vs Keyset)

## 1. シナリオ & データ規模
「作品一覧の45,000ページ目（900,000件目以降）」を表示する。
Webサービスでよく見かけるページ送り機能。

- **works**: 1,000,000行

---

## 2. 現状 (Before)

### クエリ (Baseline)
[01_query_baseline.sql](./01_query_baseline.sql)

標準的な `OFFSET` を使用したページネーション。

### 実行計画 (EXPLAIN ANALYZE)
**Execution Time: ~1,610 ms** (約 1.6秒)

```text
-> Limit/Offset: 20/900000 row(s)  (cost=100614 rows=20) (actual time=1610..1610 rows=20 loops=1)
    -> Sort: works.created_at DESC, works.id DESC, limit input to 900020 row(s) per chunk
        -> Table scan on works  (actual time=0.859..291 rows=1e+6 loops=1)
```

### ボトルネック分析
1. **ファイルソート**: インデックスが効いていない場合、全件スキャン後にソートをする挙動となる。
2. **読み捨てコスト**: `OFFSET 900000` は、テーブルをフルスキャンして前の90万行を読んで捨てる処理。深くなればなるほど遅くなる。

---

## 3. 改善 (After)

### アプローチ(Seek Method)
1. **複合インデックス**: `(created_at, id)` の順でインデックスを作成し、ソートなしで範囲スキャンできるようにする(ただしOFFSETが非常に大きい場合、オプティマイザはテーブルスキャンを選択することがある)。
2. **Keyset Pagination (Seek Method)**: `OFFSET` を使わず、「前のページの最後の値（created_at, id）」を条件にして、そこからインデックス探索を開始する。

**Note**:
- Keyset Pagination を実装する場合、クライアントから前回取得した最後のレコードの `created_at` と `id` をパラメータとして送る必要がある。これにより、`OFFSET` を使わずにインデックスから直接範囲スキャンを開始できる。
- シーク法が使えるのは、無限スクロールなど順番に取得する型のUIの場合。そのためページ番号へのジャンプが必須の場合、別の方法を考えなくてはいけないことは留意しておく。

### インデックス定義
[02_setup_indexes.sql](./02_setup_indexes.sql)

### クエリ (Improved)
[03_query_improved.sql](./03_query_improved.sql)

### 実行計画 (EXPLAIN ANALYZE)
**Execution Time: ~2.57 ms** (約 600倍高速化)

```text
-> Limit: 20 row(s)  (actual time=2.57..2.57 rows=20 loops=1)
    -> Index range scan on works using idx_works_pagination ... (reverse)
```

### 結果まとめ

| 項目 | Before | After |
| :--- | :--- | :--- |
| **実行時間** | 1,610 ms | **2.57 ms** |
| **高速化率** | - | **約 600倍** |
| **計算量** | `O(Offset + Limit)` | `O(log N + Limit)` |
| **特徴** | フルスキャン + ソート | **OFFSET排除 (Seek Method)** |

---

## 4. さらなる改善案 (Architecture)

### 読み取り専用レプリカの活用
- **方法**: ページネーションのような読み取り専用のクエリを、マスターDBではなく読み取り専用レプリカに振り分ける。
- **メリット**: (処理速度が上がる訳ではないが)マスターDBの負荷を軽減し、処理できる同時リクエスト数を増やすことができる。
- **デメリット**: レプリケーションラグにより、最新データが反映されていない可能性がある。

### 検索エンジン (Elasticsearch / OpenSearch) へのオフロード
- **方法**: 作品データをElasticsearchなどに同期し、ページネーション処理をそちらで行う。
- **メリット**: 複雑な条件（ジャンル×年代×タグなど）での絞り込みとページネーションを組み合わせた高速な取得が得意。全文検索との組み合わせも容易。
- **デメリット**: インフラ構成が複雑になり、データの同期ラグが発生する。複雑な条件検索が不要だと過剰な実装となる。
