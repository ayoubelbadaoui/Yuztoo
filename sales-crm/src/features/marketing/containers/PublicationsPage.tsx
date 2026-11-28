import {
  AlertTriangle,
  CheckCircle2,
  Clock3,
  Megaphone,
  Plug,
} from 'lucide-react'
import { useMemo, useState } from 'react'

import { PostComposer } from '@/features/marketing/components/PostComposer'
import { PostDetailPanel } from '@/features/marketing/components/PostDetailPanel'
import { PostsFeed } from '@/features/marketing/components/PostsFeed'
import { PublicationsToolbar } from '@/features/marketing/components/PublicationsToolbar'
import type { Post } from '@/features/marketing/domain/post'
import {
  useChannels,
  useMarketing,
} from '@/features/marketing/hooks/useMarketing'

export function PublicationsPage() {
  const { filter, setFilter, posts, counts, summary, error, isLoading, reload } =
    useMarketing()
  const { channels } = useChannels()
  const [selected, setSelected] = useState<Post | null>(null)
  const [isComposing, setIsComposing] = useState(false)
  const [search, setSearch] = useState('')

  const refresh = async () => {
    setSelected(null)
    setIsComposing(false)
    await reload()
  }

  const query = search.trim().toLowerCase()
  const visible = useMemo(() => {
    if (!query) return posts
    return posts.filter((post) => {
      const haystack = [
        post.caption,
        post.author,
        post.mediaLabel ?? '',
        post.format,
      ]
        .join(' ')
        .toLowerCase()
      return haystack.includes(query)
    })
  }, [posts, query])

  const failedTotal = (counts?.failed ?? 0) + (counts?.partial ?? 0)
  const kpis =
    summary && counts
      ? [
          {
            label: 'Publications',
            value: String(counts.all),
            hint: 'Dans cet espace',
            icon: Megaphone,
          },
          {
            label: 'Programmées',
            value: String(counts.scheduled),
            hint: 'En file d’attente',
            icon: Clock3,
          },
          {
            label: 'Publiées',
            value: String(counts.published),
            hint: 'Sur Meta',
            icon: CheckCircle2,
          },
          {
            label: 'Comptes',
            value: String(summary.connectedCount),
            hint:
              summary.expiringCount > 0
                ? `${summary.expiringCount} jeton${summary.expiringCount > 1 ? 's' : ''} à renouveler`
                : failedTotal > 0
                  ? `${failedTotal} à retravailler`
                  : 'Facebook & Instagram',
            icon: summary.expiringCount > 0 ? AlertTriangle : Plug,
          },
        ]
      : []

  return (
    <div className="flex min-w-0 flex-col gap-4">
      <header className="flex flex-col gap-1">
        <h1 className="text-xl font-semibold tracking-tight text-foreground">
          Publications
        </h1>
        <p className="text-[13px] text-muted-foreground">
          Facebook & Instagram — brouillons, programmation et suivi réel.
        </p>
      </header>

      {kpis.length > 0 && (
        <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
          {kpis.map((kpi) => {
            const Icon = kpi.icon
            return (
              <div
                key={kpi.label}
                className="rounded-xl border border-border bg-card p-4"
              >
                <div className="flex items-center justify-between">
                  <span className="text-[12px] font-medium uppercase tracking-wide text-muted-foreground">
                    {kpi.label}
                  </span>
                  <Icon className="size-4 text-primary" strokeWidth={1.5} />
                </div>
                <p className="mt-3 text-2xl font-semibold tabular-nums tracking-tight text-card-foreground">
                  {kpi.value}
                </p>
                <p className="mt-1 text-[12px] text-muted-foreground">
                  {kpi.hint}
                </p>
              </div>
            )
          })}
        </div>
      )}

      <PublicationsToolbar
        filter={filter}
        onFilterChange={setFilter}
        counts={counts}
        search={search}
        onSearchChange={setSearch}
        onCreate={() => setIsComposing(true)}
      />

      {error && (
        <div className="rounded-xl border border-destructive/30 bg-destructive/10 p-4 text-[13px] text-destructive">
          Impossible de charger les publications.
        </div>
      )}

      {isLoading && !error && (
        <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
          {[0, 1, 2, 3, 4, 5].map((index) => (
            <div
              key={index}
              className="h-64 animate-pulse rounded-xl bg-muted"
            />
          ))}
        </div>
      )}

      {!isLoading && !error && (
        <PostsFeed
          posts={visible}
          channels={channels}
          onSelect={setSelected}
        />
      )}

      {selected && (
        <PostDetailPanel
          post={selected}
          channels={channels}
          onClose={() => setSelected(null)}
          onChanged={() => void refresh()}
        />
      )}

      {isComposing && (
        <PostComposer
          channels={channels.filter((c) => c.status !== 'disconnected')}
          onClose={() => setIsComposing(false)}
          onPublished={() => void refresh()}
        />
      )}
    </div>
  )
}
