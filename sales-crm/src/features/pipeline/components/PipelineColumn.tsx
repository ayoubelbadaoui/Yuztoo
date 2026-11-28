import { Fragment } from 'react'

import type { Lead, LeadStage } from '@/features/leads/domain/lead'
import { formatAmount, leadStageLabels } from '@/features/leads/domain/lead'
import { PipelineCard } from '@/features/pipeline/components/PipelineCard'
import { pipelineStageAccent } from '@/features/pipeline/domain/pipelineUi'
import type { DragState } from '@/features/pipeline/hooks/useKanbanDrag'

type Props = {
  stage: LeadStage
  leads: Lead[]
  totalCount: number
  totalAmount: number
  drag: DragState | null
  onCardPointerDown: (event: React.PointerEvent, lead: Lead) => void
  onCardClick: (lead: Lead) => void
  onMoveToStage: (lead: Lead, stage: LeadStage) => void
  registerColumn: (stage: LeadStage, element: HTMLElement | null) => void
}

export function PipelineColumn({
  stage,
  leads,
  totalCount,
  totalAmount,
  drag,
  onCardPointerDown,
  onCardClick,
  onMoveToStage,
  registerColumn,
}: Props) {
  const isTarget = drag?.target?.stage === stage
  const visible = leads.filter((lead) => lead.id !== drag?.lead.id)
  const placeholderAt = isTarget ? (drag?.target?.index ?? 0) : -1
  const truncated = totalCount > leads.length

  const placeholder = (
    <li
      aria-hidden
      className="rounded-lg border border-dashed border-primary/50 bg-primary/5"
      style={{ height: drag?.height ?? 96 }}
    />
  )

  return (
    <section className="flex h-full w-[min(100%,18rem)] shrink-0 flex-col sm:w-72">
      <header className="flex shrink-0 flex-col gap-1.5 px-0.5 pb-2">
        <div className="flex items-center gap-2">
          <span
            className={`size-2 shrink-0 rounded-full ${pipelineStageAccent[stage]}`}
            aria-hidden
          />
          <h2 className="text-[11px] font-semibold uppercase tracking-wider text-muted-foreground">
            {leadStageLabels[stage]}
          </h2>
          <span className="ml-auto flex h-5 min-w-5 items-center justify-center rounded-md border border-border px-1.5 text-[11px] font-semibold tabular-nums text-muted-foreground">
            {totalCount}
          </span>
        </div>
        <div className={`h-px w-full ${pipelineStageAccent[stage]} opacity-50`} />
        <p className="text-[11px] tabular-nums text-muted-foreground">
          {totalAmount > 0 ? formatAmount(totalAmount) : '—'}
        </p>
      </header>

      <ul
        ref={(element) => registerColumn(stage, element)}
        className={`scrollbar-none flex min-h-0 flex-1 flex-col gap-2 overflow-y-auto rounded-xl border p-2 transition-colors ${
          isTarget
            ? 'border-primary/40 bg-primary/5'
            : 'border-border bg-muted/40'
        }`}
      >
        {visible.map((lead, index) => (
          <Fragment key={lead.id}>
            {placeholderAt === index && placeholder}
            <li>
              <PipelineCard
                lead={lead}
                onPointerDown={(event) => onCardPointerDown(event, lead)}
                onClick={() => onCardClick(lead)}
                onMoveToStage={(next) => onMoveToStage(lead, next)}
              />
            </li>
          </Fragment>
        ))}
        {placeholderAt >= visible.length && placeholder}

        {visible.length === 0 && placeholderAt < 0 && (
          <li className="flex flex-1 items-center justify-center rounded-lg border border-dashed border-border py-8 text-[12px] text-muted-foreground">
            Déposer ici
          </li>
        )}

        {truncated && (
          <li className="py-2 text-center text-[11px] text-muted-foreground">
            +{totalCount - leads.length} autres · liste dans Leads
          </li>
        )}
      </ul>
    </section>
  )
}
