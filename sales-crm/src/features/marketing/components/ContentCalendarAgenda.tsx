import type { Channel } from '@/features/marketing/domain/channel'
import { networkMixLabel } from '@/features/marketing/domain/channel'
import {
  formatSchedule,
  postFormatLabels,
  postRunStatusLabels,
  postStatusLabels,
} from '@/features/marketing/domain/post'
import type { CalendarEntry } from '@/features/marketing/services/marketingService'
import { formatDayLabel, formatTime } from '@/lib/dates'

type Props = {
  day: Date
  entries: CalendarEntry[]
  channels: Channel[]
  onSelect: (entry: CalendarEntry) => void
}

function toneClass(status: CalendarEntry['runStatus']): string {
  if (status === 'published') return 'border-l-emerald-500 bg-emerald-500/10'
  if (status === 'failed' || status === 'partial') {
    return 'border-l-destructive bg-destructive/10'
  }
  if (status === 'publishing') return 'border-l-amber-500 bg-amber-500/10'
  return 'border-l-primary bg-primary/10'
}

export function ContentCalendarAgenda({
  day,
  entries,
  channels,
  onSelect,
}: Props) {
  return (
    <aside className="flex h-full min-h-0 w-full flex-col rounded-xl border border-border bg-card lg:w-80 lg:shrink-0">
      <header className="shrink-0 border-b border-border px-3.5 py-3">
        <p className="text-[11px] font-semibold uppercase tracking-wide text-muted-foreground">
          Agenda
        </p>
        <h2 className="mt-0.5 text-[14px] font-semibold text-card-foreground">
          {formatDayLabel(day)}
        </h2>
        <p className="mt-0.5 text-[12px] text-muted-foreground">
          {entries.length === 0
            ? 'Rien de prévu'
            : `${entries.length} sortie${entries.length > 1 ? 's' : ''}`}
        </p>
      </header>

      <ul className="scrollbar-none flex min-h-0 flex-1 flex-col gap-2 overflow-y-auto p-2.5">
        {entries.length === 0 && (
          <li className="flex flex-1 items-center justify-center px-3 py-8 text-center text-[12px] text-muted-foreground">
            Sélectionnez un jour avec des pastilles, ou créez une publication.
          </li>
        )}

        {entries.map((entry) => {
          const targets = entry.post.targets
            .map((target) =>
              channels.find((channel) => channel.id === target.channelId),
            )
            .filter((channel): channel is Channel => Boolean(channel))

          return (
            <li key={entry.runId}>
              <button
                type="button"
                onClick={() => onSelect(entry)}
                className={`flex w-full flex-col gap-1 rounded-lg border border-transparent border-l-2 px-2.5 py-2 text-left transition-colors hover:border-border ${toneClass(entry.runStatus)}`}
              >
                <div className="flex items-center justify-between gap-2">
                  <span className="text-[12px] font-semibold tabular-nums text-foreground">
                    {formatTime(entry.runAt)}
                  </span>
                  <span className="truncate text-[10px] text-muted-foreground">
                    {postRunStatusLabels[entry.runStatus]}
                  </span>
                </div>
                <p className="line-clamp-2 text-[12px] font-medium text-foreground">
                  {entry.post.caption.trim() || 'Sans texte'}
                </p>
                <p className="truncate text-[11px] text-muted-foreground">
                  {postFormatLabels[entry.post.format]}
                  {' · '}
                  {targets.length > 0
                    ? networkMixLabel(targets)
                    : `${entry.post.targets.length} comptes`}
                </p>
                <p className="truncate text-[10px] text-muted-foreground">
                  {postStatusLabels[entry.post.status]}
                  {' · '}
                  {formatSchedule(entry.runAt)}
                </p>
              </button>
            </li>
          )
        })}
      </ul>
    </aside>
  )
}
