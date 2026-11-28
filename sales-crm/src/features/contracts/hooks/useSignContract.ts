import { useCallback, useState } from 'react'

import type { Contract } from '@/features/contracts/domain/contract'
import type { SignatureInput } from '@/features/contracts/services/contractService'
import { signContract } from '@/features/contracts/services/contractService'

/** Signs a contract from its public token; owns the busy and error state. */
export function useSignContract(token: string) {
  const [isBusy, setIsBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const sign = useCallback(
    async (input: SignatureInput): Promise<Contract | null> => {
      setIsBusy(true)
      const { data, error: failure } = await signContract(token, input)
      setIsBusy(false)
      if (failure || !data) {
        setError(failure?.message ?? 'La signature a échoué')
        return null
      }
      return data
    },
    [token],
  )

  const clearError = useCallback(() => setError(null), [])

  return { sign, isBusy, error, clearError }
}
