CREATE TABLE IF NOT EXISTS notes (
  id         SERIAL PRIMARY KEY,
  content    TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO notes (content) VALUES
  ('Hello from PostgreSQL'),
  ('Cached by Redis, served by Node.js');
