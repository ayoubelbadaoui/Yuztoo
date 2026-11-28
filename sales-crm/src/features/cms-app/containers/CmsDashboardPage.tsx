import {
  ArrowRight,
  Store,
  Trash2,
  UserRound,
  Users,
} from 'lucide-react'

import type { CmsViewId } from '@/features/cms-app/domain/cms'
import {
  cmsAccountKindHints,
  cmsAccountKindLabels,
} from '@/features/cms-app/domain/cms'
import { useCmsDashboard } from '@/features/cms-app/hooks/useCmsDashboard'

function Kpi({
  label,
  value,
  hint,
  icon: Icon,
}: {
  label: string
  value: number | null
  hint: string
  icon: typeof Store
}) {
  return (
    <article className="rounded-xl border border-border bg-card p-4">
      <div className="flex items-start justify-between gap-2">
        <p className="text-[11px] font-semibold uppercase tracking-wide text-muted-foreground">
          {label}
        </p>
        <span className="flex size-8 items-center justify-center rounded-lg bg-primary/10 text-primary">
          <Icon className="size-4" strokeWidth={1.5} />
        </span>
      </div>
      <p className="mt-3 text-2xl font-semibold tabular-nums text-card-foreground">
        {value === null ? '—' : new Intl.NumberFormat('fr-FR').format(value)}
      </p>
      <p className="mt-1 text-[12px] text-muted-foreground">{hint}</p>
    </article>
  )
}

type Props = {
  onOpenView: (id: Extract<CmsViewId, 'stores' | 'clients'>) => void
}

export function CmsDashboardPage({ onOpenView }: Props) {
  const { overview, isLoading, error } = useCmsDashboard()

  return (
    <div className="flex flex-col gap-6">
      <header className="flex flex-col gap-1">
        <h1 className="text-xl font-semibold tracking-tight text-foreground">
          Tableau de bord
        </h1>
        <p className="text-[13px] text-muted-foreground">
          Données produit Firebase (live) — commerçants et clients sont des
          comptes séparés.
        </p>
      </header>

      {error && (
        <p className="rounded-xl border border-destructive/30 bg-destructive/10 px-4 py-3 text-[13px] text-destructive">
          {error}
        </p>
      )}

      {isLoading ? (
        <div className="grid gap-4 lg:grid-cols-2">
          {[0, 1].map((i) => (
            <div key={i} className="h-56 animate-pulse rounded-xl bg-muted" />
          ))}
        </div>
      ) : (
        <div className="grid gap-4 lg:grid-cols-2">
          <section className="flex flex-col gap-3 rounded-xl border border-border bg-card p-4">
            <div className="flex flex-wrap items-start justify-between gap-2">
              <div>
                <p className="text-[11px] font-semibold uppercase tracking-wide text-primary">
                  {cmsAccountKindLabels.merchant}
                </p>
                <h2 className="text-[15px] font-semibold text-card-foreground">
                  Boutiques
                </h2>
                <p className="mt-0.5 text-[12px] text-muted-foreground">
                  {cmsAccountKindHints.merchant}
                </p>
              </div>
              <button
                type="button"
                onClick={() => onOpenView('stores')}
                className="inline-flex h-8 items-center gap-1 rounded-lg border border-border px-2.5 text-[12px] font-medium text-foreground hover:bg-muted"
              >
                Voir la liste
                <ArrowRight className="size-3.5" />
              </button>
            </div>
            <div className="grid gap-3 sm:grid-cols-3">
              <Kpi
                label="Total"
                value={overview?.merchantsTotal ?? null}
                hint="Hors soft delete"
                icon={Store}
              />
              <Kpi
                label="Publiées"
                value={overview?.merchantsPublished ?? null}
                hint="Vitrines en ligne"
                icon={Store}
              />
              <Kpi
                label="Supprimées"
                value={overview?.merchantsDeleted ?? null}
                hint="Soft delete"
                icon={Trash2}
              />
            </div>
          </section>

          <section className="flex flex-col gap-3 rounded-xl border border-border bg-card p-4">
            <div className="flex flex-wrap items-start justify-between gap-2">
              <div>
                <p className="text-[11px] font-semibold uppercase tracking-wide text-sky-600 dark:text-sky-400">
                  {cmsAccountKindLabels.client}
                </p>
                <h2 className="text-[15px] font-semibold text-card-foreground">
                  Comptes clients
                </h2>
                <p className="mt-0.5 text-[12px] text-muted-foreground">
                  {cmsAccountKindHints.client}
                </p>
              </div>
              <button
                type="button"
                onClick={() => onOpenView('clients')}
                className="inline-flex h-8 items-center gap-1 rounded-lg border border-border px-2.5 text-[12px] font-medium text-foreground hover:bg-muted"
              >
                Voir la liste
                <ArrowRight className="size-3.5" />
              </button>
            </div>
            <div className="grid gap-3 sm:grid-cols-3">
              <Kpi
                label="Total"
                value={overview?.clientsTotal ?? null}
                hint="Actifs ou bloqués"
                icon={Users}
              />
              <Kpi
                label="Bloqués"
                value={overview?.clientsBlocked ?? null}
                hint="Accès produit coupé"
                icon={UserRound}
              />
              <Kpi
                label="Supprimés"
                value={overview?.clientsDeleted ?? null}
                hint="Soft delete"
                icon={Trash2}
              />
            </div>
          </section>
        </div>
      )}

      <p className="rounded-xl border border-dashed border-border bg-muted/30 px-4 py-3 text-[12px] text-muted-foreground">
        Lecture live via Edge <span className="font-mono">cms-catalog</span>.
        Édition / statut : phase writes encore à brancher (doc CMS-APP). Le
        pipeline commercial (leads) reste dans Sales CRM.
      </p>
    </div>
  )
}
