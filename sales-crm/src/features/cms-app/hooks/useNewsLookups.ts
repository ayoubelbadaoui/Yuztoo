import { useCallback } from 'react'

import type {
  NewsMerchantOption,
  NewsTestClient,
} from '@/features/cms-app/domain/yuztooNews'
import { useDebouncedLookup } from '@/features/cms-app/hooks/useDebouncedLookup'
import {
  findActuTestClient,
  searchActuMerchants,
} from '@/features/cms-app/services/yuztooNewsLookupService'

/** Shop picker for an actualité button. */
export function useActuMerchantSearch() {
  const lookup = useCallback(
    (search: string) => searchActuMerchants({ search }),
    [],
  )
  return useDebouncedLookup<NewsMerchantOption>(lookup)
}

/** Finds the one real client who receives a test preview. */
export function useActuTestClientSearch() {
  const lookup = useCallback((search: string) => findActuTestClient(search), [])
  return useDebouncedLookup<NewsTestClient>(lookup, 500)
}
