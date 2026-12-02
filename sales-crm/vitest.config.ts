import { defineConfig, mergeConfig } from 'vitest/config'

import viteConfig from './vite.config.ts'

export default mergeConfig(
  viteConfig,
  defineConfig({
    test: {
      environment: 'jsdom',
      include: [
        'src/**/*.test.{ts,tsx}',
        // Pure Edge helpers (no Deno / npm: imports).
        'supabase/functions/_shared/__tests__/*.test.ts',
      ],
      restoreMocks: true,
    },
  }),
)
