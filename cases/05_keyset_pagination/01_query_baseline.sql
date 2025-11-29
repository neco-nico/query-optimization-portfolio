-- Case 05 ベースラインクエリ
-- 作品IDと作成日時を取得

SELECT id, title, created_at
FROM works
ORDER BY created_at DESC, id DESC
LIMIT 20 OFFSET 900000;
