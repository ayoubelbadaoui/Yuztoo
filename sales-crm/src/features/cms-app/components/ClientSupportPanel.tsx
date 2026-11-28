import { Store, X } from 'lucide-react'
import { useEffect, useState } from 'react'

import { Field, controlClass } from '@/components/ui/Field'
import { CityCombobox } from '@/features/cms-app/components/CityCombobox'
import { ClientReadinessCard } from '@/features/cms-app/components/ClientReadinessCard'
import { ClientStatusBadge } from '@/features/cms-app/components/CmsStatusBadge'
import type { CmsClientDetail } from '@/features/cms-app/domain/cms'
import {
  normalizeOptionalDob,
  normalizeOptionalHttpUrl,
} from '@/features/cms-app/domain/cmsUrls'
import type { ClientPatch } from '@/features/cms-app/services/clientService'

type Props = {
  detail: CmsClientDetail
  onClose: () => void
  onSave: (id: string, patch: ClientPatch) => Promise<string | null>
}

export function ClientSupportPanel({ detail, onClose, onSave }: Props) {
  const { client, auth, merchant } = detail
  const [firstName, setFirstName] = useState(client.firstName ?? '')
  const [lastName, setLastName] = useState(client.lastName ?? '')
  const [displayName, setDisplayName] = useState(client.displayName)
  const [city, setCity] = useState(client.city)
  const [dateOfBirth, setDateOfBirth] = useState(
    normalizeOptionalDob(client.dateOfBirth) ?? '',
  )
  const [photoUrl, setPhotoUrl] = useState(client.photoUrl ?? '')
  const [roleClient, setRoleClient] = useState(client.hasClientRole)
  const [roleMerchant, setRoleMerchant] = useState(client.hasMerchantRole)
  const [primaryRole, setPrimaryRole] = useState<'client' | 'merchant'>(
    client.primaryRole === 'merchant' ? 'merchant' : 'client',
  )
  const [isSaving, setIsSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') onClose()
    }
    window.addEventListener('keydown', onKeyDown)
    return () => window.removeEventListener('keydown', onKeyDown)
  }, [onClose])

  const liveSnap = {
    firstName: firstName.trim() || null,
    lastName: lastName.trim() || null,
    dateOfBirth: dateOfBirth.trim() || null,
    city: city.trim() || null,
    photoUrl: photoUrl.trim() || null,
    hasClientRole: roleClient,
    hasMerchantRole: roleMerchant,
    onboardingClient: client.onboardingClient,
    onboardingMerchant: client.onboardingMerchant,
  }

  const submit = async () => {
    if (!roleClient && !roleMerchant) {
      setError('Au moins un rôle (client ou commerçant) est requis.')
      return
    }
    setIsSaving(true)
    setError(null)
    try {
      const patch: ClientPatch = {
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        displayName: displayName.trim(),
        city: city.trim(),
        dateOfBirth: normalizeOptionalDob(dateOfBirth),
        roles: { client: roleClient, merchant: roleMerchant },
        primaryRole:
          roleClient && roleMerchant
            ? primaryRole
            : roleMerchant
              ? 'merchant'
              : 'client',
      }
      const photoRaw = photoUrl.trim()
      if (!photoRaw) patch.photoUrl = null
      else {
        const photo = normalizeOptionalHttpUrl(photoRaw, { httpsOnly: true })
        if (photo) patch.photoUrl = photo
        // Legacy non-https path: omit so the rest of the profile still saves.
      }
      const message = await onSave(client.id, patch)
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
        aria-label={`Support ${client.displayName}`}
        className="pop-in relative flex h-full w-full max-w-lg flex-col border-l border-border bg-card shadow-2xl"
      >
        <header className="flex shrink-0 items-start justify-between gap-3 border-b border-border p-4">
          <div className="min-w-0">
            <h2 className="truncate text-[15px] font-semibold text-card-foreground">
              Fiche support client
            </h2>
            <p className="truncate font-mono text-[11px] text-muted-foreground">
              {client.id}
            </p>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Fermer"
            className="rounded-md p-1.5 text-muted-foreground transition-colors hover:bg-accent"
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
              <ClientStatusBadge status={client.status} />
              {client.hasMerchantRole && (
                <span className="rounded-md bg-amber-500/15 px-1.5 py-0.5 text-[11px] font-semibold text-amber-800 dark:text-amber-300">
                  Double profil
                </span>
              )}
            </div>

            <ClientReadinessCard snap={liveSnap} />

            <section className="rounded-xl border border-border bg-muted/30 px-3.5 py-3 text-[12px] text-muted-foreground">
              <p className="font-semibold text-foreground">Identifiants</p>
              <p className="mt-1">{client.email ?? '—'} · {client.phone ?? '—'}</p>
              <p className="mt-1">
                Auth :{' '}
                {auth
                  ? `${auth.disabled ? 'désactivé' : 'actif'}${auth.emailVerified ? ' · e-mail vérifié' : ''}`
                  : 'compte Auth introuvable'}
              </p>
              <p className="mt-0.5">
                Dernière connexion : {auth?.lastSignInTime ?? 'jamais'}
              </p>
              {auth?.providers?.length ? (
                <p className="mt-0.5">Providers : {auth.providers.join(', ')}</p>
              ) : null}
            </section>

            {merchant && (
              <section className="flex items-start gap-2.5 rounded-xl border border-border px-3.5 py-3">
                <Store
                  className="mt-0.5 size-4 shrink-0 text-primary"
                  strokeWidth={1.5}
                />
                <div className="min-w-0 text-[12px]">
                  <p className="font-semibold text-foreground">
                    Boutique liée
                  </p>
                  <p className="mt-0.5 text-foreground">{merchant.displayName}</p>
                  <p className="font-mono text-[11px] text-muted-foreground">
                    {merchant.id}
                    {merchant.city ? ` · ${merchant.city}` : ''}
                    {merchant.status ? ` · ${merchant.status}` : ''}
                  </p>
                </div>
              </section>
            )}

            <section className="flex flex-col gap-3">
              <p className="text-[12px] font-semibold uppercase tracking-wide text-muted-foreground">
                Profil app (modifiable)
              </p>
              <div className="grid grid-cols-2 gap-3">
                <Field label="Prénom" htmlFor="cms-fn">
                  <input
                    id="cms-fn"
                    className={controlClass}
                    value={firstName}
                    onChange={(e) => setFirstName(e.target.value)}
                  />
                </Field>
                <Field label="Nom" htmlFor="cms-ln">
                  <input
                    id="cms-ln"
                    className={controlClass}
                    value={lastName}
                    onChange={(e) => setLastName(e.target.value)}
                  />
                </Field>
              </div>
              <Field label="Nom affiché" htmlFor="cms-dn">
                <input
                  id="cms-dn"
                  className={controlClass}
                  value={displayName}
                  onChange={(e) => setDisplayName(e.target.value)}
                />
              </Field>
              <Field label="Ville" htmlFor="cms-city">
                <CityCombobox
                  id="cms-city"
                  value={city}
                  onChange={setCity}
                  disabled={client.status === 'deleted'}
                />
              </Field>
              <Field
                label="Date de naissance"
                htmlFor="cms-dob"
                hint="Format AAAA-MM-JJ"
              >
                <input
                  id="cms-dob"
                  type="date"
                  className={controlClass}
                  value={dateOfBirth}
                  onChange={(e) => setDateOfBirth(e.target.value)}
                />
              </Field>
              <Field
                label="Photo (URL https)"
                htmlFor="cms-photo"
                hint="Même champ que dans l’app — pas d’upload ici."
              >
                <input
                  id="cms-photo"
                  className={controlClass}
                  value={photoUrl}
                  onChange={(e) => setPhotoUrl(e.target.value)}
                  placeholder="https://…"
                />
              </Field>
            </section>

            <section className="flex flex-col gap-2.5 rounded-xl border border-border p-3.5">
              <p className="text-[12px] font-semibold uppercase tracking-wide text-muted-foreground">
                Rôles (double profil)
              </p>
              <label className="flex items-center gap-2 text-[13px]">
                <input
                  type="checkbox"
                  checked={roleClient}
                  onChange={(e) => setRoleClient(e.target.checked)}
                />
                Client (acheteur)
              </label>
              <label className="flex items-center gap-2 text-[13px]">
                <input
                  type="checkbox"
                  checked={roleMerchant}
                  onChange={(e) => setRoleMerchant(e.target.checked)}
                />
                Commerçant (boutique)
              </label>
              {roleClient && roleMerchant && (
                <Field label="Rôle principal (login)" htmlFor="cms-primary">
                  <select
                    id="cms-primary"
                    className={controlClass}
                    value={primaryRole}
                    onChange={(e) =>
                      setPrimaryRole(e.target.value as 'client' | 'merchant')
                    }
                  >
                    <option value="client">Client</option>
                    <option value="merchant">Commerçant</option>
                  </select>
                </Field>
              )}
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
              disabled={isSaving || client.status === 'deleted'}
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
