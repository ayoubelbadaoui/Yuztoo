import { useState } from 'react'

import { CmsPagination } from '@/features/cms-app/components/CmsPagination'
import { CmsToast } from '@/features/cms-app/components/CmsToast'
import { MerchantsTable } from '@/features/cms-app/components/MerchantsTable'
import { MerchantsToolbar } from '@/features/cms-app/components/MerchantsToolbar'
import { MerchantSupportPanel } from '@/features/cms-app/components/MerchantSupportPanel'
import type { CmsMerchant, CmsMerchantDetail } from '@/features/cms-app/domain/cms'
import type { MerchantPatch } from '@/features/cms-app/services/merchantService'
import { useMerchantsTable } from '@/features/cms-app/hooks/useMerchantsTable'

export function MerchantsPage() {
  const table = useMerchantsTable()
  const [detail, setDetail] = useState<CmsMerchantDetail | null>(null)
  const [detailLoading, setDetailLoading] = useState(false)
  const [busyId, setBusyId] = useState<string | null>(null)
  const [actionError, setActionError] = useState<string | null>(null)
  const [toast, setToast] = useState<string | null>(null)

  const openFiche = async (merchant: CmsMerchant) => {
    setDetailLoading(true)
    setActionError(null)
    const { detail: loaded, error } = await table.loadDetail(merchant.id)
    setDetailLoading(false)
    if (error || !loaded) {
      setActionError(error ?? 'Impossible d’ouvrir la fiche')
      return
    }
    setDetail(loaded)
  }

  const runStatus = async (
    merchant: CmsMerchant,
    next: 'published' | 'unpublished',
  ) => {
    if (next === 'unpublished') {
      const ok = window.confirm(
        `Retirer ${merchant.displayName} de Découvrir ?`,
      )
      if (!ok) return
    }
    setBusyId(merchant.id)
    setActionError(null)
    const message = await table.changeStatus(merchant.id, next)
    if (message) setActionError(message)
    else
      setToast(
        next === 'published' ? 'Boutique publiée' : 'Boutique retirée',
      )
    setBusyId(null)
  }

  const saveDetail = async (id: string, patch: MerchantPatch) => {
    const message = await table.save(id, patch)
    if (!message) setToast('Boutique enregistrée')
    return message
  }

  return (
    <div className="flex min-w-0 flex-col gap-4">
      <header className="flex flex-col gap-1">
        <p className="text-[11px] font-semibold uppercase tracking-wide text-primary">
          Support technique
        </p>
        <h1 className="text-xl font-semibold tracking-tight text-foreground">
          Boutiques
        </h1>
        <p className="text-[13px] text-muted-foreground">
          {`${table.total} boutique${table.total > 1 ? 's' : ''}`}
          {' · fiche support + propriétaire'}
          {` · ${table.pageSize} / page`}
        </p>
      </header>

      <MerchantsToolbar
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
        <MerchantsTable
          merchants={table.items}
          busyId={busyId}
          onOpen={(merchant) => void openFiche(merchant)}
          onPublish={(merchant) => void runStatus(merchant, 'published')}
          onUnpublish={(merchant) => void runStatus(merchant, 'unpublished')}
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
        <MerchantSupportPanel
          key={detail.merchant.id}
          detail={detail}
          onClose={() => setDetail(null)}
          onSave={saveDetail}
        />
      )}

      <CmsToast message={toast} onDismiss={() => setToast(null)} />
    </div>
  )
}
