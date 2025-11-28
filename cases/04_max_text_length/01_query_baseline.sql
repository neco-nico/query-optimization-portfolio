-- Case 04 ベースラインクエリ
-- 作品タイトルとエピソードの文字数を取得

SELECT w.title, CHAR_LENGTH(e.body) AS len
FROM episodes e
JOIN chapters ch ON e.chapter_id = ch.id
JOIN works w ON ch.work_id = w.id
ORDER BY len DESC
LIMIT 1;
