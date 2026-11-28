import { X } from 'lucide-react'
import { useCallback, useEffect } from 'react'
import type { ReactNode } from 'react'

import { MultiSearchSelect } from '@/components/ui/MultiSearchSelect'
import type { MultiSearchOption } from '@/components/ui/MultiSearchSelect'
import { useAuth } from '@/features/auth/hooks/useAuth'
import {
  leadSourceLabels,
  leadStageLabels,
  priorityLabels,
} from '@/features/leads/domain/lead'
import type {
  LeadEnumFacets,
  LeadFacetField,
  LeadListFilters,
} from '@/features/leads/domain/leadFilters'
import {
  countActiveFilters,
  emptyLeadFilters,
} from '@/features/leads/domain/leadFilters'
import { searchLeadFacetValues } from '@/features/leads/services/leadService'

type Props = {
  open: boolean
  onClose: () => void
  filters: LeadListFilters
  enums: LeadEnumFacets | null
  onChange: (next: LeadListFilters) => void
}

function toggleValue<T>(list: T[], value: T): T[] {
  return list.includes(value)
    ? list.filter((item) => item !== value)
    : [...list, value]
}

function Section({
  title,
  hint,
  children,
}: {
  title: string
  hint?: string
  children: ReactNode
}) {
  return (
    <section className="flex flex-col gap-2">
      <div>
        <h3 className="text-[12px] font-semibold text-card-foreground">
          {title}
        </h3>
        {hint && (
          <p className="mt-0.5 text-[11px] text-muted-foreground">{hint}</p>
        )}
      </div>
      {children}
    </section>
  )
}

function EnumChip({
  active,
  label,
  onClick,
}: {
  active: boolean
  label: string
  onClick: () => void
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-pressed={active}
      className={`rounded-full px-2.5 py-1 text-[12px] transition-colors ${
        active
          ? 'bg-primary text-primary-foreground'
          : 'border border-border bg-background text-muted-foreground hover:border-ring hover:text-foreground'
      }`}
    >
      {label}
    </button>
  )
}

