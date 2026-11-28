import { act, renderHook } from '@testing-library/react'
import { beforeEach, describe, expect, it, vi } from 'vitest'

import type { Contract } from '@/features/contracts/domain/contract'
import { useSignContract } from '@/features/contracts/hooks/useSignContract'
import { signContract } from '@/features/contracts/services/contractService'

vi.mock('@/features/contracts/services/contractService', () => ({
  signContract: vi.fn(),
}))

const sign = vi.mocked(signContract)
const input = { signerName: 'Ana Lima', signerEmail: 'ana@test.fr', strokeDataUrl: 'data:x' }

describe('useSignContract', () => {
  beforeEach(() => sign.mockReset())

  it('signs with the token and returns the contract', async () => {
    const contract = { id: 'CT-1' } as Contract
    sign.mockResolvedValue({ data: contract, error: null })
    const { result } = renderHook(() => useSignContract('tok-1'))

    let out: Contract | null = null
    await act(async () => {
      out = await result.current.sign(input)
    })

    expect(sign).toHaveBeenCalledWith('tok-1', input)
    expect(out).toBe(contract)
    expect(result.current.error).toBeNull()
    expect(result.current.isBusy).toBe(false)
  })

  it('shows the service error, then clears it', async () => {
    sign.mockResolvedValue({ data: null, error: new Error('Lien expiré') })
    const { result } = renderHook(() => useSignContract('tok-1'))

    let out: Contract | null = {} as Contract
    await act(async () => {
      out = await result.current.sign(input)
    })
    expect(out).toBeNull()
    expect(result.current.error).toBe('Lien expiré')

    act(() => result.current.clearError())
    expect(result.current.error).toBeNull()
  })

  it('falls back to a default message when there is no data and no error', async () => {
    sign.mockResolvedValue({ data: null, error: null })
    const { result } = renderHook(() => useSignContract('tok-1'))
    await act(async () => {
      await result.current.sign(input)
    })
    expect(result.current.error).toBe('La signature a échoué')
  })

  it('is busy while signing', async () => {
    let resolve!: (v: { data: Contract; error: null }) => void
    sign.mockReturnValue(new Promise((r) => (resolve = r)))
    const { result } = renderHook(() => useSignContract('tok-1'))

    let pending!: Promise<unknown>
    act(() => {
      pending = result.current.sign(input)
    })
    expect(result.current.isBusy).toBe(true)
    await act(async () => {
      resolve({ data: { id: 'CT-1' } as Contract, error: null })
      await pending
    })
    expect(result.current.isBusy).toBe(false)
  })
})
