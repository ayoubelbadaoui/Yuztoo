import { Link2, Search, UserPlus, X } from 'lucide-react'
import { useEffect, useId, useRef, useState } from 'react'

import type { Lead, LeadType } from '@/features/leads/domain/lead'
import { leadTypeLabels } from '@/features/leads/domain/lead'
import { searchLeads } from '@/features/leads/services/leadService'

type Props = {
  workspaceId: string
  personName: string
  isBusy: boolean
  onCreate: (type: LeadType) => void
  onLink: (leadId: string) => void
  onClose: () => void
}

export function AttachLeadMenu({
  workspaceId,
  personName,
  isBusy,
  onCreate,
  onLink,
  onClose,
}: Props) {
  const titleId = useId()
  const root = useRef<HTMLDivElement>(null)
  const [query, setQuery] = useState(personName)
  const [results, setResults] = useState<Lead[]>([])
  const [isSearching, setIsSearching] = useState(false)

  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Escape') onClose()
    }
    const onPointer = (event: PointerEvent) => {
      if (!root.current?.contains(event.target as Node)) onClose()
    }
    window.addEventListener('keydown', onKey)
    document.addEventListener('pointerdown', onPointer)
    return () => {
      window.removeEventListener('keydown', onKey)
      document.removeEventListener('pointerdown', onPointer)
    }
  }, [onClose])

  useEffect(() => {
    let cancelled = false
    const timer = window.setTimeout(() => {
      setIsSearching(true)
      void searchLeads(workspaceId, query, 8).then(({ data }) => {
        if (cancelled) return
        setResults(data ?? [])
        setIsSearching(false)
      })
    }, 280)
    return () => {
      cancelled = true
      window.clearTimeout(timer)
    }
  }, [query, workspaceId])

  return (
    <div
      ref={root}
      role="dialog"
      aria-labelledby={titleId}
      className="absolute right-0 top-full z-30 mt-1 w-[min(100vw-2rem,20rem)] overflow-hidden rounded-xl border border-border bg-popover shadow-xl"
    >
      <div className="flex items-center justify-between border-b border-border px-3 py-2">
        <p id={titleId} className="text-[13px] font-semibold text-popover-foreground">
          Ajouter comme lead
        </p>
        <button
          type="button"
          aria-label="Fermer"
          onClick={onClose}
          className="rounded-md p-1 text-muted-foreground hover:bg-muted hover:text-foreground"
        >
          <X className="size-4" />
        </button>
      </div>

      <div className="space-y-2 border-b border-border p-3">
        <p className="text-[11px] text-muted-foreground">
          Créer une nouvelle fiche pour{' '}
          <span className="font-medium text-foreground">{personName}</span>
        </p>
        <div className="flex gap-2">
          <button
            type="button"
            disabled={isBusy}
            onClick={() => onCreate('client')}
            className="inline-flex h-8 flex-1 items-center justify-center gap-1 rounded-lg bg-primary px-2 text-[12px] font-medium text-primary-foreground disabled:opacity-50"
          >
            <UserPlus className="size-3.5" strokeWidth={1.75} />
            Client
          </button>
          <button
            type="button"
            disabled={isBusy}
            onClick={() => onCreate('merchant')}
            className="inline-flex h-8 flex-1 items-center justify-center gap-1 rounded-lg border border-border bg-card px-2 text-[12px] font-medium text-foreground hover:bg-muted disabled:opacity-50"
          >
            <UserPlus className="size-3.5" strokeWidth={1.75} />
            Commerçant
          </button>
        </div>
      </div>

      <div className="p-3">
        <p className="mb-2 text-[11px] font-medium text-muted-foreground">
          Ou lier un lead existant
        </p>
        <div className="flex h-8 items-center gap-2 rounded-lg border border-border bg-card px-2">
          <Search className="size-3.5 shrink-0 text-muted-foreground" />
          <input
            value={query}
            onChange={(event) => setQuery(event.target.value)}
            placeholder="Rechercher un lead…"
            className="min-w-0 flex-1 bg-transparent text-[12px] outline-none placeholder:text-muted-foreground"
            autoFocus
          />
        </div>

        <ul className="mt-2 max-h-40 space-y-0.5 overflow-y-auto">
          {isSearching && (
            <li className="px-2 py-2 text-[12px] text-muted-foreground">
              Recherche…
            </li>
          )}
          {!isSearching && results.length === 0 && (
            <li className="px-2 py-2 text-[12px] text-muted-foreground">
              Aucun lead trouvé
            </li>
          )}
          {results.map((lead) => (
            <li key={lead.id}>
              <button
                type="button"
                disabled={isBusy}
                onClick={() => onLink(lead.id)}
                className="flex w-full items-start gap-2 rounded-lg px-2 py-1.5 text-left hover:bg-accent disabled:opacity-50"
              >
                <Link2 className="mt-0.5 size-3.5 shrink-0 text-muted-foreground" />
                <span className="min-w-0 flex-1">
                  <span className="block truncate text-[12px] font-medium text-foreground">
                    {lead.name}
                  </span>
                  <span className="block truncate text-[11px] text-muted-foreground">
                    {leadTypeLabels[lead.type]}
                    {lead.company && lead.company !== '—'
                      ? ` · ${lead.company}`
                      : ''}
                  </span>
                </span>
              </button>
            </li>
          ))}
        </ul>
      </div>
    </div>
  )
}