export function LeadsFiltersPanel({
  open,
  onClose,
  filters,
  enums,
  onChange,
}: Props) {
  const { session } = useAuth()
  const workspaceId = session?.activeWorkspaceId ?? null
  const activeCount = countActiveFilters(filters)

  useEffect(() => {
    if (!open) return
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Escape') onClose()
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [open, onClose])

  const loadFacet = useCallback(
    (field: LeadFacetField) => async (query: string) => {
      if (!workspaceId) return [] as MultiSearchOption[]
      const { data } = await searchLeadFacetValues(workspaceId, field, query)
      return (data ?? []).map((value) => ({ id: value, label: value }))
    },
    [workspaceId],
  )

  const loadTrades = useCallback(
    (query: string) => loadFacet('trade')(query),
    [loadFacet],
  )
  const loadCities = useCallback(
    (query: string) => loadFacet('city')(query),
    [loadFacet],
  )
  const loadOwners = useCallback(
    (query: string) => loadFacet('owner')(query),
    [loadFacet],
  )

  if (!open) return null

  return (
    <div className="fixed inset-0 z-40 flex justify-end">
      <button
        type="button"
        aria-label="Fermer les filtres"
        onClick={onClose}
        className="absolute inset-0 bg-foreground/20"
      />

      <aside
        role="dialog"
        aria-modal="true"
        aria-label="Filtrer les leads"
        className="pop-in relative flex h-full w-full max-w-md flex-col border-l border-border bg-card shadow-2xl"
      >
        <header className="flex shrink-0 items-start justify-between gap-3 border-b border-border p-4">
          <div>
            <h2 className="text-[15px] font-semibold text-card-foreground">
              Filtrer les leads
            </h2>
            <p className="mt-0.5 text-[12px] text-muted-foreground">
              Enums en puces · métiers / villes via recherche (pas de liste
              géante).
            </p>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Fermer"
            className="rounded-md p-1.5 text-muted-foreground transition-colors hover:bg-accent hover:text-accent-foreground"
          >
            <X className="size-4" />
          </button>
        </header>

        <div className="crm-scroll flex min-h-0 flex-1 flex-col gap-5 overflow-y-auto p-4">
          {!enums ? (
            <p className="text-[13px] text-muted-foreground">
              Chargement des filtres…
            </p>
          ) : (
            <>
              {enums.sources.length > 0 && (
                <Section title="Source">
                  <div className="flex flex-wrap gap-1.5">
                    {enums.sources.map((source) => (
                      <EnumChip
                        key={source}
                        active={filters.sources.includes(source)}
                        label={leadSourceLabels[source]}
                        onClick={() =>
                          onChange({
                            ...filters,
                            sources: toggleValue(filters.sources, source),
                          })
                        }
                      />
                    ))}
                  </div>
                </Section>
              )}

              {enums.stages.length > 0 && (
                <Section title="Étape">
                  <div className="flex flex-wrap gap-1.5">
                    {enums.stages.map((stage) => (
                      <EnumChip
                        key={stage}
                        active={filters.stages.includes(stage)}
                        label={leadStageLabels[stage]}
                        onClick={() =>
                          onChange({
                            ...filters,
                            stages: toggleValue(filters.stages, stage),
                          })
                        }
                      />
                    ))}
                  </div>
                </Section>
              )}

              {enums.priorities.length > 0 && (
                <Section title="Priorité">
                  <div className="flex flex-wrap gap-1.5">
                    {enums.priorities.map((priority) => (
                      <EnumChip
                        key={priority}
                        active={filters.priorities.includes(priority)}
                        label={priorityLabels[priority]}
                        onClick={() =>
                          onChange({
                            ...filters,
                            priorities: toggleValue(
                              filters.priorities,
                              priority,
                            ),
                          })
                        }
                      />
                    ))}
                  </div>
                </Section>
              )}

              <Section title="Vitrine Yuztoo">
                <div className="flex flex-wrap gap-1.5">
                  <EnumChip
                    active={filters.storefront === null}
                    label="Toutes"
                    onClick={() => onChange({ ...filters, storefront: null })}
                  />
                  <EnumChip
                    active={filters.storefront === true}
                    label="Avec vitrine"
                    onClick={() => onChange({ ...filters, storefront: true })}
                  />
                  <EnumChip
                    active={filters.storefront === false}
                    label="Sans vitrine"
                    onClick={() => onChange({ ...filters, storefront: false })}
                  />
                </div>
              </Section>

              <Section
                title="Métier"
                hint="Recherchez un métier — jamais toute la liste."
              >
                <MultiSearchSelect
                  values={filters.trades}
                  onChange={(trades) => onChange({ ...filters, trades })}
                  loadOptions={loadTrades}
                  placeholder="Ajouter un métier…"
                  searchPlaceholder="Ex. coiffure, restaurant…"
                  emptyLabel="Aucun métier trouvé"
                />
              </Section>

              <Section
                title="Ville"
                hint="Tapez pour affiner parmi les villes présentes."
              >
                <MultiSearchSelect
                  values={filters.cities}
                  onChange={(cities) => onChange({ ...filters, cities })}
                  loadOptions={loadCities}
                  placeholder="Ajouter une ville…"
                  searchPlaceholder="Ex. Belfort, Lyon…"
                  emptyLabel="Aucune ville trouvée"
                />
              </Section>

              <Section title="Responsable">
                <MultiSearchSelect
                  values={filters.owners}
                  onChange={(owners) => onChange({ ...filters, owners })}
                  loadOptions={loadOwners}
                  placeholder="Ajouter un responsable…"
                  searchPlaceholder="Nom du responsable…"
                  emptyLabel="Aucun responsable trouvé"
                />
              </Section>
            </>
          )}
        </div>

        <footer className="flex shrink-0 items-center justify-between gap-2 border-t border-border p-4">
          <button
            type="button"
            disabled={activeCount === 0}
            onClick={() => onChange({ ...emptyLeadFilters })}
            className="h-9 rounded-lg border border-border px-3 text-[13px] text-foreground transition-colors hover:bg-muted disabled:opacity-40"
          >
            Tout effacer
          </button>
          <button
            type="button"
            onClick={onClose}
            className="h-9 rounded-lg bg-primary px-3.5 text-[13px] font-medium text-primary-foreground"
          >
            {activeCount > 0
              ? `Voir les résultats (${activeCount})`
              : 'Fermer'}
          </button>
        </footer>
      </aside>
    </div>
  )
}
