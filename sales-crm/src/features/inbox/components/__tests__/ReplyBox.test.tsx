import { cleanup, fireEvent, render, screen, waitFor } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

import { ReplyBox } from '@/features/inbox/components/ReplyBox'
import type { InboxMessage } from '@/features/inbox/domain/message'
import { replyToMessage } from '@/features/inbox/services/inboxService'

vi.mock('@/features/inbox/services/inboxService', () => ({
  replyToMessage: vi.fn(),
}))

const reply = vi.mocked(replyToMessage)
const message = {
  id: 'msg-1',
  source: 'website-demo',
  senderName: 'Claire Fontaine',
} as InboxMessage

afterEach(cleanup)
beforeEach(() => reply.mockReset())

const box = () => screen.getByLabelText('Votre réponse') as HTMLTextAreaElement
const sendButton = () => screen.getByRole('button', { name: /Envoyer et marquer traité/ })

describe('ReplyBox', () => {
  it('sends the reply, empties the box and calls onSent', async () => {
    reply.mockResolvedValue({ data: null, error: null } as never)
    const onSent = vi.fn()
    render(<ReplyBox message={message} onSent={onSent} />)

    expect((sendButton() as HTMLButtonElement).disabled).toBe(true)
    fireEvent.change(box(), { target: { value: 'Merci Claire' } })
    fireEvent.click(sendButton())

    await waitFor(() => expect(onSent).toHaveBeenCalledTimes(1))
    expect(reply).toHaveBeenCalledWith('msg-1', 'Merci Claire')
    expect(box().value).toBe('')
  })

  it('keeps the text and shows the error when sending fails, then hides it on typing', async () => {
    reply.mockResolvedValue({ data: null, error: new Error('Envoi impossible') } as never)
    const onSent = vi.fn()
    render(<ReplyBox message={message} onSent={onSent} />)

    fireEvent.change(box(), { target: { value: 'Merci Claire' } })
    fireEvent.click(sendButton())

    expect(await screen.findByText('Envoi impossible')).toBeTruthy()
    expect(onSent).not.toHaveBeenCalled()
    expect(box().value).toBe('Merci Claire')

    fireEvent.change(box(), { target: { value: 'Merci Claire !' } })
    expect(screen.queryByText('Envoi impossible')).toBeNull()
  })

  it('fills the demo template with the first name', () => {
    render(<ReplyBox message={message} onSent={vi.fn()} />)
    fireEvent.click(screen.getByRole('button', { name: /Brouillon type/ }))
    expect(box().value).toMatch(/^Bonjour Claire,/)
    expect(box().value).toMatch(/démonstration/)
  })
})
