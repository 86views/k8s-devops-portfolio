// All environment-specific values come from env vars (12-factor).
// The same image runs in Compose, kind and EKS; only the env changes.
function required(name) {
  const value = process.env[name];
  if (value === undefined || value === '') {
    throw new Error(`Missing required environment variable: ${name}`);
  }
  return value;
}

module.exports = {
  port: Number(process.env.PORT || 3000),
  nodeEnv: process.env.NODE_ENV || 'development',
  cacheTtlSeconds: Number(process.env.CACHE_TTL_SECONDS || 30),
  pg: {
    host: required('POSTGRES_HOST'),
    port: Number(process.env.POSTGRES_PORT || 5432),
    user: required('POSTGRES_USER'),
    password: required('POSTGRES_PASSWORD'),
    database: required('POSTGRES_DB'),
  },
  redis: {
    host: required('REDIS_HOST'),
    port: Number(process.env.REDIS_PORT || 6379),
  },
};
