import { useState } from 'react'

import { ClientsTable } from '@/features/cms-app/components/ClientsTable'
import { ClientsToolbar } from '@/features/cms-app/components/ClientsToolbar'
import { ClientSupportPanel } from '@/features/cms-app/components/ClientSupportPanel'
import { CmsPagination } from '@/features/cms-app/components/CmsPagination'
import { CmsToast } from '@/features/cms-app/components/CmsToast'
import type { CmsClient, CmsClientDetail } from '@/features/cms-app/domain/cms'
import type { ClientPatch } from '@/features/cms-app/services/clientService'
import { useClientsTable } from '@/features/cms-app/hooks/useClientsTable'

export function ClientsPage() {
  const table = useClientsTable()
  const [detail, setDetail] = useState<CmsClientDetail | null>(null)
  const [detailLoading, setDetailLoading] = useState(false)
  const [busyId, setBusyId] = useState<string | null>(null)
  const [actionError, setActionError] = useState<string | null>(null)
  const [toast, setToast] = useState<string | null>(null)

  const openFiche = async (client: CmsClient) => {
    setDetailLoading(true)
    setActionError(null)
    const { detail: loaded, error } = await table.loadDetail(client.id)
    setDetailLoading(false)
    if (error || !loaded) {
      setActionError(error ?? 'Impossible d’ouvrir la fiche')
      return
    }
    setDetail(loaded)
  }

  const runStatus = async (client: CmsClient, next: 'active' | 'blocked') => {
    if (next === 'blocked') {
      const ok = window.confirm(
        `Bloquer ${client.displayName} ?\nLe compte Auth sera désactivé — plus de connexion app.`,
      )
      if (!ok) return
    }
    setBusyId(client.id)
    setActionError(null)
    const message = await table.changeStatus(client.id, next)
    if (message) setActionError(message)
    else
      setToast(
        next === 'blocked' ? 'Compte bloqué' : 'Compte débloqué',
      )
    setBusyId(null)
  }

  const saveDetail = async (id: string, patch: ClientPatch) => {
    const message = await table.save(id, patch)
    if (!message) setToast('Client enregistré')
    return message
  }

  return (
    <div className="flex min-w-0 flex-col gap-4">
      <header className="flex flex-col gap-1">
        <p className="text-[11px] font-semibold uppercase tracking-wide text-sky-600 dark:text-sky-400">
          Support technique
        </p>
        <h1 className="text-xl font-semibold tracking-tight text-foreground">
          Comptes clients
        </h1>
        <p className="text-[13px] text-muted-foreground">
          {`${table.total} compte${table.total > 1 ? 's' : ''}`}
          {' · champs app + double profil'}
          {' · détection de complétude'}
          {` · ${table.pageSize} / page`}
        </p>
      </header>

      <ClientsToolbar
        search={table.search}
        onSearch={table.setSearch}
        status={table.status}
        onStatus={table.setStatus}
      />

      {(table.error || actionError) && (
        <p className="rounded-xl border border-destructive/30 bg-destructive/10 px-4 py-3 text-[13px] text-destructive">
          {table.error ?? actionError}
        </p>
      )}

      {detailLoading && (
        <p className="text-[12px] text-muted-foreground">
          Ouverture de la fiche support…
        </p>
      )}

      {table.isLoading ? (
        <div className="flex flex-col gap-2">
          {[0, 1, 2, 3, 4, 5].map((index) => (
            <div key={index} className="h-12 animate-pulse rounded-lg bg-muted" />
          ))}
        </div>
      ) : (
        <ClientsTable
          clients={table.items}
          busyId={busyId}
          onOpen={(client) => void openFiche(client)}
          onBlock={(client) => void runStatus(client, 'blocked')}
          onUnblock={(client) => void runStatus(client, 'active')}
        />
      )}

      <CmsPagination
        page={table.page}
        totalPages={table.totalPages}
        total={table.total}
        pageSize={table.pageSize}
        onPageChange={table.setPage}
        onPageSizeChange={table.setPageSize}
      />

      {detail && (
        <ClientSupportPanel
          key={detail.client.id}
          detail={detail}
          onClose={() => setDetail(null)}
          onSave={saveDetail}
        />
      )}

      <CmsToast message={toast} onDismiss={() => setToast(null)} />
    </div>
  )
}
