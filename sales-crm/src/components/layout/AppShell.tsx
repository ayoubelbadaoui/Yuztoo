import {
  Moon,
  PanelLeftClose,
  PanelLeftOpen,
  Search,
  Sun,
} from 'lucide-react'
import { useEffect, useState } from 'react'
import type { ReactNode } from 'react'

import { getNavTrail } from '@/app/navigation'
import { Breadcrumb } from '@/components/layout/Breadcrumb'
import { CommandPalette } from '@/components/layout/CommandPalette'
import { SidebarNav } from '@/components/layout/SidebarNav'
import { useTheme } from '@/lib/useTheme'

type Props = {
  activeId: string
  onSelect: (id: string) => void
  badges?: Record<string, number>
  workspace: string
  workspaces?: string[]
  onWorkspaceSelect?: (workspace: string) => void
  children: ReactNode
}

export function AppShell({
  activeId,
  onSelect,
  badges,
  workspace,
  workspaces = [],
  onWorkspaceSelect,
  children,
}: Props) {
  const { theme, toggleTheme } = useTheme()
  const [isSidebarOpen, setIsSidebarOpen] = useState(
    () =>
      typeof window === 'undefined' ? true : window.matchMedia('(min-width: 1024px)').matches,
  )
  const [isPaletteOpen, setIsPaletteOpen] = useState(false)

  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'k' && (event.metaKey || event.ctrlKey)) {
        event.preventDefault()
        setIsPaletteOpen(true)
      }
    }
    window.addEventListener('keydown', onKeyDown)
    return () => window.removeEventListener('keydown', onKeyDown)
  }, [])

  useEffect(() => {
    const media = window.matchMedia('(min-width: 1024px)')
    const onChange = () => {
      if (!media.matches) setIsSidebarOpen(false)
    }
    media.addEventListener('change', onChange)
    return () => media.removeEventListener('change', onChange)
  }, [])

  const handleSelect = (id: string) => {
    if (id === 'search') {
      setIsPaletteOpen(true)
      return
    }
    onSelect(id)
  }

  const trail = getNavTrail(activeId)

  return (
    <div className="flex h-full max-h-full w-full min-w-0 overflow-hidden bg-background">
      <aside
        className={`h-full shrink-0 overflow-hidden border-r border-border bg-card transition-[width,opacity] duration-300 ${
          isSidebarOpen ? 'w-[260px] opacity-100' : 'w-0 border-none opacity-0'
        }`}
      >
        <SidebarNav
          activeId={activeId}
          onSelect={handleSelect}
          workspace={workspace}
          workspaces={workspaces}
          onWorkspaceSelect={onWorkspaceSelect ?? (() => undefined)}
          badges={badges}
        />
      </aside>

      <div className="flex min-h-0 min-w-0 flex-1 flex-col overflow-hidden">
        <header className="flex h-14 shrink-0 items-center justify-between gap-3 border-b border-border bg-card px-3 sm:px-4">
          <div className="flex min-w-0 items-center gap-2 sm:gap-3">
            <button
              type="button"
              onClick={() => setIsSidebarOpen(!isSidebarOpen)}
              aria-label="Afficher ou masquer la navigation"
              className="shrink-0 rounded-md p-1.5 text-muted-foreground transition-colors hover:bg-accent hover:text-accent-foreground"
            >
              {isSidebarOpen ? (
                <PanelLeftClose className="size-[18px]" strokeWidth={1.5} />
              ) : (
                <PanelLeftOpen className="size-[18px]" strokeWidth={1.5} />
              )}
            </button>
            <Breadcrumb
              workspace={workspace}
              trail={trail}
              onNavigate={handleSelect}
            />
          </div>

          <div className="flex shrink-0 items-center gap-1.5 sm:gap-2">
            <button
              type="button"
              onClick={() => setIsPaletteOpen(true)}
              className="hidden h-8 items-center gap-2 rounded-md border border-border bg-muted px-2.5 text-[13px] text-muted-foreground transition-colors hover:text-foreground md:flex"
            >
              <Search className="size-4" strokeWidth={1.5} />
              Rechercher
              <kbd className="ml-6 font-mono text-[10px]">⌘K</kbd>
            </button>
            <button
              type="button"
              onClick={toggleTheme}
              aria-label="Basculer le thème clair ou sombre"
              className="rounded-md p-1.5 text-muted-foreground transition-colors hover:bg-accent hover:text-accent-foreground"
            >
              {theme === 'dark' ? (
                <Sun className="size-[18px]" strokeWidth={1.5} />
              ) : (
                <Moon className="size-[18px]" strokeWidth={1.5} />
              )}
            </button>
            <span className="size-8 shrink-0 rounded-full border border-primary/20 bg-primary/10" />
          </div>
        </header>

        <main className="crm-scroll min-h-0 min-w-0 flex-1 overflow-x-hidden overflow-y-auto p-4 sm:p-6">
          <div className="mx-auto min-w-0 max-w-full">{children}</div>
        </main>
      </div>

      {isPaletteOpen && (
        <CommandPalette
          onClose={() => setIsPaletteOpen(false)}
          onSelect={onSelect}
        />
      )}
    </div>
  )
}
