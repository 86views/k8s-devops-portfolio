const express = require('express');
const config = require('./config');
const pool = require('./db/pool');
const redis = require('./db/redis');
const health = require('./routes/health');
const api = require('./routes/api');

const app = express();
app.disable('x-powered-by');
app.use(express.json({ limit: '10kb' }));

app.use(health);
app.use('/api', api);

app.use((req, res) => res.status(404).json({ error: 'not found' }));
// eslint-disable-next-line no-unused-vars
app.use((err, req, res, next) => {
  console.error(err);
  res.status(500).json({ error: 'internal server error' });
});

// Do not block startup on Redis; the server must be able to answer probes.
redis.connect().catch((err) => console.error('Initial Redis connect failed:', err.message));

const server = app.listen(config.port, () => {
  console.log(`backend listening on :${config.port} (${config.nodeEnv})`);
});

// Graceful shutdown so rolling updates do not drop in-flight requests.
function shutdown(signal) {
  console.log(`${signal} received, shutting down`);
  server.close(async () => {
    await Promise.allSettled([pool.end(), redis.quit()]);
    process.exit(0);
  });
  setTimeout(() => process.exit(1), 10000).unref();
}
process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));
