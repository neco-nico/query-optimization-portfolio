-- Case 03 ベースラインクエリ
-- 直近3日間のコメント数ランキング

SELECT w.title, COUNT(c.id) AS comment_count
FROM works w
JOIN chapters ch ON w.id = ch.work_id
JOIN episodes e ON ch.id = e.chapter_id
JOIN comments c ON e.id = c.episode_id
WHERE c.created_at >= NOW() - INTERVAL 3 DAY
GROUP BY w.id
ORDER BY comment_count DESC
LIMIT 10;
