import { useEffect, useState } from 'react'

import type { ClientStatus, CmsClient } from '@/features/cms-app/domain/cms'
import { CMS_PAGE_SIZE } from '@/features/cms-app/domain/cms'
import {
  getClient,
  listClients,
  setClientStatus,
  updateClient,
  type ClientPatch,
} from '@/features/cms-app/services/clientService'

const SEARCH_DEBOUNCE_MS = 350

export function useClientsTable() {
  const [search, setSearchState] = useState('')
  const [debouncedSearch, setDebouncedSearch] = useState('')
  const [status, setStatusState] = useState<ClientStatus | 'all'>('all')
  const [page, setPage] = useState(1)
  const [pageSize, setPageSizeState] = useState(CMS_PAGE_SIZE)
  const [items, setItems] = useState<CmsClient[]>([])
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
    // Search results are a single page from the bridge — always request page 1.
    const requestPage = debouncedSearch ? 1 : page
    void listClients({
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

  const setStatus = (value: ClientStatus | 'all') => {
    setStatusState(value)
    setPage(1)
  }

  const setPageSize = (value: number) => {
    setPageSizeState(value)
    setPage(1)
  }

  const reload = () => setRevision((n) => n + 1)

  const loadDetail = async (id: string) => {
    const { data, error: failure } = await getClient(id)
    if (failure || !data) {
      return { detail: null, error: failure?.message ?? 'Chargement impossible' }
    }
    return { detail: data, error: null }
  }

  const save = async (id: string, patch: ClientPatch) => {
    const { error: failure } = await updateClient(id, patch)
    if (failure) return failure.message
    reload()
    return null
  }

  const changeStatus = async (id: string, next: ClientStatus) => {
    const { error: failure } = await setClientStatus(id, next)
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
