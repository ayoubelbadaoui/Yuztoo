import { useCallback, useMemo, useState } from 'react'

import { LeadCreatePanel } from '@/features/leads/components/LeadCreatePanel'
import { LeadEditPanel } from '@/features/leads/components/LeadEditPanel'
import type { Lead, LeadStage } from '@/features/leads/domain/lead'
import { formatAmount, leadStageOrder } from '@/features/leads/domain/lead'
import { PipelineCard } from '@/features/pipeline/components/PipelineCard'
import { PipelineColumn } from '@/features/pipeline/components/PipelineColumn'
import type { PipelineSegment } from '@/features/pipeline/components/PipelineToolbar'
import { PipelineToolbar } from '@/features/pipeline/components/PipelineToolbar'
import type { DropTarget } from '@/features/pipeline/hooks/useKanbanDrag'
import { useKanbanDrag } from '@/features/pipeline/hooks/useKanbanDrag'
import { usePipelineBoard } from '@/features/pipeline/hooks/usePipelineBoard'

function matchesSearch(lead: Lead, query: string): boolean {
  if (!query) return true
  const haystack = [
    lead.name,
    lead.company,
    lead.trade ?? '',
    lead.owner,
    lead.city,
    lead.instagram ?? '',
  ]
    .join(' ')
    .toLowerCase()
  return haystack.includes(query)
}

export function PipelinePage() {
  const { board, error, isLoading, moveLead, reload } = usePipelineBoard()
  const [editing, setEditing] = useState<Lead | null>(null)
  const [creating, setCreating] = useState(false)
  const [segment, setSegment] = useState<PipelineSegment>('all')
  const [search, setSearch] = useState('')

  const onDrop = useCallback(
    (lead: Lead, target: DropTarget) => {
      void moveLead(lead, target.stage, target.index)
    },
    [moveLead],
  )

  const { drag, startDrag, registerColumn, wasDragged } = useKanbanDrag({
    onDrop,
  })

  const onCardClick = useCallback(
    (lead: Lead) => {
      if (wasDragged()) return
      setEditing(lead)
    },
    [wasDragged],
  )

  const onMoveToStage = useCallback(
    (lead: Lead, stage: LeadStage) => {
      if (lead.stage === stage) return
      void moveLead(lead, stage, 0)
    },
    [moveLead],
  )

  const query = search.trim().toLowerCase()

  const visibleColumns = useMemo(() => {
    if (!board) return null
    const next = {} as Record<LeadStage, Lead[]>
    for (const stage of [...leadStageOrder, 'lost' as LeadStage]) {
      next[stage] = board.columns[stage].filter((lead) => {
        if (segment !== 'all' && lead.type !== segment) return false
        return matchesSearch(lead, query)
      })
    }
    return next
  }, [board, query, segment])

  if (isLoading) {
    return (
      <div className="flex h-[calc(100dvh-8.5rem)] flex-col gap-4">
        <div className="h-10 w-64 animate-pulse rounded-lg bg-muted" />
        <div className="flex min-h-0 flex-1 gap-4">
          {leadStageOrder.map((stage) => (
            <div
              key={stage}
              className="h-full w-72 animate-pulse rounded-xl bg-muted"
            />
          ))}
        </div>
      </div>
    )
  }

  if (error || !board || !visibleColumns) {
    return (
      <div className="rounded-xl border border-destructive/30 bg-destructive/10 p-4 text-[13px] text-destructive">
        Impossible de charger le pipeline.
      </div>
    )
  }

  const openAmount = leadStageOrder
    .filter((stage) => stage !== 'won')
    .reduce((total, stage) => total + board.stats[stage].amount, 0)
  const wonAmount = board.stats.won.amount
  const dealCount = leadStageOrder.reduce(
    (total, stage) => total + visibleColumns[stage].length,
    0,
  )

  return (
    <div className="flex h-[calc(100dvh-8.5rem)] min-h-[28rem] min-w-0 flex-col gap-4">
      <header className="flex shrink-0 flex-col gap-3">
        <div className="flex flex-col gap-1">
          <h1 className="text-xl font-semibold tracking-tight text-foreground">
            Pipeline
          </h1>
          <p className="text-[13px] text-muted-foreground">
            Glissez une carte ou utilisez le menu · clic pour éditer.
          </p>
        </div>
        <PipelineToolbar
          segment={segment}
          onSegmentChange={setSegment}
          search={search}
          onSearchChange={setSearch}
          onCreate={() => setCreating(true)}
          dealCount={dealCount}
          openAmountLabel={formatAmount(openAmount)}
          wonAmountLabel={formatAmount(wonAmount)}
        />
      </header>

      <div className="scrollbar-none flex min-h-0 min-w-0 flex-1 gap-4 overflow-x-auto overflow-y-hidden pb-1">
        {leadStageOrder.map((stage) => (
          <PipelineColumn
            key={stage}
            stage={stage}
            leads={visibleColumns[stage]}
            totalCount={
              segment === 'all' && !query
                ? board.stats[stage].count
                : visibleColumns[stage].length
            }
            totalAmount={
              segment === 'all' && !query
                ? board.stats[stage].amount
                : visibleColumns[stage].reduce(
                    (sum, lead) => sum + lead.amount,
                    0,
                  )
            }
            drag={drag}
            onCardPointerDown={startDrag}
            onCardClick={onCardClick}
            onMoveToStage={onMoveToStage}
            registerColumn={registerColumn}
          />
        ))}
      </div>

      {drag && (
        <div
          className="pointer-events-none fixed z-50"
          style={{
            left: drag.pointerX - drag.offsetX,
            top: drag.pointerY - drag.offsetY,
            width: drag.width,
          }}
        >
          <PipelineCard lead={drag.lead} isOverlay />
        </div>
      )}

      {editing && (
        <LeadEditPanel
          lead={editing}
          onClose={() => setEditing(null)}
          onSaved={() => {
            setEditing(null)
            void reload()
          }}
        />
      )}

      {creating && (
        <LeadCreatePanel
          defaultType="all"
          onClose={() => setCreating(false)}
          onCreated={() => {
            setCreating(false)
            void reload()
          }}
        />
      )}
    </div>
  )
}
