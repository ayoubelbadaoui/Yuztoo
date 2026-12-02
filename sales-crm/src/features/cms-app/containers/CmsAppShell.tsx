import {
  BarChart3,
  Image,
  LayoutDashboard,
  LogOut,
  Moon,
  Newspaper,
  ReceiptText,
  RefreshCw,
  Settings,
  Store,
  Sun,
  Users,
} from 'lucide-react'
import { useState } from 'react'
import type { ElementType, ReactNode } from 'react'

import type { CmsViewId } from '@/features/cms-app/domain/cms'
import type { CmsPlannedViewId } from '@/features/cms-app/domain/cmsSitemap'
import {
  cmsEnabledViewIds,
  cmsPageTitle,
  cmsSitemap,
} from '@/features/cms-app/domain/cmsSitemap'
import { useTheme } from '@/lib/useTheme'

const icons: Record<CmsViewId | CmsPlannedViewId, ElementType> = {
  dashboard: LayoutDashboard,
  stores: Store,
  clients: Users,
  images: Image,
  actu: Newspaper,
  'force-update': RefreshCw,
  stats: BarChart3,
  audit: ReceiptText,
  settings: Settings,
}

type Props = {
  activeId: CmsViewId
  onSelect: (id: CmsViewId) => void
  onLogout: () => void
  children: ReactNode
}

export function CmsAppShell({ activeId, onSelect, onLogout, children }: Props) {
  const { theme, toggleTheme } = useTheme()
  const [sidebarOpen, setSidebarOpen] = useState(true)
  const activeTitle = cmsPageTitle(activeId)

  const navPages = cmsSitemap.filter((page) => page.id !== 'force-update')

  return (
    <div className="flex h-full max-h-full w-full min-w-0 overflow-hidden bg-background">
      <aside
        className={`flex h-full min-h-0 shrink-0 flex-col overflow-hidden border-r border-border bg-card transition-[width] duration-300 ${
          sidebarOpen ? 'w-[248px]' : 'w-[72px]'
        }`}
      >
        <div className="flex items-center gap-3 border-b border-border px-3 py-4">
          <span className="flex size-9 shrink-0 items-center justify-center rounded-lg bg-primary text-[12px] font-bold text-primary-foreground">
            Y
          </span>
          {sidebarOpen && (
            <div className="min-w-0">
              <p className="truncate text-[13px] font-semibold text-card-foreground">
                CMS App Yuztoo
              </p>
              <p className="truncate text-[11px] text-muted-foreground">
                Administration produit
              </p>
            </div>
          )}
        </div>

        <nav className="flex min-h-0 flex-1 flex-col gap-0.5 overflow-y-auto p-2">
          {navPages.map((page) => {
            const Icon = icons[page.id]
            const enabled = cmsEnabledViewIds.includes(page.id as CmsViewId)
            const active = page.id === activeId
            return (
              <button
                key={page.id}
                type="button"
                disabled={!enabled}
                title={`${page.title} — ${page.purpose}`}
                onClick={() => {
                  if (enabled) onSelect(page.id as CmsViewId)
                }}
                className={`flex items-center gap-2.5 rounded-lg px-2.5 py-2 text-left text-[13px] transition-colors disabled:cursor-not-allowed disabled:opacity-40 ${
                  active
                    ? 'bg-accent font-medium text-accent-foreground'
                    : 'text-muted-foreground hover:bg-muted hover:text-foreground'
                }`}
              >
                <Icon className="size-4 shrink-0" strokeWidth={1.5} />
                {sidebarOpen && (
                  <>
                    <span className="min-w-0 flex-1 truncate">{page.title}</span>
                    {page.status === 'planned' && (
                      <span className="rounded-md bg-primary/15 px-1.5 text-[10px] font-semibold text-primary">
                        V2
                      </span>
                    )}
                  </>
                )}
              </button>
            )
          })}
        </nav>

        {sidebarOpen && (
          <p className="border-t border-border p-3 text-[11px] leading-relaxed text-muted-foreground">
            <span className="font-medium text-foreground">Commerçants</span> =
            boutiques ·{' '}
            <span className="font-medium text-foreground">Clients</span> = app
            acheteurs. Pipeline leads = Sales CRM.
          </p>
        )}

        <div className="border-t border-border p-2">
          <button
            type="button"
            onClick={onLogout}
            title="Déconnexion"
            className="flex w-full items-center gap-2.5 rounded-lg px-2.5 py-2 text-left text-[13px] text-muted-foreground transition-colors hover:bg-muted hover:text-foreground"
          >
            <LogOut className="size-4 shrink-0" strokeWidth={1.5} />
            {sidebarOpen && <span className="truncate">Déconnexion</span>}
          </button>
        </div>
      </aside>

      <div className="flex min-h-0 min-w-0 flex-1 flex-col overflow-hidden">
        <header className="flex h-14 shrink-0 items-center justify-between gap-3 border-b border-border bg-card px-3 sm:px-4">
          <div className="flex min-w-0 items-center gap-3">
            <button
              type="button"
              onClick={() => setSidebarOpen((open) => !open)}
              className="shrink-0 rounded-md px-2 py-1 text-[12px] text-muted-foreground transition-colors hover:bg-muted"
            >
              Menu
            </button>
            <div className="min-w-0 truncate text-sm text-muted-foreground">
              <span className="text-muted-foreground">CMS</span>
              <span className="mx-1.5 text-border">/</span>
              <span className="font-medium text-foreground">{activeTitle}</span>
            </div>
          </div>
          <button
            type="button"
            onClick={toggleTheme}
            aria-label="Basculer le thème"
            className="shrink-0 rounded-md p-1.5 text-muted-foreground transition-colors hover:bg-accent"
          >
            {theme === 'dark' ? (
              <Sun className="size-[18px]" strokeWidth={1.5} />
            ) : (
              <Moon className="size-[18px]" strokeWidth={1.5} />
            )}
          </button>
        </header>
        <main className="crm-scroll min-h-0 min-w-0 flex-1 overflow-x-hidden overflow-y-auto p-4 sm:p-6">
          <div className="mx-auto min-w-0 max-w-full">{children}</div>
        </main>
      </div>
    </div>
  )
}
