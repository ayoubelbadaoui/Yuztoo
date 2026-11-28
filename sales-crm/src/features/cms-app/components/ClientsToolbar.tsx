import { Search } from 'lucide-react'

import type { ClientStatus } from '@/features/cms-app/domain/cms'
import { clientStatusLabels } from '@/features/cms-app/domain/cms'

const statusFilters: Array<{ id: ClientStatus | 'all'; label: string }> = [
  { id: 'all', label: 'Tous' },
  { id: 'active', label: clientStatusLabels.active },
  { id: 'blocked', label: clientStatusLabels.blocked },
  { id: 'deleted', label: clientStatusLabels.deleted },
]

type Props = {
  search: string
  onSearch: (value: string) => void
  status: ClientStatus | 'all'
  onStatus: (value: ClientStatus | 'all') => void
}

export function ClientsToolbar({ search, onSearch, status, onStatus }: Props) {
  return (
    <div className="flex min-w-0 flex-col gap-2">
      <div className="flex min-w-0 flex-col gap-3 sm:flex-row sm:flex-wrap sm:items-center sm:justify-between">
        <div className="inline-flex max-w-full overflow-x-auto rounded-lg border border-border bg-card p-0.5">
          {statusFilters.map((item) => (
            <button
              key={item.id}
              type="button"
              onClick={() => onStatus(item.id)}
              className={`flex shrink-0 items-center rounded-md px-3 py-1.5 text-[13px] transition-colors ${
                status === item.id
                  ? 'bg-accent font-medium text-accent-foreground'
                  : 'text-muted-foreground hover:text-foreground'
              }`}
            >
              {item.label}
            </button>
          ))}
        </div>

        <div className="flex h-9 min-w-0 flex-1 items-center gap-2 rounded-lg border border-border bg-card px-2.5 sm:max-w-md sm:flex-none sm:flex-1">
          <Search
            className="size-4 shrink-0 text-muted-foreground"
            strokeWidth={1.5}
          />
          <input
            type="search"
            value={search}
            onChange={(event) => onSearch(event.target.value)}
            placeholder="Prénom, e-mail, téléphone ou UID…"
            className="min-w-0 flex-1 bg-transparent text-[13px] text-foreground outline-none placeholder:text-muted-foreground"
          />
        </div>
      </div>
      <p className="text-[11px] text-muted-foreground">
        Exact : prénom / nom affiché, e-mail, téléphone (06…, +33…, +212…) ou UID.
      </p>
    </div>
  )
}
