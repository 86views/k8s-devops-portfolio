// Minimal SQL migration runner: applies migrations/*.sql in order, once each.
// Runs as a one-shot container (Compose "migrate" service / Kubernetes Job).
const fs = require('fs');
const path = require('path');
const pool = require('./db/pool');

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

async function waitForDb(attempts = 30) {
  for (let i = 1; i <= attempts; i += 1) {
    try {
      await pool.query('SELECT 1');
      return;
    } catch (err) {
      console.log(`waiting for database (${i}/${attempts}): ${err.message}`);
      await sleep(2000);
    }
  }
  throw new Error('database not reachable');
}

async function run() {
  await waitForDb();
  await pool.query(`CREATE TABLE IF NOT EXISTS schema_migrations (
    filename TEXT PRIMARY KEY,
    applied_at TIMESTAMPTZ NOT NULL DEFAULT now()
  )`);

  const dir = path.join(__dirname, '..', 'migrations');
  const files = fs.readdirSync(dir).filter((f) => f.endsWith('.sql')).sort();

  for (const file of files) {
    const done = await pool.query('SELECT 1 FROM schema_migrations WHERE filename = $1', [file]);
    if (done.rowCount) {
      console.log(`skip    ${file}`);
      continue;
    }
    const sql = fs.readFileSync(path.join(dir, file), 'utf8');
    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      await client.query(sql);
      await client.query('INSERT INTO schema_migrations (filename) VALUES ($1)', [file]);
      await client.query('COMMIT');
      console.log(`applied ${file}`);
    } catch (err) {
      await client.query('ROLLBACK');
      throw err;
    } finally {
      client.release();
    }
  }
}

run()
  .then(() => pool.end())
  .catch(async (err) => {
    console.error('migration failed:', err.message);
    await pool.end().catch(() => {});
    process.exit(1);
  });
