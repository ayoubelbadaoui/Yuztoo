import { MoreHorizontal } from 'lucide-react'
import { useEffect, useId, useRef, useState } from 'react'

import { Badge } from '@/components/ui/Badge'
import type { Lead, LeadStage } from '@/features/leads/domain/lead'
import {
  formatAmount,
  formatRelativeDate,
  leadStageLabels,
  leadStageOrder,
  leadTypeLabels,
  priorityLabels,
  UNASSIGNED_OWNER,
} from '@/features/leads/domain/lead'
import { pipelinePriorityDot } from '@/features/pipeline/domain/pipelineUi'

type Props = {
  lead: Lead
  isDragging?: boolean
  isOverlay?: boolean
  onPointerDown?: (event: React.PointerEvent) => void
  onClick?: () => void
  onMoveToStage?: (stage: LeadStage) => void
}

export function PipelineCard({
  lead,
  isDragging = false,
  isOverlay = false,
  onPointerDown,
  onClick,
  onMoveToStage,
}: Props) {
  const menuId = useId()
  const root = useRef<HTMLDivElement>(null)
  const [menuOpen, setMenuOpen] = useState(false)

  useEffect(() => {
    if (!menuOpen) return
    const onPointerDownDoc = (event: PointerEvent) => {
      if (!root.current?.contains(event.target as Node)) setMenuOpen(false)
    }
    document.addEventListener('pointerdown', onPointerDownDoc)
    return () => document.removeEventListener('pointerdown', onPointerDownDoc)
  }, [menuOpen])

  const initials =
    lead.owner === UNASSIGNED_OWNER
      ? '?'
      : lead.owner
          .split(' ')
          .map((part) => part[0])
          .join('')
          .slice(0, 2)

  return (
    <article
      ref={root}
      data-lead-id={isOverlay ? undefined : lead.id}
      role={isOverlay ? undefined : 'button'}
      tabIndex={isOverlay ? undefined : 0}
      aria-label={`${lead.name} — ${leadStageLabels[lead.stage]}`}
      onPointerDown={onPointerDown}
      onClick={onClick}
      onKeyDown={(event) => {
        if (event.key === 'Enter' || event.key === ' ') {
          event.preventDefault()
          onClick?.()
        }
      }}
      className={`group relative select-none rounded-lg border border-border bg-card p-3 touch-none ${
        isOverlay
          ? 'rotate-1 cursor-grabbing shadow-2xl ring-1 ring-foreground/10'
          : 'cursor-grab transition-shadow hover:border-primary/40 hover:shadow-sm'
      } ${isDragging ? 'opacity-40' : ''}`}
    >
      <div className="flex items-start gap-2">
        {lead.priority ? (
          <span
            className={`mt-1.5 size-1.5 shrink-0 rounded-full ${pipelinePriorityDot[lead.priority]}`}
            role="img"
            aria-label={priorityLabels[lead.priority]}
          />
        ) : (
          <span className="mt-1.5 size-1.5 shrink-0 rounded-full bg-transparent" />
        )}
        <div className="min-w-0 flex-1">
          <div className="flex items-start justify-between gap-2">
            <p className="text-[13px] font-medium leading-snug text-card-foreground">
              {lead.name}
            </p>
            {!isOverlay && onMoveToStage && (
              <button
                type="button"
                aria-haspopup="menu"
                aria-expanded={menuOpen}
                aria-controls={menuId}
                aria-label="Déplacer le lead"
                className="rounded-md p-0.5 text-muted-foreground opacity-0 transition-opacity hover:bg-muted hover:text-foreground group-hover:opacity-100 focus-visible:opacity-100"
                onClick={(event) => {
                  event.stopPropagation()
                  setMenuOpen((open) => !open)
                }}
                onPointerDown={(event) => event.stopPropagation()}
              >
                <MoreHorizontal className="size-4" strokeWidth={1.5} />
              </button>
            )}
          </div>

          <p className="mt-1 truncate text-[12px] text-muted-foreground">
            {lead.trade
              ? `${lead.company} · ${lead.trade}`
              : lead.instagram
                ? `${lead.company} · @${lead.instagram}`
                : lead.company}
          </p>
        </div>
      </div>

      <div className="mt-3 flex items-center justify-between gap-2">
        <Badge tone={lead.type === 'merchant' ? 'primary' : 'neutral'}>
          {leadTypeLabels[lead.type]}
        </Badge>
        <span className="text-[13px] font-medium tabular-nums text-card-foreground">
          {lead.amount > 0 ? formatAmount(lead.amount) : '—'}
        </span>
      </div>

      <div className="mt-2 flex items-center justify-between gap-2 border-t border-border pt-2">
        <div className="flex min-w-0 items-center gap-1.5">
          <span className="flex size-5 shrink-0 items-center justify-center rounded-full bg-muted text-[9px] font-semibold text-muted-foreground">
            {initials}
          </span>
          <span className="truncate text-[11px] text-muted-foreground">
            {lead.owner}
          </span>
        </div>
        <span className="shrink-0 text-[11px] text-muted-foreground">
          {formatRelativeDate(lead.updatedAt)}
        </span>
      </div>

      {menuOpen && onMoveToStage && (
        <div
          id={menuId}
          role="menu"
          className="absolute right-2 top-9 z-20 w-44 overflow-hidden rounded-lg border border-border bg-popover py-1 shadow-lg"
          onClick={(event) => event.stopPropagation()}
          onPointerDown={(event) => event.stopPropagation()}
        >
          <p className="px-2.5 py-1 text-[10px] font-semibold uppercase tracking-wide text-muted-foreground">
            Déplacer vers
          </p>
          {leadStageOrder.map((stage) => (
            <button
              key={stage}
              type="button"
              role="menuitem"
              disabled={stage === lead.stage}
              className="flex w-full px-2.5 py-1.5 text-left text-[12px] text-popover-foreground hover:bg-accent disabled:opacity-40"
              onClick={() => {
                setMenuOpen(false)
                onMoveToStage(stage)
              }}
            >
              {leadStageLabels[stage]}
            </button>
          ))}
        </div>
      )}
    </article>
  )
}
