import { describe, expect, it, vi } from 'vitest'

import { listPostComments } from '@/features/marketing/services/commentService'
import { callEdgeFunction } from '@/lib/callEdgeFunction'

vi.mock('@/lib/callEdgeFunction', () => ({ callEdgeFunction: vi.fn() }))

const edge = vi.mocked(callEdgeFunction)
const input = { workspaceId: 'w', postId: 'p', channelId: 'c' }
const row = {
  id: '1',
  message: 'm',
  createdAt: '2026-11-30T10:00:00.000Z',
  fromName: 'Paul',
  fromId: null,
  likeCount: 0,
  replyCount: 0,
  canReply: true,
  canDelete: true,
  likedByPage: false,
  isHidden: false,
  parentId: null,
}

describe('listPostComments', () => {
  it('keeps likes on when an older Edge deploy does not send canLike', async () => {
    edge.mockResolvedValue({ data: { ok: true, comments: [row] }, error: null })
    const { data } = await listPostComments(input)
    expect(data?.[0].canLike).toBe(true)
  })

  it('passes canLike=false through for Instagram', async () => {
    edge.mockResolvedValue({
      data: { ok: true, comments: [{ ...row, canLike: false }] },
      error: null,
    })
    const { data } = await listPostComments(input)
    expect(data?.[0].canLike).toBe(false)
  })
})
