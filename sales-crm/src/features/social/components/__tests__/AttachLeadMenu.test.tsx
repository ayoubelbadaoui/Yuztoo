import { cleanup, fireEvent, render, screen, waitFor } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

import type { Lead } from '@/features/leads/domain/lead'
import { searchLeads } from '@/features/leads/services/leadService'
import { AttachLeadMenu } from '@/features/social/components/AttachLeadMenu'

vi.mock('@/features/leads/services/leadService', () => ({
  searchLeads: vi.fn(),
}))

const search = vi.mocked(searchLeads)
const ana = { id: 'L1', name: 'Ana Lima', type: 'merchant', company: 'Fleurs & Co' } as Lead

afterEach(cleanup)
beforeEach(() => search.mockReset())

function renderMenu() {
  const props = {
    workspaceId: 'ws-1',
    personName: 'Ana',
    isBusy: false,
    onCreate: vi.fn(),
    onLink: vi.fn(),
    onClose: vi.fn(),
  }
  render(<AttachLeadMenu {...props} />)
  return props
}

describe('AttachLeadMenu', () => {
  it('pre-searches the person name and links the chosen lead', async () => {
    search.mockResolvedValue({ data: [ana], error: null })
    const props = renderMenu()

    const row = await screen.findByText('Ana Lima')
    expect(search).toHaveBeenCalledWith('ws-1', 'Ana', 8)
    expect(screen.getByText(/Fleurs & Co/)).toBeTruthy()

    fireEvent.click(row)
    expect(props.onLink).toHaveBeenCalledWith('L1')
  })

  it('says when nothing matches, and searches again on typing', async () => {
    search.mockResolvedValue({ data: [], error: null })
    renderMenu()
    expect(await screen.findByText('Aucun lead trouvé')).toBeTruthy()

    fireEvent.change(screen.getByPlaceholderText('Rechercher un lead…'), {
      target: { value: 'Lima' },
    })
    await waitFor(() => expect(search).toHaveBeenLastCalledWith('ws-1', 'Lima', 8))
  })

  it('creates a client or a merchant, and closes on Escape', () => {
    search.mockResolvedValue({ data: [], error: null })
    const props = renderMenu()

    fireEvent.click(screen.getByRole('button', { name: /Commerçant/ }))
    expect(props.onCreate).toHaveBeenCalledWith('merchant')
    fireEvent.click(screen.getByRole('button', { name: /Client/ }))
    expect(props.onCreate).toHaveBeenCalledWith('client')

    fireEvent.keyDown(window, { key: 'Escape' })
    expect(props.onClose).toHaveBeenCalled()
  })
})
