import { X } from 'lucide-react'
import { useEffect } from 'react'

import { Field, controlClass } from '@/components/ui/Field'
import type { Lead, LeadStage, LeadType } from '@/features/leads/domain/lead'
import {
  leadSourceLabels,
  leadSourceOrder,
  leadStageLabels,
  leadStageOrder,
  leadTypeLabels,
  priorityLabels,
} from '@/features/leads/domain/lead'
import type { LeadCreateValues } from '@/features/leads/hooks/useLeadCreateForm'
import { useLeadCreateForm } from '@/features/leads/hooks/useLeadCreateForm'

const allStages: LeadStage[] = [...leadStageOrder, 'lost']

type Props = {
  defaultType: LeadType | 'all'
  onClose: () => void
  onCreated: (lead: Lead) => void
}

export function LeadCreatePanel({ defaultType, onClose, onCreated }: Props) {
  const { values, setField, isSaving, error, submit } = useLeadCreateForm(
    defaultType === 'client' ? 'client' : 'merchant',
    onCreated,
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
        aria-label="Nouveau lead"
        className="pop-in relative flex h-full w-full max-w-sm flex-col border-l border-border bg-card shadow-2xl"
      >
        <header className="flex shrink-0 items-start justify-between gap-3 border-b border-border p-4">
          <div>
            <h2 className="text-[15px] font-semibold text-card-foreground">
              Nouveau lead
            </h2>
            <p className="text-[12px] text-muted-foreground">
              Commerçant ou client · enregistrement immédiat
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
            <Field label="Nom *" htmlFor="new-lead-name">
              <input
                id="new-lead-name"
                value={values.name}
                onChange={(event) => setField('name', event.target.value)}
                className={controlClass}
                autoFocus
                required
              />
            </Field>

            <Field label="Type *" htmlFor="new-lead-type">
              <select
                id="new-lead-type"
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

            <Field
              label="Source *"
              htmlFor="new-lead-source"
              hint="Obligatoire — d’où vient ce lead."
            >
              <select
                id="new-lead-source"
                value={values.source}
                required
                onChange={(event) =>
                  setField(
                    'source',
                    event.target.value as LeadCreateValues['source'],
                  )
                }
                className={controlClass}
              >
                <option value="" disabled>
                  Choisir une source…
                </option>
                {leadSourceOrder.map((source) => (
                  <option key={source} value={source}>
                    {leadSourceLabels[source]}
                  </option>
                ))}
              </select>
            </Field>

            <Field
              label="Entreprise"
              htmlFor="new-lead-company"
              hint="Optionnel — laissez vide pour un particulier."
            >
              <input
                id="new-lead-company"
                value={values.company}
                onChange={(event) => setField('company', event.target.value)}
                className={controlClass}
              />
            </Field>

            <Field label="Ville" htmlFor="new-lead-city">
              <input
                id="new-lead-city"
                value={values.city}
                onChange={(event) => setField('city', event.target.value)}
                className={controlClass}
              />
            </Field>

            <Field label="E-mail" htmlFor="new-lead-email">
              <input
                id="new-lead-email"
                type="email"
                value={values.email}
                onChange={(event) => setField('email', event.target.value)}
                className={controlClass}
              />
            </Field>

            <Field label="Téléphone" htmlFor="new-lead-phone">
              <input
                id="new-lead-phone"
                type="tel"
                value={values.phone}
                onChange={(event) => setField('phone', event.target.value)}
                className={controlClass}
              />
            </Field>

            <Field
              label="Instagram"
              htmlFor="new-lead-instagram"
              hint="Sans @."
            >
              <input
                id="new-lead-instagram"
                value={values.instagram}
                onChange={(event) => setField('instagram', event.target.value)}
                placeholder="compte"
                className={controlClass}
              />
            </Field>

            <Field label="Métier" htmlFor="new-lead-trade">
              <input
                id="new-lead-trade"
                value={values.trade}
                onChange={(event) => setField('trade', event.target.value)}
                className={controlClass}
              />
            </Field>

            <Field label="Priorité" htmlFor="new-lead-priority">
              <select
                id="new-lead-priority"
                value={values.priority}
                onChange={(event) =>
                  setField(
                    'priority',
                    event.target.value as LeadCreateValues['priority'],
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

            <Field label="Étape" htmlFor="new-lead-stage">
              <select
                id="new-lead-stage"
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

            <Field label="Montant (€)" htmlFor="new-lead-amount">
              <input
                id="new-lead-amount"
                inputMode="decimal"
                value={values.amount}
                onChange={(event) => setField('amount', event.target.value)}
                placeholder="0"
                className={controlClass}
              />
            </Field>

            <Field
              label="Responsable"
              htmlFor="new-lead-owner"
              hint="Optionnel — vous par défaut, ou un nom libre."
            >
              <input
                id="new-lead-owner"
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
              disabled={
                isSaving || values.name.trim() === '' || values.source === ''
              }
              className="h-9 rounded-lg bg-primary px-3.5 text-[13px] font-medium text-primary-foreground transition-opacity disabled:opacity-40"
            >
              {isSaving ? 'Création…' : 'Créer le lead'}
            </button>
          </footer>
        </form>
      </aside>
    </div>
  )
}
