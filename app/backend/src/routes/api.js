const os = require('os');
const express = require('express');
const pool = require('../db/pool');
const redis = require('../db/redis');
const config = require('../config');

const router = express.Router();
const NOTES_CACHE_KEY = 'notes:all';

// Cache-aside: try Redis, fall back to Postgres, then repopulate the cache.
router.get('/notes', async (req, res, next) => {
  try {
    try {
      const cached = await redis.get(NOTES_CACHE_KEY);
      if (cached) {
        res.set('X-Cache', 'HIT');
        return res.json(JSON.parse(cached));
      }
    } catch (err) {
      console.warn('cache read failed:', err.message);
    }

    const { rows } = await pool.query(
      'SELECT id, content, created_at FROM notes ORDER BY id DESC LIMIT 50'
    );

    try {
      await redis.set(NOTES_CACHE_KEY, JSON.stringify(rows), { EX: config.cacheTtlSeconds });
    } catch (err) {
      console.warn('cache write failed:', err.message);
    }

    res.set('X-Cache', 'MISS');
    res.json(rows);
  } catch (err) {
    next(err);
  }
});

router.post('/notes', async (req, res, next) => {
  const content = typeof req.body?.content === 'string' ? req.body.content.trim() : '';
  if (!content || content.length > 500) {
    return res.status(400).json({ error: 'content is required (max 500 characters)' });
  }
  try {
    const { rows } = await pool.query(
      'INSERT INTO notes (content) VALUES ($1) RETURNING id, content, created_at',
      [content]
    );
    try {
      await redis.del(NOTES_CACHE_KEY);
    } catch (err) {
      console.warn('cache invalidation failed:', err.message);
    }
    res.status(201).json(rows[0]);
  } catch (err) {
    next(err);
  }
});

// Shows which pod answered; handy for watching load balancing in Kubernetes.
router.get('/stats', async (req, res) => {
  let visits = null;
  try {
    visits = await redis.incr('stats:visits');
  } catch (err) {
    console.warn('stats: redis unavailable:', err.message);
  }
  res.json({ visits, pod: os.hostname() });
});

module.exports = router;
