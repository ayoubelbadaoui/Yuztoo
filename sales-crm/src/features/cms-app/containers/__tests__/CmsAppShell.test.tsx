import { cleanup, fireEvent, render, screen } from '@testing-library/react'
import { afterEach, describe, expect, it, vi } from 'vitest'

import { CmsAppShell } from '@/features/cms-app/containers/CmsAppShell'

vi.mock('@/lib/useTheme', () => ({
  useTheme: () => ({ theme: 'light', toggleTheme: vi.fn() }),
}))

afterEach(cleanup)

describe('CmsAppShell', () => {
  it('lets the person log out from the CMS screen', () => {
    const onLogout = vi.fn()
    render(
      <CmsAppShell activeId="dashboard" onSelect={vi.fn()} onLogout={onLogout}>
        <p>contenu</p>
      </CmsAppShell>,
    )

    fireEvent.click(screen.getByTitle('Déconnexion'))
    expect(onLogout).toHaveBeenCalledTimes(1)
  })

  it('keeps the logout button when the menu is collapsed', () => {
    const onLogout = vi.fn()
    render(
      <CmsAppShell activeId="dashboard" onSelect={vi.fn()} onLogout={onLogout}>
        <p>contenu</p>
      </CmsAppShell>,
    )

    fireEvent.click(screen.getByText('Menu'))
    expect(screen.queryByText('Déconnexion')).toBeNull()
    fireEvent.click(screen.getByTitle('Déconnexion'))
    expect(onLogout).toHaveBeenCalledTimes(1)
  })
})
