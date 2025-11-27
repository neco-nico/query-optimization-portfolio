-- Case 01 Indexes Setup

-- follow_to に対してインデックスを作成することで、カバリングインデックスによる GROUP BY 最適化を有効にする
CREATE INDEX idx_follows_to ON follows (follow_to);
