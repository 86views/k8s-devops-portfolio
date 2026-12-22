const { createClient } = require('redis');
const config = require('../config');

const client = createClient({
  socket: {
    host: config.redis.host,
    port: config.redis.port,
    reconnectStrategy: (retries) => Math.min(retries * 200, 3000),
  },
  // Fail fast instead of queueing commands while Redis is down;
  // the API treats Redis as an optional cache.
  disableOfflineQueue: true,
});

client.on('error', (err) => console.error('Redis error:', err.message));

module.exports = client;
