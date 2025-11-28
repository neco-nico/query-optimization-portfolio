-- Case 04 改善クエリ
-- 作品タイトルとエピソードの文字数を取得

SELECT w.title, sub.len
FROM (
    SELECT chapter_id, CHAR_LENGTH(body) AS len
    FROM episodes
    ORDER BY CHAR_LENGTH(body) DESC
    LIMIT 1
) AS sub
JOIN chapters ch ON sub.chapter_id = ch.id
JOIN works w ON ch.work_id = w.id;
