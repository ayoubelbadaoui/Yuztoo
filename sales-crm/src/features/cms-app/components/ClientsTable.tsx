import { Badge } from '@/components/ui/Badge'
import { ClientStatusBadge } from '@/features/cms-app/components/CmsStatusBadge'
import {
  computeClientGaps,
  clientRequiredGaps,
} from '@/features/cms-app/domain/clientReadiness'
import type { CmsClient } from '@/features/cms-app/domain/cms'

function formatDate(iso: string): string {
  return new Intl.DateTimeFormat('fr-FR', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
  }).format(new Date(iso))
}

type Props = {
  clients: CmsClient[]
  onOpen: (client: CmsClient) => void
  onBlock: (client: CmsClient) => void
  onUnblock: (client: CmsClient) => void
  busyId: string | null
}

export function ClientsTable({
  clients,
  onOpen,
  onBlock,
  onUnblock,
  busyId,
}: Props) {
  if (clients.length === 0) {
    return (
      <div className="rounded-xl border border-dashed border-border bg-card p-10 text-center">
        <p className="text-[14px] font-medium text-foreground">
          Aucun client trouvé
        </p>
        <p className="mt-1 text-[13px] text-muted-foreground">
          Affinez le statut, ou cherchez un e-mail / téléphone / UID exact.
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
              'Client',
              'Contact',
              'Profil',
              'Statut',
              'Inscrit',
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
          {clients.map((client) => {
            const busy = busyId === client.id
            const gaps = computeClientGaps(client)
            const missingRequired = gaps.filter((g) =>
              (clientRequiredGaps as readonly string[]).includes(g),
            )
            const dual = client.hasClientRole && client.hasMerchantRole
            return (
              <tr
                key={client.id}
                className="border-b border-border last:border-0 transition-colors hover:bg-muted/40"
              >
                <td className="px-4 py-3">
                  <div className="flex items-center gap-2.5">
                    {client.photoUrl ? (
                      <img
                        src={client.photoUrl}
                        alt=""
                        className="size-8 shrink-0 rounded-full object-cover"
                      />
                    ) : (
                      <span className="flex size-8 shrink-0 items-center justify-center rounded-full bg-muted text-[11px] font-semibold text-muted-foreground">
                        {(client.firstName?.[0] ?? client.displayName[0] ?? '?').toUpperCase()}
                      </span>
                    )}
                    <div className="min-w-0">
                      <div className="flex flex-wrap items-center gap-1.5">
                        <p className="text-[13px] font-medium text-card-foreground">
                          {client.displayName}
                        </p>
                        {dual && (
                          <Badge tone="warning">Double profil</Badge>
                        )}
                        {client.hasMerchantRole && !dual && (
                          <Badge tone="neutral">Commerçant</Badge>
                        )}
                      </div>
                      <p className="mt-0.5 font-mono text-[11px] text-muted-foreground">
                        {client.id}
                      </p>
                    </div>
                  </div>
                </td>
                <td className="px-4 py-3 text-[12px] text-muted-foreground">
                  <p>{client.email ?? '—'}</p>
                  <p>{client.phone ?? '—'}</p>
                </td>
                <td className="px-4 py-3">
                  {missingRequired.length > 0 ? (
                    <span className="rounded-md bg-destructive/15 px-1.5 py-0.5 text-[11px] font-semibold text-destructive">
                      Incomplet
                    </span>
                  ) : gaps.length > 0 ? (
                    <span className="rounded-md bg-amber-500/15 px-1.5 py-0.5 text-[11px] font-semibold text-amber-800 dark:text-amber-300">
                      Optionnels manquants
                    </span>
                  ) : (
                    <span className="rounded-md bg-emerald-500/15 px-1.5 py-0.5 text-[11px] font-semibold text-emerald-700 dark:text-emerald-400">
                      Complet
                    </span>
                  )}
                  <p className="mt-1 text-[11px] text-muted-foreground">
                    {client.city || 'Sans ville'}
                  </p>
                </td>
                <td className="px-4 py-3">
                  <ClientStatusBadge status={client.status} />
                </td>
                <td className="px-4 py-3 text-[12px] tabular-nums text-muted-foreground">
                  {formatDate(client.createdAt)}
                </td>
                <td className="px-4 py-3">
                  <div className="flex flex-wrap gap-1.5">
                    <button
                      type="button"
                      disabled={busy}
                      onClick={() => onOpen(client)}
                      className="rounded-md border border-border px-2 py-1 text-[11px] font-medium text-foreground transition-colors hover:bg-muted disabled:opacity-40"
                    >
                      Fiche
                    </button>
                    {client.status === 'active' && (
                      <button
                        type="button"
                        disabled={busy}
                        onClick={() => onBlock(client)}
                        className="rounded-md border border-border px-2 py-1 text-[11px] font-medium text-destructive transition-colors hover:bg-destructive/10 disabled:opacity-40"
                      >
                        Bloquer
                      </button>
                    )}
                    {client.status === 'blocked' && (
                      <button
                        type="button"
                        disabled={busy}
                        onClick={() => onUnblock(client)}
                        className="rounded-md border border-border px-2 py-1 text-[11px] font-medium text-primary transition-colors hover:bg-primary/10 disabled:opacity-40"
                      >
                        Débloquer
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
