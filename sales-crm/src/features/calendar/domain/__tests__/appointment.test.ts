import { describe, expect, it } from 'vitest'

import type { Appointment } from '@/features/calendar/domain/appointment'
import { groupByDay } from '@/features/calendar/domain/appointment'

const at = (id: string, start: string) =>
  ({ id, start, durationMin: 30 }) as Appointment

describe('groupByDay', () => {
  const monday = new Date(2026, 10, 23)
  const tuesday = new Date(2026, 10, 24)

  it('puts each appointment under its own day, in the given order', () => {
    const list = [
      at('a', new Date(2026, 10, 23, 9).toISOString()),
      at('b', new Date(2026, 10, 24, 14).toISOString()),
      at('c', new Date(2026, 10, 23, 16).toISOString()),
    ]
    const grouped = groupByDay(list, [monday, tuesday])

    expect(grouped.get(monday.toDateString())?.map((a) => a.id)).toEqual(['a', 'c'])
    expect(grouped.get(tuesday.toDateString())?.map((a) => a.id)).toEqual(['b'])
  })

  it('keeps an empty list for a day with nothing, and ignores other days', () => {
    const list = [at('x', new Date(2026, 10, 30, 10).toISOString())]
    const grouped = groupByDay(list, [monday])

    expect([...grouped.keys()]).toEqual([monday.toDateString()])
    expect(grouped.get(monday.toDateString())).toEqual([])
  })
})
