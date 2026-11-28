import { cleanup, fireEvent, render, screen, waitFor } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

import { SigningForm } from '@/features/contracts/components/SigningForm'
import type { Contract } from '@/features/contracts/domain/contract'
import { signContract } from '@/features/contracts/services/contractService'

vi.mock('@/features/contracts/services/contractService', () => ({
  signContract: vi.fn(),
}))
// jsdom has no canvas: stand in for a pad that already holds a signature.
vi.mock('@/features/contracts/hooks/useSignaturePad', () => ({
  useSignaturePad: () => ({
    canvasRef: { current: null },
    isEmpty: false,
    clear: () => {},
    toDataUrl: () => 'data:image/png;base64,SIG',
    handlers: {
      onPointerDown: () => {},
      onPointerMove: () => {},
      onPointerUp: () => {},
      onPointerLeave: () => {},
    },
  }),
}))

const sign = vi.mocked(signContract)

afterEach(cleanup)
beforeEach(() => sign.mockReset())

function fillAndSubmit() {
  fireEvent.change(screen.getByLabelText('Nom complet du signataire'), {
    target: { value: 'Ana Lima' },
  })
  fireEvent.change(screen.getByLabelText('Adresse e-mail'), {
    target: { value: 'ana@test.fr' },
  })
  fireEvent.click(screen.getByRole('checkbox'))
  fireEvent.click(screen.getByRole('button', { name: 'Signer le contrat' }))
}

describe('SigningForm', () => {
  it('stays disabled until the form is complete', () => {
    render(<SigningForm token="tok" onSigned={vi.fn()} />)
    expect((screen.getByRole('button', { name: 'Signer le contrat' }) as HTMLButtonElement).disabled).toBe(true)
  })

  it('signs with the token, the signer and the stroke, then reports the contract', async () => {
    const contract = { id: 'CT-1' } as Contract
    sign.mockResolvedValue({ data: contract, error: null })
    const onSigned = vi.fn()
    render(<SigningForm token="tok" onSigned={onSigned} />)

    fillAndSubmit()

    await waitFor(() => expect(onSigned).toHaveBeenCalledWith(contract))
    expect(sign).toHaveBeenCalledWith('tok', {
      signerName: 'Ana Lima',
      signerEmail: 'ana@test.fr',
      strokeDataUrl: 'data:image/png;base64,SIG',
    })
  })

  it('shows the error and does not report a signature when it fails', async () => {
    sign.mockResolvedValue({ data: null, error: new Error('Lien expiré') })
    const onSigned = vi.fn()
    render(<SigningForm token="tok" onSigned={onSigned} />)

    fillAndSubmit()

    expect(await screen.findByText('Lien expiré')).toBeTruthy()
    expect(onSigned).not.toHaveBeenCalled()
  })
})
