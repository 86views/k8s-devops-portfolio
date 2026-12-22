import { defineConfig } from 'vite';

// In dev, forward /api to a locally running backend (npm run dev in app/backend).
export default defineConfig({
  server: { proxy: { '/api': 'http://localhost:3000' } },
});
