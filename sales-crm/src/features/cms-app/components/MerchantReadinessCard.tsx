import {
  computeMerchantReadiness,
  merchantProfileGapLabels,
} from '@/features/cms-app/domain/merchantReadiness'
import type { CmsMerchant } from '@/features/cms-app/domain/cms'

type Props = { merchant: CmsMerchant }

const healthStyles = {
  ok: 'border-emerald-500/30 bg-emerald-500/10 text-emerald-800 dark:text-emerald-300',
  warn: 'border-amber-500/30 bg-amber-500/10 text-amber-900 dark:text-amber-200',
  bad: 'border-destructive/30 bg-destructive/10 text-destructive',
} as const

const healthTitles = {
  ok: 'Boutique prête pour Découvrir',
  warn: 'Boutique utilisable — champs support manquants',
  bad: 'Boutique incomplète — nom / ville requis',
} as const

export function MerchantReadinessCard({ merchant }: Props) {
  const ready = computeMerchantReadiness(merchant)
  return (
    <div
      className={`rounded-xl border px-3.5 py-3 text-[12px] ${healthStyles[ready.health]}`}
    >
      <p className="text-[13px] font-semibold">{healthTitles[ready.health]}</p>
      {ready.gaps.length > 0 ? (
        <div className="mt-2.5 flex flex-wrap gap-1.5">
          {ready.gaps.map((gap) => {
            const required = ready.missingRequired.includes(gap)
            return (
              <span
                key={gap}
                className={`rounded-md px-1.5 py-0.5 text-[11px] font-medium ${
                  required
                    ? 'bg-destructive/20 text-destructive'
                    : 'bg-background/60 text-foreground'
                }`}
              >
                {merchantProfileGapLabels[gap]}
                {required ? ' · requis' : ''}
              </span>
            )
          })}
        </div>
      ) : (
        <p className="mt-2 text-[11px] opacity-80">
          Nom, ville, contact, logo et statut en ligne OK.
        </p>
      )}
    </div>
  )
}
