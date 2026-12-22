const express = require('express');
const pool = require('../db/pool');
const redis = require('../db/redis');

const router = express.Router();

// Liveness: the process is up and the event loop responds.
router.get('/health', (req, res) => res.json({ status: 'ok' }));

// Readiness: only Postgres is required. Redis is a cache, so its state is
// reported but does not take the pod out of rotation.
router.get('/ready', async (req, res) => {
  const checks = { postgres: false, redis: false };
  try {
    await pool.query('SELECT 1');
    checks.postgres = true;
  } catch (err) {
    console.warn('readiness: postgres check failed:', err.message);
  }
  try {
    checks.redis = (await redis.ping()) === 'PONG';
  } catch (err) {
    console.warn('readiness: redis check failed:', err.message);
  }
  const ready = checks.postgres;
  res.status(ready ? 200 : 503).json({ status: ready ? 'ready' : 'not_ready', checks });
});

module.exports = router;
