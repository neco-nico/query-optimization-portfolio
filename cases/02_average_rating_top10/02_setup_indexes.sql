-- Case 02 Indexes Setup

-- worksで絞り込み -> reviewsへNested Loop Joinするための起点
CREATE INDEX idx_works_genre ON works(genre_id);

-- (work_id, rating) により、テーブルアクセスなしで平均評価を計算可能にする
CREATE INDEX idx_reviews_covering ON reviews (work_id, rating);
