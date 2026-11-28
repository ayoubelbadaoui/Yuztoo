import { useEffect, useState } from 'react'

import type { CmsMerchant, MerchantStatus } from '@/features/cms-app/domain/cms'
import { CMS_PAGE_SIZE } from '@/features/cms-app/domain/cms'
import {
  getMerchant,
  listMerchants,
  setMerchantStatus,
  updateMerchant,
  type MerchantPatch,
} from '@/features/cms-app/services/merchantService'

const SEARCH_DEBOUNCE_MS = 350

export function useMerchantsTable() {
  const [search, setSearchState] = useState('')
  const [debouncedSearch, setDebouncedSearch] = useState('')
  const [status, setStatusState] = useState<MerchantStatus | 'all'>('all')
  const [page, setPage] = useState(1)
  const [pageSize, setPageSizeState] = useState(CMS_PAGE_SIZE)
  const [items, setItems] = useState<CmsMerchant[]>([])
  const [total, setTotal] = useState(0)
  const [totalPages, setTotalPages] = useState(1)
  const [isLoading, setIsLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [revision, setRevision] = useState(0)

  useEffect(() => {
    const timer = window.setTimeout(() => {
      setDebouncedSearch(search.trim())
    }, SEARCH_DEBOUNCE_MS)
    return () => window.clearTimeout(timer)
  }, [search])

  useEffect(() => {
    let cancelled = false
    setIsLoading(true)
    const requestPage = debouncedSearch ? 1 : page
    void listMerchants({
      search: debouncedSearch,
      status,
      page: requestPage,
      pageSize,
    }).then(({ data, error: failure }) => {
      if (cancelled) return
      if (failure || !data) {
        setError(failure?.message ?? 'Chargement impossible')
      } else {
        setError(null)
        setItems(data.items)
        setTotal(data.total)
        setTotalPages(data.totalPages)
        if (data.page !== page) setPage(data.page)
      }
      setIsLoading(false)
    })
    return () => {
      cancelled = true
    }
  }, [debouncedSearch, status, page, pageSize, revision])

  const setSearch = (value: string) => {
    setSearchState(value)
    setPage(1)
  }

  const setStatus = (value: MerchantStatus | 'all') => {
    setStatusState(value)
    setPage(1)
  }

  const setPageSize = (value: number) => {
    setPageSizeState(value)
    setPage(1)
  }

  const reload = () => setRevision((n) => n + 1)

  const loadDetail = async (id: string) => {
    const { data, error: failure } = await getMerchant(id)
    if (failure || !data) {
      return {
        detail: null,
        error: failure?.message ?? 'Chargement impossible',
      }
    }
    return { detail: data, error: null }
  }

  const save = async (id: string, patch: MerchantPatch) => {
    const { error: failure } = await updateMerchant(id, patch)
    if (failure) return failure.message
    reload()
    return null
  }

  const changeStatus = async (id: string, next: MerchantStatus) => {
    const { error: failure } = await setMerchantStatus(id, next)
    if (failure) return failure.message
    reload()
    return null
  }

  return {
    search,
    setSearch,
    status,
    setStatus,
    page,
    setPage,
    pageSize,
    setPageSize,
    items,
    total,
    totalPages,
    isLoading,
    error,
    reload,
    loadDetail,
    save,
    changeStatus,
  }
}
