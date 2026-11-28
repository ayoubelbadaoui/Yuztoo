import { useEffect, useState } from 'react'

import type { WaNumber } from '@/features/whatsapp/domain/number'
import { getNumbers } from '@/features/whatsapp/services/whatsappService'

/** The workspace's WhatsApp numbers (quality, tier, usage). */
export function useWhatsappNumbers() {
  const [numbers, setNumbers] = useState<WaNumber[]>([])

  useEffect(() => {
    let cancelled = false
    void getNumbers().then(({ data }) => {
      if (!cancelled) setNumbers(data ?? [])
    })
    return () => {
      cancelled = true
    }
  }, [])

  return numbers
}
