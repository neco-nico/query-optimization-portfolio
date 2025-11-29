-- Case 05 用インデックスセットアップ

-- 日付順のページネーションを最適化する複合インデックス
CREATE INDEX idx_works_pagination ON works(created_at, id);
