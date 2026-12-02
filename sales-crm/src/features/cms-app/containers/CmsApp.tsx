import { useEffect, useState } from 'react'

import { CmsActuPage } from '@/features/cms-app/containers/CmsActuPage'
import { CmsAppShell } from '@/features/cms-app/containers/CmsAppShell'
import { ClientsPage } from '@/features/cms-app/containers/ClientsPage'
import { CmsDashboardPage } from '@/features/cms-app/containers/CmsDashboardPage'
import { CmsImagesPage } from '@/features/cms-app/containers/CmsImagesPage'
import { MerchantsPage } from '@/features/cms-app/containers/MerchantsPage'
import { CMS_PARAM, type CmsViewId } from '@/features/cms-app/domain/cms'
import {
  cmsEnabledViewIds,
  cmsPageTitle,
} from '@/features/cms-app/domain/cmsSitemap'

function viewFromUrl(): CmsViewId {
  const raw = new URLSearchParams(window.location.search).get('page')
  if (raw && cmsEnabledViewIds.includes(raw as CmsViewId)) {
    return raw as CmsViewId
  }
  return 'dashboard'
}

type Props = {
  onLogout: () => void
}

export function CmsApp({ onLogout }: Props) {
  const [activeId, setActiveId] = useState<CmsViewId>(viewFromUrl)

  useEffect(() => {
    const onPopState = () => setActiveId(viewFromUrl())
    window.addEventListener('popstate', onPopState)
    return () => window.removeEventListener('popstate', onPopState)
  }, [])

  useEffect(() => {
    const url = new URL(window.location.href)
    url.searchParams.set(CMS_PARAM, '1')
    const current = url.searchParams.get('page') || 'dashboard'
    if (activeId === 'dashboard') url.searchParams.delete('page')
    else url.searchParams.set('page', activeId)

    if (current === activeId) {
      window.history.replaceState({ cms: 1, page: activeId }, '', url)
    } else {
      window.history.pushState({ cms: 1, page: activeId }, '', url)
    }
  }, [activeId])

  useEffect(() => {
    document.title = `${cmsPageTitle(activeId)} · CMS App Yuztoo`
  }, [activeId])

  return (
    <CmsAppShell
      activeId={activeId}
      onSelect={setActiveId}
      onLogout={onLogout}
    >
      {activeId === 'dashboard' ? (
        <CmsDashboardPage onOpenView={setActiveId} />
      ) : activeId === 'stores' ? (
        <MerchantsPage />
      ) : activeId === 'clients' ? (
        <ClientsPage />
      ) : activeId === 'actu' ? (
        <CmsActuPage />
      ) : (
        <CmsImagesPage />
      )}
    </CmsAppShell>
  )
}
