import { useEffect, useState } from 'react'

import type { Contract } from '@/features/contracts/domain/contract'
import { getContractBySigningToken } from '@/features/contracts/services/contractService'

/** The contract behind a public signing link; `setContract` swaps in the signed copy. */
export function usePublicContract(token: string) {
  const [contract, setContract] = useState<Contract | null>(null)
  const [isLoading, setIsLoading] = useState(true)

  useEffect(() => {
    let cancelled = false
    void getContractBySigningToken(token).then(({ data }) => {
      if (cancelled) return
      setContract(data)
      setIsLoading(false)
    })
    return () => {
      cancelled = true
    }
  }, [token])

  return { contract, setContract, isLoading }
}
