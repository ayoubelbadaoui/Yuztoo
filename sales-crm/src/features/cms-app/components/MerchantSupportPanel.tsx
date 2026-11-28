import { User, X } from 'lucide-react'
import { useEffect, useState } from 'react'

import { Field, controlClass } from '@/components/ui/Field'
import { CityCombobox } from '@/features/cms-app/components/CityCombobox'
import { MerchantReadinessCard } from '@/features/cms-app/components/MerchantReadinessCard'
import { MerchantStatusBadge } from '@/features/cms-app/components/CmsStatusBadge'
import type { CmsMerchantDetail } from '@/features/cms-app/domain/cms'
import { normalizeOptionalHttpUrl } from '@/features/cms-app/domain/cmsUrls'
import type { MerchantPatch } from '@/features/cms-app/services/merchantService'

type Props = {
  detail: CmsMerchantDetail
  onClose: () => void
  onSave: (id: string, patch: MerchantPatch) => Promise<string | null>
}

export function MerchantSupportPanel({ detail, onClose, onSave }: Props) {
  const { merchant, owner } = detail
  const [name, setName] = useState(merchant.name)
  const [displayName, setDisplayName] = useState(merchant.displayName)
  const [city, setCity] = useState(merchant.city)
  const [email, setEmail] = useState(merchant.email ?? '')
  const [phone, setPhone] = useState(merchant.phone ?? '')
  const [address, setAddress] = useState(merchant.address ?? '')
  const [description, setDescription] = useState(merchant.description ?? '')
  const [websiteUrl, setWebsiteUrl] = useState(merchant.websiteUrl ?? '')
  const [logoUrl, setLogoUrl] = useState(merchant.logoUrl ?? '')
  const [bannerUrl, setBannerUrl] = useState(merchant.bannerUrl ?? '')
  const [isSaving, setIsSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') onClose()
    }
    window.addEventListener('keydown', onKeyDown)
    return () => window.removeEventListener('keydown', onKeyDown)
  }, [onClose])

  const liveMerchant = {
    ...merchant,
    name,
    displayName,
    city,
    email: email.trim() || null,
    phone: phone.trim() || null,
    address: address.trim() || null,
    description: description.trim() || null,
    websiteUrl: websiteUrl.trim() || null,
    logoUrl: logoUrl.trim() || null,
    bannerUrl: bannerUrl.trim() || null,
  }

  const submit = async () => {
    if (!name.trim() && !displayName.trim()) {
      setError('Le nom de la boutique est obligatoire.')
      return
    }
    setIsSaving(true)
    setError(null)
    try {
      const patch: MerchantPatch = {
        name: name.trim() || displayName.trim(),
        displayName: displayName.trim() || name.trim(),
        city: city.trim(),
        email: email.trim() || null,
        phone: phone.trim() || null,
        address: address.trim() || null,
        description: description.trim() || null,
      }
      const websiteRaw = websiteUrl.trim()
      if (!websiteRaw) patch.websiteUrl = null
      else {
        const website = normalizeOptionalHttpUrl(websiteRaw)
        if (website) patch.websiteUrl = website
        // Invalid legacy value (e.g. "vvhg"): omit so other fields still save.
      }
      const logoRaw = logoUrl.trim()
      if (!logoRaw) patch.logoUrl = null
      else {
        const logo = normalizeOptionalHttpUrl(logoRaw)
        if (logo) patch.logoUrl = logo
      }
      const bannerRaw = bannerUrl.trim()
      if (!bannerRaw) patch.bannerUrl = null
      else {
        const banner = normalizeOptionalHttpUrl(bannerRaw)
        if (banner) patch.bannerUrl = banner
      }
      const message = await onSave(merchant.id, patch)
      if (message) {
        setError(message)
        return
      }
      onClose()
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Enregistrement impossible')
    } finally {
      setIsSaving(false)
    }
  }

  const dual =
    owner && owner.hasClientRole && owner.hasMerchantRole

  return (
    <div className="fixed inset-0 z-40 flex justify-end">
      <button
        type="button"
        aria-label="Fermer le panneau"
        onClick={onClose}
        className="absolute inset-0 bg-foreground/20"
      />
      <aside
        role="dialog"
        aria-modal="true"
        aria-label={`Support ${merchant.displayName}`}
        className="pop-in relative flex h-full w-full max-w-lg flex-col border-l border-border bg-card shadow-2xl"
      >
        <header className="flex shrink-0 items-start justify-between gap-3 border-b border-border p-4">
          <div className="min-w-0">
            <h2 className="truncate text-[15px] font-semibold text-card-foreground">
              Fiche support boutique
            </h2>
            <p className="truncate font-mono text-[11px] text-muted-foreground">
              {merchant.id}
            </p>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Fermer"
            className="rounded-md p-1.5 text-muted-foreground hover:bg-accent"
          >
            <X className="size-4" />
          </button>
        </header>

        <form
          onSubmit={(event) => {
            event.preventDefault()
            void submit()
          }}
          className="flex min-h-0 flex-1 flex-col"
        >
          <div className="scrollbar-none flex min-h-0 flex-1 flex-col gap-4 overflow-y-auto p-4">
            <div className="flex flex-wrap items-center gap-2">
              <MerchantStatusBadge status={merchant.status} />
              {dual && (
                <span className="rounded-md bg-amber-500/15 px-1.5 py-0.5 text-[11px] font-semibold text-amber-800 dark:text-amber-300">
                  Owner double profil
                </span>
              )}
            </div>

            <MerchantReadinessCard merchant={liveMerchant} />

            {owner && (
              <section className="flex items-start gap-2.5 rounded-xl border border-border px-3.5 py-3">
                <User
                  className="mt-0.5 size-4 shrink-0 text-primary"
                  strokeWidth={1.5}
                />
                <div className="min-w-0 text-[12px]">
                  <p className="font-semibold text-foreground">Propriétaire</p>
                  <p className="mt-0.5 text-foreground">{owner.displayName}</p>
                  <p className="text-muted-foreground">
                    {owner.email ?? '—'} · {owner.phone ?? '—'}
                  </p>
                  <p className="mt-0.5 font-mono text-[11px] text-muted-foreground">
                    {owner.id}
                  </p>
                  <p className="mt-1 text-[11px] text-muted-foreground">
                    Rôles :{' '}
                    {[
                      owner.hasClientRole ? 'client' : null,
                      owner.hasMerchantRole ? 'commerçant' : null,
                    ]
                      .filter(Boolean)
                      .join(' + ') || '—'}
                    {owner.primaryRole
                      ? ` · principal ${owner.primaryRole}`
                      : ''}
                  </p>
                </div>
              </section>
            )}

            <section className="flex flex-col gap-3">
              <p className="text-[12px] font-semibold uppercase tracking-wide text-muted-foreground">
                Boutique (modifiable)
              </p>
              <div className="grid grid-cols-2 gap-3">
                <Field label="Nom" htmlFor="m-name">
                  <input
                    id="m-name"
                    className={controlClass}
                    value={name}
                    onChange={(e) => setName(e.target.value)}
                    required
                  />
                </Field>
                <Field label="Nom affiché" htmlFor="m-dn">
                  <input
                    id="m-dn"
                    className={controlClass}
                    value={displayName}
                    onChange={(e) => setDisplayName(e.target.value)}
                  />
                </Field>
              </div>
              <Field label="Ville" htmlFor="m-city">
                <CityCombobox
                  id="m-city"
                  value={city}
                  onChange={setCity}
                  disabled={merchant.status === 'deleted'}
                />
              </Field>
              <div className="grid grid-cols-2 gap-3">
                <Field label="E-mail" htmlFor="m-email">
                  <input
                    id="m-email"
                    type="email"
                    className={controlClass}
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                  />
                </Field>
                <Field label="Téléphone" htmlFor="m-phone">
                  <input
                    id="m-phone"
                    className={controlClass}
                    value={phone}
                    onChange={(e) => setPhone(e.target.value)}
                  />
                </Field>
              </div>
              <Field label="Adresse" htmlFor="m-address">
                <input
                  id="m-address"
                  className={controlClass}
                  value={address}
                  onChange={(e) => setAddress(e.target.value)}
                />
              </Field>
              <Field label="Description" htmlFor="m-desc">
                <textarea
                  id="m-desc"
                  rows={3}
                  className={`${controlClass} h-auto py-2`}
                  value={description}
                  onChange={(e) => setDescription(e.target.value)}
                />
              </Field>
              <Field label="Site web" htmlFor="m-web">
                <input
                  id="m-web"
                  className={controlClass}
                  value={websiteUrl}
                  onChange={(e) => setWebsiteUrl(e.target.value)}
                  placeholder="https://…"
                />
              </Field>
              <Field label="Logo (URL)" htmlFor="m-logo">
                <input
                  id="m-logo"
                  className={controlClass}
                  value={logoUrl}
                  onChange={(e) => setLogoUrl(e.target.value)}
                  placeholder="https://…"
                />
              </Field>
              <Field label="Bannière (URL)" htmlFor="m-banner">
                <input
                  id="m-banner"
                  className={controlClass}
                  value={bannerUrl}
                  onChange={(e) => setBannerUrl(e.target.value)}
                  placeholder="https://…"
                />
              </Field>
            </section>

            {error && (
              <p className="rounded-lg border border-destructive/30 bg-destructive/10 px-3 py-2 text-[12px] text-destructive">
                {error}
              </p>
            )}
          </div>

          <footer className="flex shrink-0 gap-2 border-t border-border p-4">
            <button
              type="button"
              onClick={onClose}
              className="h-9 flex-1 rounded-lg border border-border text-[13px] font-medium hover:bg-muted"
            >
              Fermer
            </button>
            <button
              type="submit"
              disabled={isSaving || merchant.status === 'deleted'}
              className="h-9 flex-1 rounded-lg bg-primary text-[13px] font-medium text-primary-foreground disabled:opacity-50"
            >
              {isSaving ? 'Enregistrement…' : 'Enregistrer'}
            </button>
          </footer>
        </form>
      </aside>
    </div>
  )
}
