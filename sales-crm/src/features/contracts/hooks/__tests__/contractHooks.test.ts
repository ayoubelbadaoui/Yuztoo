import { act, renderHook, waitFor } from '@testing-library/react'
import { beforeEach, describe, expect, it, vi } from 'vitest'

import type { Contract } from '@/features/contracts/domain/contract'
import { useContractActions } from '@/features/contracts/hooks/useContractActions'
import { useNewContract } from '@/features/contracts/hooks/useNewContract'
import { usePublicContract } from '@/features/contracts/hooks/usePublicContract'
import {
  createContractFromQuote,
  declineContract,
  getContractBySigningToken,
  getContractableQuotes,
  sendContract,
} from '@/features/contracts/services/contractService'
import type { Quote } from '@/features/quotes/domain/quote'

vi.mock('@/features/contracts/services/contractService', () => ({
  createContractFromQuote: vi.fn(),
  declineContract: vi.fn(),
  getContractBySigningToken: vi.fn(),
  getContractableQuotes: vi.fn(),
  sendContract: vi.fn(),
}))

const byToken = vi.mocked(getContractBySigningToken)
const contractable = vi.mocked(getContractableQuotes)

beforeEach(() => {
  byToken.mockReset()
  contractable.mockReset()
})

describe('useNewContract', () => {
  it('loads the quotes that can become a contract', async () => {
    const quotes = [{ id: 'DV-1' }] as Quote[]
    contractable.mockResolvedValue({ data: quotes, error: null })
    const { result } = renderHook(() => useNewContract())

    expect(result.current.quotes).toEqual([])
    await waitFor(() => expect(result.current.quotes).toEqual(quotes))
    expect(result.current.createFromQuote).toBe(createContractFromQuote)
  })

  it('stays empty when loading fails', async () => {
    contractable.mockResolvedValue({ data: null, error: new Error('x') })
    const { result } = renderHook(() => useNewContract())
    await waitFor(() => expect(contractable).toHaveBeenCalled())
    expect(result.current.quotes).toEqual([])
  })
})

describe('useContractActions', () => {
  it('exposes send and decline', () => {
    const { result } = renderHook(() => useContractActions())
    expect(result.current.send).toBe(sendContract)
    expect(result.current.decline).toBe(declineContract)
  })
})

describe('usePublicContract', () => {
  it('loads the contract for the token, then lets the page swap in the signed copy', async () => {
    byToken.mockResolvedValue({ data: { id: 'CT-1', status: 'sent' } as Contract, error: null })
    const { result } = renderHook(() => usePublicContract('tok'))

    expect(result.current.isLoading).toBe(true)
    await waitFor(() => expect(result.current.isLoading).toBe(false))
    expect(byToken).toHaveBeenCalledWith('tok')
    expect(result.current.contract?.id).toBe('CT-1')

    const signed = { id: 'CT-1', status: 'signed' } as Contract
    act(() => result.current.setContract(signed))
    expect(result.current.contract).toBe(signed)
  })

  it('ends loading with no contract for an unknown link', async () => {
    byToken.mockResolvedValue({ data: null, error: new Error('introuvable') })
    const { result } = renderHook(() => usePublicContract('bad'))
    await waitFor(() => expect(result.current.isLoading).toBe(false))
    expect(result.current.contract).toBeNull()
  })
})
