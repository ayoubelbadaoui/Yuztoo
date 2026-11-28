import { Plus, Search } from 'lucide-react'

import { postStatusLabels } from '@/features/marketing/domain/post'
import type { PostFilter } from '@/features/marketing/services/marketingService'

type Props = {
  filter: PostFilter
  onFilterChange: (filter: PostFilter) => void
  counts: Record<PostFilter, number> | null
  search: string
  onSearchChange: (value: string) => void
  onCreate: () => void
}

const filters: PostFilter[] = [
  'all',
  'draft',
  'scheduled',
  'published',
  'partial',
  'failed',
]

const filterLabels: Record<PostFilter, string> = {
  all: 'Toutes',
  ...postStatusLabels,
}

export function PublicationsToolbar({
  filter,
  onFilterChange,
  counts,
  search,
  onSearchChange,
  onCreate,
}: Props) {
  return (
    <div className="flex min-w-0 flex-col gap-3">
      <div className="flex min-w-0 flex-col gap-3 sm:flex-row sm:flex-wrap sm:items-center sm:justify-between">
        <div className="inline-flex max-w-full overflow-x-auto rounded-lg border border-border bg-card p-0.5">
          {filters.map((option) => (
            <button
              key={option}
              type="button"
              onClick={() => onFilterChange(option)}
              className={`flex shrink-0 items-center gap-1.5 rounded-md px-3 py-1.5 text-[13px] transition-colors ${
                filter === option
                  ? 'bg-accent font-medium text-accent-foreground'
                  : 'text-muted-foreground hover:text-foreground'
              }`}
            >
              {filterLabels[option]}
              {counts && (
                <span className="text-[11px] tabular-nums text-muted-foreground">
                  {counts[option]}
                </span>
              )}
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
              placeholder="Rechercher…"
              className="min-w-0 flex-1 bg-transparent text-[13px] text-foreground outline-none placeholder:text-muted-foreground"
            />
          </div>
          <button
            type="button"
            onClick={onCreate}
            className="inline-flex h-9 shrink-0 items-center gap-1.5 rounded-lg bg-primary px-3 text-[13px] font-medium text-primary-foreground"
          >
            <Plus className="size-4" strokeWidth={1.75} />
            Nouvelle
          </button>
        </div>
      </div>
    </div>
  )
}
