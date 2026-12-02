import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

import { signOut } from '@/features/auth/services/authService'
import { supabase } from '@/lib/supabaseClient'

vi.mock('@/lib/supabaseClient', () => ({
  supabase: { auth: { signOut: vi.fn() } },
}))

const authSignOut = vi.mocked(supabase.auth.signOut)
const WS_KEY = 'yuztoo-crm:active-workspace'

// Node's own (file-less) localStorage global hides jsdom's: use a plain one.
function memoryStorage(): Storage {
  const items = new Map<string, string>()
  return {
    get length() {
      return items.size
    },
    clear: () => items.clear(),
    getItem: (key) => items.get(key) ?? null,
    key: (index) => [...items.keys()][index] ?? null,
    removeItem: (key) => void items.delete(key),
    setItem: (key, value) => void items.set(key, String(value)),
  }
}

beforeEach(() => {
  authSignOut.mockReset()
  vi.stubGlobal('localStorage', memoryStorage())
  localStorage.setItem(WS_KEY, 'ws-1')
})

afterEach(() => {
  vi.unstubAllGlobals()
})

describe('signOut', () => {
  it('signs out on the server and forgets the workspace', async () => {
    authSignOut.mockResolvedValue({ error: null })
    const result = await signOut()

    expect(result.error).toBeNull()
    expect(authSignOut).toHaveBeenCalledTimes(1)
    expect(localStorage.getItem(WS_KEY)).toBeNull()
  })

  it('still clears this browser when the server refuses', async () => {
    authSignOut
      .mockResolvedValueOnce({ error: new Error('Failed to fetch') } as never)
      .mockResolvedValueOnce({ error: null })
    const result = await signOut()

    expect(result.error).toBeNull()
    expect(authSignOut).toHaveBeenLastCalledWith({ scope: 'local' })
    expect(localStorage.getItem(WS_KEY)).toBeNull()
  })

  it('still clears this browser when the call throws (offline)', async () => {
    authSignOut
      .mockRejectedValueOnce(new TypeError('Failed to fetch'))
      .mockResolvedValueOnce({ error: null })
    const result = await signOut()

    expect(result.error).toBeNull()
    expect(authSignOut).toHaveBeenLastCalledWith({ scope: 'local' })
  })

  it('reports an error only if even the local sign-out fails', async () => {
    authSignOut
      .mockResolvedValueOnce({ error: new Error('down') } as never)
      .mockResolvedValueOnce({ error: new Error('storage blocked') } as never)
    const result = await signOut()

    expect(result.error?.message).toBe('storage blocked')
  })
})
