import type { CalendarEntry } from '@/features/marketing/services/marketingService'
import { isSameDay, weekdayLabels } from '@/lib/dates'

type Props = {
  days: Date[]
  anchor: Date
  selectedDay: Date
  entriesOnDay: (day: Date) => CalendarEntry[]
  onSelectDay: (day: Date) => void
}

function chipsFor(entries: CalendarEntry[]) {
  const shown = entries.slice(0, 3)
  const rest = entries.length - shown.length
  return { shown, rest }
}

function chipClass(status: CalendarEntry['runStatus']): string {
  if (status === 'published') return 'bg-emerald-500/15 text-emerald-700 dark:text-emerald-300'
  if (status === 'failed' || status === 'partial') {
    return 'bg-destructive/15 text-destructive'
  }
  if (status === 'publishing') return 'bg-amber-500/15 text-amber-700 dark:text-amber-300'
  return 'bg-primary/15 text-primary'
}

export function ContentCalendarGrid({
  days,
  anchor,
  selectedDay,
  entriesOnDay,
  onSelectDay,
}: Props) {
  const today = new Date()

  return (
    <div className="flex min-h-0 min-w-0 flex-1 flex-col overflow-hidden rounded-xl border border-border bg-card">
      <div className="grid shrink-0 grid-cols-7 border-b border-border">
        {weekdayLabels.map((label) => (
          <span
            key={label}
            className="px-1 py-2 text-center text-[11px] font-semibold uppercase tracking-wide text-muted-foreground sm:px-2"
          >
            {label}
          </span>
        ))}
      </div>

      <div className="grid min-h-0 flex-1 grid-cols-7 grid-rows-6">
        {days.map((day) => {
          const dayEntries = entriesOnDay(day)
          const { shown, rest } = chipsFor(dayEntries)
          const inMonth = day.getMonth() === anchor.getMonth()
          const selected = isSameDay(day, selectedDay)
          const isToday = isSameDay(day, today)

          return (
            <button
              key={day.toISOString()}
              type="button"
              onClick={() => onSelectDay(day)}
              className={`flex min-h-0 flex-col gap-1 overflow-hidden border-b border-r border-border p-1 text-left transition-colors last:border-r-0 sm:p-1.5 ${
                selected ? 'bg-primary/5 ring-1 ring-inset ring-primary/30' : ''
              } ${inMonth ? 'hover:bg-muted/50' : 'bg-muted/20 hover:bg-muted/40'}`}
            >
              <span
                className={`inline-flex size-6 items-center justify-center rounded-full text-[11px] tabular-nums ${
                  isToday
                    ? 'bg-primary font-semibold text-primary-foreground'
                    : inMonth
                      ? 'text-foreground'
                      : 'text-muted-foreground/50'
                }`}
              >
                {day.getDate()}
              </span>

              <div className="flex min-h-0 flex-1 flex-col gap-0.5 overflow-hidden">
                {shown.map((entry) => (
                  <span
                    key={entry.runId}
                    className={`truncate rounded px-1 py-0.5 text-[9px] font-medium leading-tight sm:text-[10px] ${chipClass(entry.runStatus)}`}
                  >
                    {entry.post.caption.trim() || entry.post.format}
                  </span>
                ))}
                {rest > 0 && (
                  <span className="px-1 text-[9px] tabular-nums text-muted-foreground sm:text-[10px]">
                    +{rest}
                  </span>
                )}
              </div>
            </button>
          )
        })}
      </div>
    </div>
  )
}
