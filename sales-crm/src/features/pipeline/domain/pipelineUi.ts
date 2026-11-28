import type { LeadStage } from '@/features/leads/domain/lead'

/** Column accent dots — 21st kanban pattern for stage scanning. */
export const pipelineStageAccent: Record<LeadStage, string> = {
  new: 'bg-muted-foreground/50',
  contacted: 'bg-sky-500',
  qualified: 'bg-violet-500',
  negotiation: 'bg-amber-500',
  won: 'bg-emerald-500',
  lost: 'bg-rose-500',
}

export const pipelinePriorityDot: Record<1 | 2 | 3 | 4, string> = {
  1: 'bg-rose-500',
  2: 'bg-amber-500',
  3: 'bg-sky-500',
  4: 'bg-muted-foreground/40',
}
