import {
  clientProfileGapLabels,
  computeClientReadiness,
  type ClientProfileSnapshot,
} from '@/features/cms-app/domain/clientReadiness'

type Props = {
  snap: ClientProfileSnapshot
}

const healthStyles = {
  ok: 'border-emerald-500/30 bg-emerald-500/10 text-emerald-800 dark:text-emerald-300',
  warn: 'border-amber-500/30 bg-amber-500/10 text-amber-900 dark:text-amber-200',
  bad: 'border-destructive/30 bg-destructive/10 text-destructive',
} as const

const healthTitles = {
  ok: 'Profil OK pour le mode client',
  warn: 'Profil utilisable — champs optionnels manquants',
  bad: 'Profil incomplet — bloqué pour le home client',
} as const

export function ClientReadinessCard({ snap }: Props) {
  const ready = computeClientReadiness(snap)

  return (
    <div
      className={`rounded-xl border px-3.5 py-3 text-[12px] ${healthStyles[ready.health]}`}
    >
      <p className="text-[13px] font-semibold">{healthTitles[ready.health]}</p>
      <ul className="mt-2 space-y-1 text-[12px] opacity-90">
        <li>
          Rôles :{' '}
          {[
            snap.hasClientRole ? 'client' : null,
            snap.hasMerchantRole ? 'commerçant' : null,
          ]
            .filter(Boolean)
            .join(' + ') || 'aucun'}
          {ready.dualProfile ? ' · double profil' : ''}
        </li>
        <li>
          Onboarding client :{' '}
          {ready.onboardingClientDone ? 'terminé' : 'pas terminé'}
          {snap.hasMerchantRole
            ? ` · boutique : ${ready.onboardingMerchantDone ? 'terminé' : 'pas terminé'}`
            : ''}
        </li>
      </ul>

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
                {clientProfileGapLabels[gap]}
                {required ? ' · requis' : ' · optionnel'}
              </span>
            )
          })}
        </div>
      ) : (
        <p className="mt-2 text-[11px] opacity-80">
          Tous les champs demandés dans l’app sont renseignés.
        </p>
      )}
    </div>
  )
}
