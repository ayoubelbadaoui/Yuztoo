import { Plus, Search } from 'lucide-react'

import type { LeadType } from '@/features/leads/domain/lead'

export type PipelineSegment = LeadType | 'all'

type Props = {
  segment: PipelineSegment
  onSegmentChange: (segment: PipelineSegment) => void
  search: string
  onSearchChange: (value: string) => void
  onCreate: () => void
  dealCount: number
  openAmountLabel: string
  wonAmountLabel: string
}

const segments: { id: PipelineSegment; label: string }[] = [
  { id: 'all', label: 'Tous' },
  { id: 'merchant', label: 'Commerçants' },
  { id: 'client', label: 'Clients' },
]

export function PipelineToolbar({
  segment,
  onSegmentChange,
  search,
  onSearchChange,
  onCreate,
  dealCount,
  openAmountLabel,
  wonAmountLabel,
}: Props) {
  return (
    <div className="flex min-w-0 flex-col gap-3">
      <div className="flex min-w-0 flex-col gap-3 sm:flex-row sm:flex-wrap sm:items-center sm:justify-between">
        <div className="inline-flex max-w-full overflow-x-auto rounded-lg border border-border bg-card p-0.5">
          {segments.map((item) => (
            <button
              key={item.id}
              type="button"
              onClick={() => onSegmentChange(item.id)}
              className={`flex shrink-0 items-center gap-1.5 rounded-md px-3 py-1.5 text-[13px] transition-colors ${
                segment === item.id
                  ? 'bg-accent font-medium text-accent-foreground'
                  : 'text-muted-foreground hover:text-foreground'
              }`}
            >
              {item.label}
            </button>
          ))}
        </div>

        <div className="flex min-w-0 flex-wrap items-center gap-2">
          <div className="flex h-9 min-w-0 flex-1 items-center gap-2 rounded-lg border border-border bg-card px-2.5 sm:flex-none sm:w-56">
            <Search
              className="size-4 shrink-0 text-muted-foreground"
              strokeWidth={1.5}
            />
            <input
              value={search}
              onChange={(event) => onSearchChange(event.target.value)}
              placeholder="Rechercher sur le board…"
              className="min-w-0 flex-1 bg-transparent text-[13px] text-foreground outline-none placeholder:text-muted-foreground"
            />
          </div>
          <button
            type="button"
            onClick={onCreate}
            className="inline-flex h-9 shrink-0 items-center gap-1.5 rounded-lg bg-primary px-3 text-[13px] font-medium text-primary-foreground"
          >
            <Plus className="size-4" strokeWidth={1.75} />
            Nouveau lead
          </button>
        </div>
      </div>

      <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-[12px] tabular-nums text-muted-foreground">
        <span>
          <span className="font-medium text-foreground">{dealCount}</span> leads
          visibles
        </span>
        <span>
          Ouvert{' '}
          <span className="font-medium text-foreground">{openAmountLabel}</span>
        </span>
        <span>
          Gagné{' '}
          <span className="font-medium text-foreground">{wonAmountLabel}</span>
        </span>
      </div>
    </div>
  )
}
