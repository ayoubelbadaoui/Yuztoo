import { ChevronLeft, ChevronRight, Plus } from 'lucide-react'
import { useState } from 'react'

import { ContentCalendarAgenda } from '@/features/marketing/components/ContentCalendarAgenda'
import { ContentCalendarGrid } from '@/features/marketing/components/ContentCalendarGrid'
import { PostComposer } from '@/features/marketing/components/PostComposer'
import { PostDetailPanel } from '@/features/marketing/components/PostDetailPanel'
import type { Post } from '@/features/marketing/domain/post'
import { useChannels } from '@/features/marketing/hooks/useMarketing'
import type { CalendarStatusFilter } from '@/features/marketing/hooks/useContentCalendar'
import { useContentCalendar } from '@/features/marketing/hooks/useContentCalendar'
import { formatMonthLabel, startOfDay } from '@/lib/dates'

const filters: { id: CalendarStatusFilter; label: string }[] = [
  { id: 'all', label: 'Toutes' },
  { id: 'pending', label: 'À venir' },
  { id: 'published', label: 'Publiées' },
  { id: 'failed', label: 'Échecs' },
]

export function ContentCalendarPage() {
  const {
    anchor,
    days,
    selectedDay,
    setSelectedDay,
    statusFilter,
    setStatusFilter,
    entriesOnDay,
    selectedEntries,
    monthStats,
    error,
    isLoading,
    shiftMonth,
    goToday,
    reload,
  } = useContentCalendar()
  const { channels } = useChannels()
  const [selectedPost, setSelectedPost] = useState<Post | null>(null)
  const [isComposing, setIsComposing] = useState(false)

  return (
    <div className="flex h-[calc(100dvh-8.5rem)] min-h-[32rem] min-w-0 flex-col gap-4">
      <header className="flex shrink-0 flex-col gap-3">
        <div className="flex flex-wrap items-start justify-between gap-3">
          <div className="flex flex-col gap-1">
            <h1 className="text-xl font-semibold tracking-tight text-foreground">
              Calendrier éditorial
            </h1>
            <p className="text-[13px] text-muted-foreground">
              Sorties Meta du mois — données live, pas de mock.
            </p>
          </div>

          <div className="flex flex-wrap items-center gap-2">
            <div className="flex items-center gap-1 rounded-lg border border-border bg-card p-0.5">
              <button
                type="button"
                onClick={() => shiftMonth(-1)}
                aria-label="Mois précédent"
                className="rounded-md p-1.5 text-muted-foreground transition-colors hover:bg-muted hover:text-foreground"
              >
                <ChevronLeft className="size-4" />
              </button>
              <span className="min-w-36 px-1 text-center text-[13px] font-medium text-foreground">
                {formatMonthLabel(anchor)}
              </span>
              <button
                type="button"
                onClick={() => shiftMonth(1)}
                aria-label="Mois suivant"
                className="rounded-md p-1.5 text-muted-foreground transition-colors hover:bg-muted hover:text-foreground"
              >
                <ChevronRight className="size-4" />
              </button>
            </div>
            <button
              type="button"
              onClick={goToday}
              className="h-9 rounded-lg border border-border bg-card px-3 text-[12px] text-foreground transition-colors hover:bg-muted"
            >
              Aujourd’hui
            </button>
            <button
              type="button"
              onClick={() => setIsComposing(true)}
              className="inline-flex h-9 items-center gap-1.5 rounded-lg bg-primary px-3 text-[13px] font-medium text-primary-foreground"
            >
              <Plus className="size-4" strokeWidth={1.75} />
              Publier
            </button>
          </div>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-3">
          <div className="inline-flex max-w-full overflow-x-auto rounded-lg border border-border bg-card p-0.5">
            {filters.map((item) => (
              <button
                key={item.id}
                type="button"
                onClick={() => setStatusFilter(item.id)}
                className={`shrink-0 rounded-md px-3 py-1.5 text-[13px] transition-colors ${
                  statusFilter === item.id
                    ? 'bg-accent font-medium text-accent-foreground'
                    : 'text-muted-foreground hover:text-foreground'
                }`}
              >
                {item.label}
              </button>
            ))}
          </div>

          <div className="flex flex-wrap gap-x-4 gap-y-1 text-[12px] tabular-nums text-muted-foreground">
            <span>
              <span className="font-medium text-foreground">
                {monthStats.total}
              </span>{' '}
              ce mois
            </span>
            <span>
              À venir{' '}
              <span className="font-medium text-foreground">
                {monthStats.pending}
              </span>
            </span>
            <span>
              Publiées{' '}
              <span className="font-medium text-foreground">
                {monthStats.published}
              </span>
            </span>
            {monthStats.failed > 0 && (
              <span className="text-destructive">
                Échecs{' '}
                <span className="font-medium">{monthStats.failed}</span>
              </span>
            )}
          </div>
        </div>
      </header>

      {error && (
        <div className="rounded-xl border border-destructive/30 bg-destructive/10 p-4 text-[13px] text-destructive">
          Impossible de charger le calendrier.
        </div>
      )}

      {isLoading && !error && (
        <div className="grid min-h-0 flex-1 gap-4 lg:grid-cols-[1fr_20rem]">
          <div className="animate-pulse rounded-xl bg-muted" />
          <div className="hidden animate-pulse rounded-xl bg-muted lg:block" />
        </div>
      )}

      {!isLoading && !error && (
        <div className="flex min-h-0 flex-1 flex-col gap-4 lg:flex-row">
          <ContentCalendarGrid
            days={days}
            anchor={anchor}
            selectedDay={selectedDay}
            entriesOnDay={entriesOnDay}
            onSelectDay={(day) => setSelectedDay(startOfDay(day))}
          />
          <ContentCalendarAgenda
            day={selectedDay}
            entries={selectedEntries}
            channels={channels}
            onSelect={(entry) => setSelectedPost(entry.post)}
          />
        </div>
      )}

      {selectedPost && (
        <PostDetailPanel
          post={selectedPost}
          channels={channels}
          onClose={() => setSelectedPost(null)}
          onChanged={() => {
            setSelectedPost(null)
            void reload()
          }}
        />
      )}

      {isComposing && (
        <PostComposer
          channels={channels.filter((c) => c.status !== 'disconnected')}
          onClose={() => setIsComposing(false)}
          onPublished={() => {
            setIsComposing(false)
            void reload()
          }}
        />
      )}
    </div>
  )
}
