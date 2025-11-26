-- Case 01 ベースラインクエリ
-- フォロワー数を集計し、上位10名を表示する

SELECT 
    u.username, 
    COUNT(f.follow_to) AS follower_count
FROM users u 
LEFT JOIN follows f ON u.id = f.follow_to
GROUP BY u.id
ORDER BY follower_count DESC
LIMIT 10;
