import { ChevronRight } from 'lucide-react'

import type { NavCrumb } from '@/app/navigation'

type Props = {
  workspace: string
  trail: NavCrumb[]
  onNavigate: (id: string) => void
}

export function Breadcrumb({ workspace, trail, onNavigate }: Props) {
  return (
    <nav
      aria-label="Fil d’Ariane"
      className="flex min-w-0 items-center gap-1 text-sm text-muted-foreground"
    >
      <span className="hidden max-w-[8rem] truncate sm:inline" title={workspace}>
        {workspace}
      </span>
      {trail.map((crumb, index) => {
        const isLast = index === trail.length - 1
        return (
          <span key={`${crumb.title}-${index}`} className="flex min-w-0 items-center gap-1">
            <ChevronRight
              className="size-3.5 shrink-0 opacity-50"
              strokeWidth={2}
              aria-hidden
            />
            {crumb.hrefId && !isLast ? (
              <button
                type="button"
                onClick={() => onNavigate(crumb.hrefId!)}
                className="max-w-[10rem] truncate rounded-sm transition-colors hover:text-foreground hover:underline"
              >
                {crumb.title}
              </button>
            ) : (
              <span
                className={`max-w-[12rem] truncate ${
                  isLast ? 'font-medium text-foreground' : ''
                }`}
                aria-current={isLast ? 'page' : undefined}
              >
                {crumb.title}
              </span>
            )}
          </span>
        )
      })}
    </nav>
  )
}
