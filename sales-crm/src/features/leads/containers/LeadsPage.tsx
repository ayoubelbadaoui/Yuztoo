import { useState } from 'react'

import { LeadCreatePanel } from '@/features/leads/components/LeadCreatePanel'
import { LeadEditPanel } from '@/features/leads/components/LeadEditPanel'
import { LeadsPagination } from '@/features/leads/components/LeadsPagination'
import { LeadsTable } from '@/features/leads/components/LeadsTable'
import { LeadsToolbar } from '@/features/leads/components/LeadsToolbar'
import type { Lead } from '@/features/leads/domain/lead'
import type { LeadSegment } from '@/features/leads/hooks/useLeadsTable'
import { useLeadsTable } from '@/features/leads/hooks/useLeadsTable'

const titles: Record<LeadSegment, string> = {
  all: 'Tous les leads',
  merchant: 'Leads commerçants',
  client: 'Leads clients',
}

export function LeadsPage({ initialSegment }: { initialSegment: LeadSegment }) {
  const {
    segment,
    setSegment,
    search,
    setSearch,
    filters,
    setFilters,
    filterCount,
    enums,
    sortKey,
    sortAsc,
    toggleSort,
    page,
    setPage,
    pageSize,
    setPageSize,
    total,
    totalPages,
    leads,
    counts,
    error,
    isLoading,
    reload,
  } = useLeadsTable(initialSegment)

  const [editing, setEditing] = useState<Lead | null>(null)
  const [creating, setCreating] = useState(false)

  return (
    <div className="flex min-w-0 flex-col gap-4">
      <header className="flex flex-col gap-1">
        <h1 className="text-xl font-semibold tracking-tight text-foreground">
          {titles[segment]}
        </h1>
        <p className="text-[13px] text-muted-foreground">
          {`${total} lead${total > 1 ? 's' : ''}`}
          {segment === 'client'
            ? ' · segment clients'
            : ' · commerçants & prospection'}
          {` · ${pageSize} par page`}
        </p>
      </header>

      <LeadsToolbar
        segment={segment}
        onSegmentChange={setSegment}
        counts={counts}
        search={search}
        onSearchChange={setSearch}
        filters={filters}
        filterCount={filterCount}
        enums={enums}
        onFiltersChange={setFilters}
        onCreate={() => setCreating(true)}
      />

      {error && (
        <div className="rounded-xl border border-destructive/30 bg-destructive/10 p-4 text-[13px] text-destructive">
          Impossible de charger les leads.
        </div>
      )}

      {isLoading && !error && (
        <div className="flex flex-col gap-2">
          {[0, 1, 2, 3, 4, 5].map((index) => (
            <div key={index} className="h-12 animate-pulse rounded-lg bg-muted" />
          ))}
        </div>
      )}

      {!isLoading && !error && leads.length === 0 && (
        <div className="rounded-xl border border-dashed border-border bg-card p-8 text-center">
          <p className="text-[14px] font-medium text-foreground">
            Aucun lead pour l’instant
          </p>
          <p className="mt-1 text-[13px] text-muted-foreground">
            Ajoutez un commerçant ou un client pour démarrer le pipeline.
          </p>
          <button
            type="button"
            onClick={() => setCreating(true)}
            className="mt-4 h-9 rounded-lg bg-primary px-3.5 text-[13px] font-medium text-primary-foreground"
          >
            Ajouter un lead
          </button>
        </div>
      )}

      {!isLoading && !error && leads.length > 0 && (
        <>
          <LeadsTable
            leads={leads}
            sortKey={sortKey}
            sortAsc={sortAsc}
            onSort={toggleSort}
            onSelect={setEditing}
          />
          <LeadsPagination
            page={page}
            totalPages={totalPages}
            total={total}
            pageSize={pageSize}
            onPageChange={setPage}
            onPageSizeChange={setPageSize}
          />
        </>
      )}

      {creating && (
        <LeadCreatePanel
          defaultType={segment}
          onClose={() => setCreating(false)}
          onCreated={() => {
            setCreating(false)
            reload()
          }}
        />
      )}

      {editing && (
        <LeadEditPanel
          lead={editing}
          onClose={() => setEditing(null)}
          onSaved={() => {
            setEditing(null)
            reload()
          }}
        />
      )}
    </div>
  )
}
