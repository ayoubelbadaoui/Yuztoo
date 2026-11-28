import { X } from 'lucide-react'
import { useEffect } from 'react'

import { Field, controlClass } from '@/components/ui/Field'
import type {
  Lead,
  LeadSource,
  LeadStage,
  LeadType,
} from '@/features/leads/domain/lead'
import {
  leadSourceLabels,
  leadSourceOrder,
  leadStageLabels,
  leadStageOrder,
  leadTypeLabels,
  priorityLabels,
} from '@/features/leads/domain/lead'
import type { LeadFormValues } from '@/features/leads/hooks/useLeadForm'
import { useLeadForm } from '@/features/leads/hooks/useLeadForm'

const allStages: LeadStage[] = [...leadStageOrder, 'lost']

type Props = {
  lead: Lead
  onClose: () => void
  onSaved: (updated: Lead) => void
}

export function LeadEditPanel({ lead, onClose, onSaved }: Props) {
  const { values, setField, isDirty, isSaving, error, submit } = useLeadForm(
    lead,
    onSaved,
  )

  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') onClose()
    }
    window.addEventListener('keydown', onKeyDown)
    return () => window.removeEventListener('keydown', onKeyDown)
  }, [onClose])

  return (
    <div className="fixed inset-0 z-40 flex justify-end">
      <button
        type="button"
        aria-label="Fermer le panneau"
        onClick={onClose}
        className="absolute inset-0 bg-foreground/20"
      />

      <aside
        role="dialog"
        aria-modal="true"
        aria-label={`Modifier ${lead.name}`}
        className="pop-in relative flex h-full w-full max-w-sm flex-col border-l border-border bg-card shadow-2xl"
      >
        <header className="flex shrink-0 items-start justify-between gap-3 border-b border-border p-4">
          <div className="min-w-0">
            <h2 className="truncate text-[15px] font-semibold text-card-foreground">
              Modifier le lead
            </h2>
            <p className="truncate text-[12px] text-muted-foreground">
              {leadSourceLabels[lead.source]} · {lead.id.slice(0, 8)}…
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

        <form
          onSubmit={(event) => {
            event.preventDefault()
            void submit()
          }}
          className="flex min-h-0 flex-1 flex-col"
        >
          <div className="scrollbar-none flex min-h-0 flex-1 flex-col gap-3.5 overflow-y-auto p-4">
            <Field label="Nom *" htmlFor="lead-name">
              <input
                id="lead-name"
                value={values.name}
                onChange={(event) => setField('name', event.target.value)}
                className={controlClass}
                autoFocus
              />
            </Field>

            <Field label="Type" htmlFor="lead-type">
              <select
                id="lead-type"
                value={values.type}
                onChange={(event) =>
                  setField('type', event.target.value as LeadType)
                }
                className={controlClass}
              >
                {(Object.keys(leadTypeLabels) as LeadType[]).map((type) => (
                  <option key={type} value={type}>
                    {leadTypeLabels[type]}
                  </option>
                ))}
              </select>
            </Field>

            <Field label="Source" htmlFor="lead-source">
              <select
                id="lead-source"
                value={values.source}
                onChange={(event) =>
                  setField('source', event.target.value as LeadSource)
                }
                className={controlClass}
              >
                {leadSourceOrder.map((source) => (
                  <option key={source} value={source}>
                    {leadSourceLabels[source]}
                  </option>
                ))}
              </select>
            </Field>

            <Field
              label="Entreprise"
              htmlFor="lead-company"
              hint="Laissez vide pour un particulier."
            >
              <input
                id="lead-company"
                value={values.company}
                onChange={(event) => setField('company', event.target.value)}
                className={controlClass}
              />
            </Field>

            <Field label="Ville" htmlFor="lead-city">
              <input
                id="lead-city"
                value={values.city}
                onChange={(event) => setField('city', event.target.value)}
                className={controlClass}
              />
            </Field>

            <Field label="E-mail" htmlFor="lead-email">
              <input
                id="lead-email"
                type="email"
                value={values.email}
                onChange={(event) => setField('email', event.target.value)}
                className={controlClass}
              />
            </Field>

            <Field label="Téléphone" htmlFor="lead-phone">
              <input
                id="lead-phone"
                type="tel"
                value={values.phone}
                onChange={(event) => setField('phone', event.target.value)}
                className={controlClass}
              />
            </Field>

            <Field label="Instagram" htmlFor="lead-instagram" hint="Sans @.">
              <input
                id="lead-instagram"
                value={values.instagram}
                onChange={(event) => setField('instagram', event.target.value)}
                className={controlClass}
              />
            </Field>

            <Field label="Métier" htmlFor="lead-trade">
              <input
                id="lead-trade"
                value={values.trade}
                onChange={(event) => setField('trade', event.target.value)}
                className={controlClass}
              />
            </Field>

            <Field label="Priorité" htmlFor="lead-priority">
              <select
                id="lead-priority"
                value={values.priority}
                onChange={(event) =>
                  setField(
                    'priority',
                    event.target.value as LeadFormValues['priority'],
                  )
                }
                className={controlClass}
              >
                <option value="">Aucune</option>
                {([1, 2, 3, 4] as const).map((level) => (
                  <option key={level} value={String(level)}>
                    {priorityLabels[level]}
                  </option>
                ))}
              </select>
            </Field>

            <Field label="Étape" htmlFor="lead-stage">
              <select
                id="lead-stage"
                value={values.stage}
                onChange={(event) =>
                  setField('stage', event.target.value as LeadStage)
                }
                className={controlClass}
              >
                {allStages.map((stage) => (
                  <option key={stage} value={stage}>
                    {leadStageLabels[stage]}
                  </option>
                ))}
              </select>
            </Field>

            <Field label="Montant (€)" htmlFor="lead-amount">
              <input
                id="lead-amount"
                inputMode="decimal"
                value={values.amount}
                onChange={(event) => setField('amount', event.target.value)}
                placeholder="0"
                className={controlClass}
              />
            </Field>

            <Field label="Responsable" htmlFor="lead-owner">
              <input
                id="lead-owner"
                value={values.owner}
                onChange={(event) => setField('owner', event.target.value)}
                className={controlClass}
              />
            </Field>

            {error && (
              <p className="rounded-lg border border-destructive/30 bg-destructive/10 px-3 py-2 text-[12px] text-destructive">
                {error}
              </p>
            )}
          </div>

          <footer className="flex shrink-0 items-center justify-end gap-2 border-t border-border p-4">
            <button
              type="button"
              onClick={onClose}
              className="h-9 rounded-lg border border-border px-3 text-[13px] text-foreground transition-colors hover:bg-muted"
            >
              Annuler
            </button>
            <button
              type="submit"
              disabled={!isDirty || isSaving}
              className="h-9 rounded-lg bg-primary px-3.5 text-[13px] font-medium text-primary-foreground transition-opacity disabled:opacity-40"
            >
              {isSaving ? 'Enregistrement…' : 'Enregistrer'}
            </button>
          </footer>
        </form>
      </aside>
    </div>
  )
}
