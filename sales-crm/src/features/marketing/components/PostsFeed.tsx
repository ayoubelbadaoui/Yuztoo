import { ImageIcon } from 'lucide-react'

import { Badge } from '@/components/ui/Badge'
import type { BadgeTone } from '@/components/ui/Badge'
import type { Channel } from '@/features/marketing/domain/channel'
import type { Post, PostStatus } from '@/features/marketing/domain/post'
import {
  failedCount,
  formatSchedule,
  postFormatLabels,
  postStatusLabels,
  publishedCount,
} from '@/features/marketing/domain/post'
import { recurrenceFreqLabels } from '@/features/marketing/domain/recurrence'

const tones: Record<PostStatus, BadgeTone> = {
  draft: 'neutral',
  scheduled: 'primary',
  publishing: 'warning',
  published: 'success',
  partial: 'warning',
  failed: 'danger',
}

type Props = {
  posts: Post[]
  channels: Channel[]
  onSelect: (post: Post) => void
}

export function PostsFeed({ posts, channels, onSelect }: Props) {
  const channelName = (id: string) =>
    channels.find((channel) => channel.id === id)?.name ?? 'Compte'

  if (posts.length === 0) {
    return (
      <div className="rounded-xl border border-dashed border-border bg-card px-6 py-14 text-center">
        <p className="text-[14px] font-medium text-foreground">
          Aucune publication
        </p>
        <p className="mt-1 text-[13px] text-muted-foreground">
          Créez un post pour Facebook ou Instagram — brouillon ou programmé.
        </p>
      </div>
    )
  }

  return (
    <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
      {posts.map((post) => {
        const failed = failedCount(post)
        const ok = publishedCount(post)
        const when = post.publishedAt ?? post.scheduledAt
        const destinations = post.targets
          .slice(0, 2)
          .map((target) => channelName(target.channelId))
          .join(' · ')
        const extra = post.targets.length > 2 ? ` +${post.targets.length - 2}` : ''

        return (
          <button
            key={post.id}
            type="button"
            onClick={() => onSelect(post)}
            className="group flex min-w-0 flex-col overflow-hidden rounded-xl border border-border bg-card text-left transition-colors hover:border-primary/40 hover:shadow-sm focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
          >
            <div className="relative aspect-[16/10] overflow-hidden bg-muted">
              {post.mediaUrl ? (
                <img
                  src={post.mediaUrl}
                  alt=""
                  className="size-full object-cover transition-transform duration-300 group-hover:scale-[1.02]"
                />
              ) : (
                <div className="flex size-full flex-col items-center justify-center gap-2 text-muted-foreground">
                  <ImageIcon className="size-8 opacity-40" strokeWidth={1.25} />
                  <span className="text-[11px]">Sans visuel</span>
                </div>
              )}
              <div className="absolute left-2 top-2 flex flex-wrap gap-1.5">
                <Badge tone={tones[post.status]}>
                  {postStatusLabels[post.status]}
                </Badge>
                <span className="rounded-md bg-background/90 px-1.5 py-0.5 text-[10px] font-medium text-foreground backdrop-blur">
                  {postFormatLabels[post.format]}
                </span>
              </div>
            </div>

            <div className="flex min-w-0 flex-1 flex-col gap-2 p-3.5">
              <p className="line-clamp-2 text-[13px] font-medium leading-snug text-card-foreground">
                {post.caption.trim() || 'Sans texte'}
              </p>

              <div className="mt-auto flex flex-col gap-1.5 border-t border-border pt-2.5 text-[11px] text-muted-foreground">
                <div className="flex items-center justify-between gap-2">
                  <span className="truncate">
                    {when ? formatSchedule(when) : 'Non planifiée'}
                    {post.recurrence.freq !== 'once'
                      ? ` · ${recurrenceFreqLabels[post.recurrence.freq]}`
                      : ''}
                  </span>
                  <span className="shrink-0 tabular-nums">
                    {ok}/{post.targets.length}
                    {failed > 0 ? (
                      <span className="text-destructive">{` · ${failed} échec`}</span>
                    ) : null}
                  </span>
                </div>
                <p className="truncate">
                  {destinations}
                  {extra}
                  {destinations ? ' · ' : ''}
                  {post.author}
                </p>
              </div>
            </div>
          </button>
        )
      })}
    </div>
  )
}
