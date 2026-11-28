import { useState } from 'react'

import { useAuth } from '@/features/auth/hooks/useAuth'
import type {
  Lead,
  LeadSource,
  LeadStage,
  LeadType,
} from '@/features/leads/domain/lead'
import { UNASSIGNED_OWNER } from '@/features/leads/domain/lead'
import { createLead } from '@/features/leads/services/leadService'

export type LeadCreateValues = {
  name: string
  type: LeadType
  company: string
  city: string
  email: string
  phone: string
  instagram: string
  trade: string
  priority: '' | '1' | '2' | '3' | '4'
  /** Empty until the user picks — source is mandatory. */
  source: LeadSource | ''
  stage: LeadStage
  amount: string
  owner: string
}

function ownerFromSession(email: string | null | undefined): string {
  if (!email) return UNASSIGNED_OWNER
  const local = email.split('@')[0]?.trim()
  return local || UNASSIGNED_OWNER
}

export function useLeadCreateForm(
  defaultType: LeadType,
  onCreated: (lead: Lead) => void,
) {
  const { session } = useAuth()
  const workspaceId = session?.activeWorkspaceId ?? null

  const [values, setValues] = useState<LeadCreateValues>(() => ({
    name: '',
    type: defaultType === 'client' ? 'client' : 'merchant',
    company: '',
    city: '',
    email: '',
    phone: '',
    instagram: '',
    trade: '',
    priority: '',
    source: '',
    stage: 'new',
    amount: '',
    owner: ownerFromSession(session?.user.email),
  }))
  const [isSaving, setIsSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const setField = <K extends keyof LeadCreateValues>(
    key: K,
    value: LeadCreateValues[K],
  ) => {
    setValues((current) => ({ ...current, [key]: value }))
    setError(null)
  }

  const submit = async () => {
    if (!workspaceId) {
      setError('Aucun espace de travail actif.')
      return
    }
    if (values.name.trim() === '') {
      setError('Le nom est obligatoire.')
      return
    }
    if (!values.source) {
      setError('La source du lead est obligatoire.')
      return
    }

    const amount =
      values.amount.trim() === '' ? 0 : Number(values.amount.replace(',', '.'))
    if (Number.isNaN(amount) || amount < 0) {
      setError('Le montant doit être un nombre positif.')
      return
    }

    const priority =
      values.priority === ''
        ? null
        : (Number(values.priority) as 1 | 2 | 3 | 4)

    setIsSaving(true)
    const { data, error: failure } = await createLead({
      workspaceId,
      name: values.name,
      type: values.type,
      company: values.company,
      city: values.city,
      email: values.email,
      phone: values.phone,
      instagram: values.instagram,
      trade: values.trade,
      priority,
      source: values.source,
      stage: values.stage,
      amount,
      owner: values.owner.trim() || UNASSIGNED_OWNER,
    })
    setIsSaving(false)

    if (failure || !data) {
      setError(failure?.message ?? 'Création impossible. Réessayez.')
      return
    }
    onCreated(data)
  }

  return { values, setField, isSaving, error, submit }
}
