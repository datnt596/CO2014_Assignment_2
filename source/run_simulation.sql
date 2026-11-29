-- mysql client only; run from repository root. Never loads/drops schema.
-- One connection preserves transaction and session variables across SOURCE.
SOURCE source/00_inspect.sql;
SOURCE source/01_sample_data.sql;
SOURCE source/02_demo_xp.sql;
SOURCE source/03_demo_search.sql;
SOURCE source/05_demo_streak.sql;
-- 05 ends with ROLLBACK. Expected-error scripts are deliberately separate.
