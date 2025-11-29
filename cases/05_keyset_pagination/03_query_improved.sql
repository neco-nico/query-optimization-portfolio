-- Case 05 改善後のクエリ
-- 作品IDと作成日時を取得

-- 無限スクロール / 「もっと見る」型のUIの場合、シーク法（キーセット方式）が最適
SELECT id, title, created_at
FROM works
ORDER BY created_at DESC, id DESC
LIMIT 20;
-- 実務上ではアプリ側で`last_created_at`と`last_id`を保持し、クエリを実行する
SELECT id, title, created_at
FROM works
WHERE (created_at < :last_created_at)
  OR (created_at = :last_created_at AND id < :last_id)
ORDER BY created_at DESC, id DESC
LIMIT 20;
