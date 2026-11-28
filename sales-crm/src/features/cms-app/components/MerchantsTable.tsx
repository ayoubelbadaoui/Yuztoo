import { MerchantStatusBadge } from '@/features/cms-app/components/CmsStatusBadge'
import { computeMerchantReadiness } from '@/features/cms-app/domain/merchantReadiness'
import type { CmsMerchant } from '@/features/cms-app/domain/cms'

function formatDate(iso: string): string {
  return new Intl.DateTimeFormat('fr-FR', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
  }).format(new Date(iso))
}

type Props = {
  merchants: CmsMerchant[]
  onOpen: (merchant: CmsMerchant) => void
  onPublish: (merchant: CmsMerchant) => void
  onUnpublish: (merchant: CmsMerchant) => void
  busyId: string | null
}

export function MerchantsTable({
  merchants,
  onOpen,
  onPublish,
  onUnpublish,
  busyId,
}: Props) {
  if (merchants.length === 0) {
    return (
      <div className="rounded-xl border border-dashed border-border bg-card p-10 text-center">
        <p className="text-[14px] font-medium text-foreground">
          Aucune boutique trouvée
        </p>
        <p className="mt-1 text-[13px] text-muted-foreground">
          Essayez un préfixe de nom, un e-mail exact, ou l’ID boutique.
        </p>
      </div>
    )
  }

  return (
    <div className="overflow-x-auto rounded-xl border border-border bg-card">
      <table className="w-full min-w-[860px] border-collapse">
        <thead>
          <tr className="border-b border-border bg-muted/40">
            {[
              'Boutique',
              'Ville',
              'Profil',
              'Statut',
              'Modifiée',
              'Actions',
            ].map((label) => (
              <th
                key={label}
                className="px-4 py-2.5 text-left text-[11px] font-semibold uppercase tracking-wide text-muted-foreground"
              >
                {label}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {merchants.map((merchant) => {
            const busy = busyId === merchant.id
            const ready = computeMerchantReadiness(merchant)
            return (
              <tr
                key={merchant.id}
                className="border-b border-border last:border-0 transition-colors hover:bg-muted/40"
              >
                <td className="px-4 py-3">
                  <div className="flex items-center gap-2.5">
                    {merchant.logoUrl ? (
                      <img
                        src={merchant.logoUrl}
                        alt=""
                        className="size-8 shrink-0 rounded-lg object-cover"
                      />
                    ) : (
                      <span className="flex size-8 shrink-0 items-center justify-center rounded-lg bg-muted text-[11px] font-semibold text-muted-foreground">
                        {(merchant.displayName[0] ?? '?').toUpperCase()}
                      </span>
                    )}
                    <div className="min-w-0">
                      <p className="text-[13px] font-medium text-card-foreground">
                        {merchant.displayName}
                      </p>
                      <p className="mt-0.5 font-mono text-[11px] text-muted-foreground">
                        {merchant.id}
                      </p>
                    </div>
                  </div>
                </td>
                <td className="px-4 py-3 text-[13px] text-card-foreground">
                  {merchant.city || '—'}
                </td>
                <td className="px-4 py-3">
                  {ready.missingRequired.length > 0 ? (
                    <span className="rounded-md bg-destructive/15 px-1.5 py-0.5 text-[11px] font-semibold text-destructive">
                      Incomplet
                    </span>
                  ) : ready.gaps.length > 0 ? (
                    <span className="rounded-md bg-amber-500/15 px-1.5 py-0.5 text-[11px] font-semibold text-amber-800 dark:text-amber-300">
                      À compléter
                    </span>
                  ) : (
                    <span className="rounded-md bg-emerald-500/15 px-1.5 py-0.5 text-[11px] font-semibold text-emerald-700 dark:text-emerald-400">
                      Complet
                    </span>
                  )}
                  <p className="mt-1 text-[11px] text-muted-foreground">
                    {merchant.email ?? '—'}
                  </p>
                </td>
                <td className="px-4 py-3">
                  <MerchantStatusBadge status={merchant.status} />
                </td>
                <td className="px-4 py-3 text-[12px] tabular-nums text-muted-foreground">
                  {formatDate(merchant.updatedAt)}
                </td>
                <td className="px-4 py-3">
                  <div className="flex flex-wrap gap-1.5">
                    <button
                      type="button"
                      disabled={busy}
                      onClick={() => onOpen(merchant)}
                      className="rounded-md border border-border px-2 py-1 text-[11px] font-medium hover:bg-muted disabled:opacity-40"
                    >
                      Fiche
                    </button>
                    {merchant.status !== 'published' &&
                      merchant.status !== 'deleted' && (
                        <button
                          type="button"
                          disabled={busy}
                          onClick={() => onPublish(merchant)}
                          className="rounded-md border border-border px-2 py-1 text-[11px] font-medium text-primary hover:bg-primary/10 disabled:opacity-40"
                        >
                          Publier
                        </button>
                      )}
                    {merchant.status === 'published' && (
                      <button
                        type="button"
                        disabled={busy}
                        onClick={() => onUnpublish(merchant)}
                        className="rounded-md border border-border px-2 py-1 text-[11px] font-medium text-destructive hover:bg-destructive/10 disabled:opacity-40"
                      >
                        Hors ligne
                      </button>
                    )}
                  </div>
                </td>
              </tr>
            )
          })}
        </tbody>
      </table>
    </div>
  )
}
