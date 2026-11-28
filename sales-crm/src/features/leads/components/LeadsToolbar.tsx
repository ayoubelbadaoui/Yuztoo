import { Plus, Search, SlidersHorizontal, X } from 'lucide-react'
import { useState } from 'react'

import { LeadsFiltersPanel } from '@/features/leads/components/LeadsFiltersPanel'
import type {
  LeadEnumFacets,
  LeadListFilters,
} from '@/features/leads/domain/leadFilters'
import {
  emptyLeadFilters,
  leadFilterChips,
} from '@/features/leads/domain/leadFilters'
import type { LeadSegment } from '@/features/leads/hooks/useLeadsTable'

type Props = {
  segment: LeadSegment
  onSegmentChange: (segment: LeadSegment) => void
  counts: { all: number; merchant: number; client: number } | null
  search: string
  onSearchChange: (value: string) => void
  filters: LeadListFilters
  filterCount: number
  enums: LeadEnumFacets | null
  onFiltersChange: (next: LeadListFilters) => void
  onCreate: () => void
}

const segments: { id: LeadSegment; label: string }[] = [
  { id: 'all', label: 'Tous' },
  { id: 'merchant', label: 'Commerçants' },
  { id: 'client', label: 'Clients' },
]

export function LeadsToolbar({
  segment,
  onSegmentChange,
  counts,
  search,
  onSearchChange,
  filters,
  filterCount,
  enums,
  onFiltersChange,
  onCreate,
}: Props) {
  const [filtersOpen, setFiltersOpen] = useState(false)
  const chips = leadFilterChips(filters)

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
              {counts && (
                <span className="text-[11px] tabular-nums text-muted-foreground">
                  {counts[item.id]}
                </span>
              )}
            </button>
          ))}
        </div>

        <div className="flex min-w-0 flex-wrap items-center gap-2">
          <div className="flex h-9 min-w-0 flex-1 items-center gap-2 rounded-lg border border-border bg-card px-2.5 sm:flex-none">
            <Search
              className="size-4 shrink-0 text-muted-foreground"
              strokeWidth={1.5}
            />
            <input
              value={search}
              onChange={(event) => onSearchChange(event.target.value)}
              placeholder="Nom, commerce, ville…"
              className="min-w-0 w-full bg-transparent text-[13px] text-foreground outline-none placeholder:text-muted-foreground sm:w-48"
            />
          </div>
          <button
            type="button"
            onClick={() => setFiltersOpen(true)}
            aria-expanded={filtersOpen}
            aria-haspopup="dialog"
            className={`flex h-9 shrink-0 items-center gap-2 rounded-lg border px-3 text-[13px] transition-colors ${
              filterCount > 0
                ? 'border-primary/40 bg-primary/10 text-foreground'
                : 'border-border bg-card text-muted-foreground hover:text-foreground'
            }`}
          >
            <SlidersHorizontal className="size-4" strokeWidth={1.5} />
            <span className="hidden sm:inline">Filtres</span>
            {filterCount > 0 && (
              <span className="flex h-5 min-w-5 items-center justify-center rounded-full bg-primary px-1.5 text-[10px] font-semibold text-primary-foreground">
                {filterCount}
              </span>
            )}
          </button>
          <button
            type="button"
            onClick={onCreate}
            className="flex h-9 shrink-0 items-center gap-1.5 rounded-lg bg-primary px-3 text-[13px] font-medium text-primary-foreground transition-opacity hover:opacity-90"
          >
            <Plus className="size-4" strokeWidth={2} />
            Ajouter
          </button>
        </div>
      </div>

      {chips.length > 0 && (
        <div className="flex min-w-0 flex-wrap items-center gap-1.5">
          {chips.map((chip) => (
            <button
              key={chip.id}
              type="button"
              onClick={() => onFiltersChange(chip.remove(filters))}
              className="inline-flex max-w-full items-center gap-1 rounded-full border border-border bg-card px-2.5 py-1 text-[11px] text-muted-foreground transition-colors hover:border-ring hover:text-foreground"
              title="Retirer ce filtre"
            >
              <span className="truncate">{chip.label}</span>
              <X className="size-3 shrink-0" />
            </button>
          ))}
          <button
            type="button"
            onClick={() => onFiltersChange({ ...emptyLeadFilters })}
            className="inline-flex items-center gap-1 rounded-full px-2 py-1 text-[11px] text-muted-foreground transition-colors hover:text-foreground"
          >
            Tout effacer
          </button>
        </div>
      )}

      <LeadsFiltersPanel
        open={filtersOpen}
        onClose={() => setFiltersOpen(false)}
        filters={filters}
        enums={enums}
        onChange={onFiltersChange}
      />
    </div>
  )
}
