import { describe, expect, it } from 'vitest'

import {
  commentIds,
  commentsListPath,
  mapComments,
  replyPath,
} from '../metaComments.ts'

describe('commentsListPath', () => {
  it('asks Instagram for its own fields and replies', () => {
    const path = decodeURIComponent(commentsListPath('instagram', '179'))
    expect(path).toContain('/179/comments?')
    expect(path).toContain('text,timestamp')
    expect(path).toContain('replies{')
    expect(path).not.toContain('message')
    expect(path).not.toContain('filter=')
  })

  it('asks Facebook for top-level comments with nested replies (no duplicates)', () => {
    const path = decodeURIComponent(commentsListPath('facebook-page', '1_2'))
    expect(path).toContain('filter=toplevel')
    expect(path).toContain('comments.limit(25){')
  })
})

describe('replyPath', () => {
  it('replies under a comment with /replies on Instagram, /comments on Facebook', () => {
    expect(replyPath('instagram', '179', '180')).toBe('/180/replies')
    expect(replyPath('facebook-page', '1_2', '2_3')).toBe('/2_3/comments')
    expect(replyPath('instagram', '179', null)).toBe('/179/comments')
  })
})

describe('mapComments', () => {
  it('maps Instagram comments and replies', () => {
    const [comment] = mapComments('instagram', [
      {
        id: '10',
        text: 'Super',
        timestamp: '2026-11-30T10:00:00+0000',
        from: { id: 'u1', username: 'alice' },
        like_count: 2,
        replies: { data: [{ id: '11', text: 'Merci', username: 'yuztoo' }] },
      },
    ])
    expect(comment).toMatchObject({
      id: '10',
      message: 'Super',
      fromName: '@alice',
      likeCount: 2,
      replyCount: 1,
      canReply: true,
      canLike: false,
      parentId: null,
    })
    expect(comment.replies[0]).toMatchObject({
      id: '11',
      message: 'Merci',
      fromName: '@yuztoo',
      canReply: false,
      parentId: '10',
    })
  })

  it('does not offer a reply on a hidden Instagram comment', () => {
    const [comment] = mapComments('instagram', [{ id: '10', hidden: true }])
    expect(comment.canReply).toBe(false)
    expect(comment.isHidden).toBe(true)
  })

  it('maps Facebook comments as before, with likes allowed', () => {
    const [comment] = mapComments('facebook-page', [
      {
        id: '2_3',
        message: 'Hello',
        created_time: '2026-11-30T10:00:00+0000',
        from: { id: 'p', name: 'Paul' },
        user_likes: true,
        can_remove: false,
        comments: { data: [{ id: '2_4', message: 'Re', parent: { id: '2_3' } }] },
      },
    ])
    expect(comment).toMatchObject({
      message: 'Hello',
      fromName: 'Paul',
      likedByPage: true,
      canDelete: false,
      canLike: true,
      replyCount: 1,
    })
    expect(comment.replies[0].parentId).toBe('2_3')
  })
})

describe('commentIds', () => {
  it('lists every id the post shows, replies included', () => {
    const comments = mapComments('facebook-page', [
      { id: 'a', comments: { data: [{ id: 'b' }] } },
      { id: 'c' },
    ])
    expect([...commentIds(comments)].sort()).toEqual(['a', 'b', 'c'])
  })
})
