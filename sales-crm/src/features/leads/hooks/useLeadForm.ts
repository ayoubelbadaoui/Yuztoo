import { useMemo, useState } from 'react'

import type {
  Lead,
  LeadSource,
  LeadStage,
  LeadType,
} from '@/features/leads/domain/lead'
import { updateLead } from '@/features/leads/services/leadService'

export type LeadFormValues = {
  name: string
  company: string
  city: string
  type: LeadType
  stage: LeadStage
  amount: string
  owner: string
  email: string
  phone: string
  instagram: string
  trade: string
  priority: '' | '1' | '2' | '3' | '4'
  source: LeadSource
}

function toForm(lead: Lead): LeadFormValues {
  return {
    name: lead.name,
    company: lead.company === '—' ? '' : lead.company,
    city: lead.city === '—' ? '' : lead.city,
    type: lead.type,
    stage: lead.stage,
    amount: lead.amount > 0 ? String(lead.amount) : '',
    owner: lead.owner,
    email: lead.email ?? '',
    phone: lead.phone ?? '',
    instagram: lead.instagram ?? '',
    trade: lead.trade ?? '',
    priority: lead.priority ? String(lead.priority) as '1' | '2' | '3' | '4' : '',
    source: lead.source,
  }
}

export function useLeadForm(lead: Lead, onSaved: (updated: Lead) => void) {
  const initial = useMemo(() => toForm(lead), [lead])
  const [values, setValues] = useState<LeadFormValues>(initial)
  const [isSaving, setIsSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const isDirty = (Object.keys(initial) as (keyof LeadFormValues)[]).some(
    (key) => initial[key] !== values[key],
  )

  const setField = <K extends keyof LeadFormValues>(
    key: K,
    value: LeadFormValues[K],
  ) => {
    setValues((current) => ({ ...current, [key]: value }))
    setError(null)
  }

  const submit = async () => {
    if (values.name.trim() === '') {
      setError('Le nom est obligatoire.')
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
    const { data, error: failure } = await updateLead(lead.id, {
      name: values.name.trim(),
      company: values.company.trim() === '' ? '—' : values.company.trim(),
      city: values.city.trim(),
      type: values.type,
      stage: values.stage,
      amount,
      owner: values.owner,
      email: values.email,
      phone: values.phone,
      instagram: values.instagram,
      trade: values.trade,
      priority,
      source: values.source,
    })
    setIsSaving(false)

    if (failure || !data) {
      setError(failure?.message ?? 'Enregistrement impossible. Réessayez.')
      return
    }
    onSaved(data)
  }

  return { values, setField, isDirty, isSaving, error, submit }
}
