import { useCallback, useEffect, useMemo, useState } from 'react'

import { useAuth } from '@/features/auth/hooks/useAuth'
import type { CalendarEntry } from '@/features/marketing/services/marketingService'
import { getCalendarEntries } from '@/features/marketing/services/marketingService'
import { monthGridDays, startOfDay } from '@/lib/dates'

export type CalendarStatusFilter =
  | 'all'
  | 'pending'
  | 'published'
  | 'failed'

export function useContentCalendar() {
  const { session } = useAuth()
  const workspaceId = session?.activeWorkspaceId ?? null

  const [anchor, setAnchor] = useState(() => new Date())
  const [selectedDay, setSelectedDay] = useState(() => startOfDay(new Date()))
  const [statusFilter, setStatusFilter] =
    useState<CalendarStatusFilter>('all')
  const [entries, setEntries] = useState<CalendarEntry[]>([])
  const [error, setError] = useState<Error | null>(null)
  const [isLoading, setIsLoading] = useState(true)
  const [revision, setRevision] = useState(0)

  const days = useMemo(() => monthGridDays(anchor), [anchor])
  const rangeFrom = days[0]
  const rangeTo = days[days.length - 1]

  const load = useCallback(async () => {
    if (!workspaceId || !rangeFrom || !rangeTo) {
      setEntries([])
      setIsLoading(false)
      return
    }
    setIsLoading(true)
    const fromIso = startOfDay(rangeFrom).toISOString()
    const to = new Date(rangeTo)
    to.setHours(23, 59, 59, 999)
    const { data, error: failure } = await getCalendarEntries(
      workspaceId,
      fromIso,
      to.toISOString(),
    )
    if (failure) {
      setError(failure)
      setEntries([])
    } else {
      setError(null)
      setEntries(data ?? [])
    }
    setIsLoading(false)
  }, [rangeFrom, rangeTo, workspaceId])

  useEffect(() => {
    void load()
  }, [load, revision])

  const shiftMonth = (offset: number) => {
    const next = new Date(anchor.getFullYear(), anchor.getMonth() + offset, 1)
    setAnchor(next)
    setSelectedDay(startOfDay(next))
  }

  const goToday = () => {
    const now = new Date()
    setAnchor(now)
    setSelectedDay(startOfDay(now))
  }

  const filtered = useMemo(() => {
    if (statusFilter === 'all') return entries
    if (statusFilter === 'pending') {
      return entries.filter(
        (entry) =>
          entry.runStatus === 'pending' || entry.runStatus === 'publishing',
      )
    }
    if (statusFilter === 'published') {
      return entries.filter((entry) => entry.runStatus === 'published')
    }
    return entries.filter(
      (entry) =>
        entry.runStatus === 'failed' || entry.runStatus === 'partial',
    )
  }, [entries, statusFilter])

  const entriesOnDay = useCallback(
    (day: Date) =>
      filtered.filter((entry) => {
        const when = new Date(entry.runAt)
        return (
          when.getFullYear() === day.getFullYear() &&
          when.getMonth() === day.getMonth() &&
          when.getDate() === day.getDate()
        )
      }),
    [filtered],
  )

  const selectedEntries = entriesOnDay(selectedDay)

  const monthStats = useMemo(() => {
    const inMonth = filtered.filter((entry) => {
      const when = new Date(entry.runAt)
      return (
        when.getMonth() === anchor.getMonth() &&
        when.getFullYear() === anchor.getFullYear()
      )
    })
    return {
      total: inMonth.length,
      pending: inMonth.filter(
        (entry) =>
          entry.runStatus === 'pending' || entry.runStatus === 'publishing',
      ).length,
      published: inMonth.filter((entry) => entry.runStatus === 'published')
        .length,
      failed: inMonth.filter(
        (entry) =>
          entry.runStatus === 'failed' || entry.runStatus === 'partial',
      ).length,
    }
  }, [anchor, filtered])

  return {
    workspaceId,
    anchor,
    days,
    selectedDay,
    setSelectedDay,
    statusFilter,
    setStatusFilter,
    entries: filtered,
    entriesOnDay,
    selectedEntries,
    monthStats,
    error,
    isLoading,
    shiftMonth,
    goToday,
    reload: () => setRevision((current) => current + 1),
  }
}
