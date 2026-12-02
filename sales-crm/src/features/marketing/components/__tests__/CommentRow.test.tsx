import { cleanup, render, screen } from '@testing-library/react'
import { afterEach, describe, expect, it, vi } from 'vitest'

import { CommentRow } from '@/features/marketing/components/CommentRow'
import type { PostComment } from '@/features/marketing/domain/comment'

const base: PostComment = {
  id: '10',
  message: 'Super',
  createdAt: '2026-11-30T10:00:00.000Z',
  fromName: '@alice',
  fromId: 'u1',
  likeCount: 0,
  replyCount: 0,
  canReply: true,
  canDelete: true,
  canLike: true,
  likedByPage: false,
  isHidden: false,
  parentId: null,
  replies: [],
}

function renderRow(comment: PostComment) {
  return render(
    <ul>
      <CommentRow
        comment={comment}
        isBusy={false}
        onReply={vi.fn()}
        onDelete={vi.fn()}
        onToggleLike={vi.fn()}
      />
    </ul>,
  )
}

afterEach(cleanup)

describe('CommentRow', () => {
  it('offers « J’aime » on Facebook comments', () => {
    renderRow(base)
    expect(screen.getByRole('button', { name: /J’aime/ })).toBeTruthy()
  })

  it('hides « J’aime » on Instagram but still shows the like count', () => {
    renderRow({ ...base, canLike: false, likeCount: 3 })
    expect(screen.queryByRole('button', { name: /J’aime|3/ })).toBeNull()
    expect(screen.getByText('3')).toBeTruthy()
  })
})
