import { renderHook, waitFor } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'

import type { WaNumber } from '@/features/whatsapp/domain/number'
import { useWhatsappNumbers } from '@/features/whatsapp/hooks/useWhatsappNumbers'
import { useWhatsappSend } from '@/features/whatsapp/hooks/useWhatsappSend'
import {
  getNumbers,
  sendTemplate,
  sendText,
} from '@/features/whatsapp/services/whatsappService'

vi.mock('@/features/whatsapp/services/whatsappService', () => ({
  getNumbers: vi.fn(),
  sendTemplate: vi.fn(),
  sendText: vi.fn(),
}))

describe('useWhatsappNumbers', () => {
  it('loads the numbers', async () => {
    const numbers = [{ id: 'n1' }] as WaNumber[]
    vi.mocked(getNumbers).mockResolvedValue({ data: numbers, error: null })
    const { result } = renderHook(() => useWhatsappNumbers())
    await waitFor(() => expect(result.current).toEqual(numbers))
  })
})

describe('useWhatsappSend', () => {
  it('exposes text and template sends', () => {
    const { result } = renderHook(() => useWhatsappSend())
    expect(result.current.sendText).toBe(sendText)
    expect(result.current.sendTemplate).toBe(sendTemplate)
  })
})
