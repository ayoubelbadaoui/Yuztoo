import { Check, ChevronsUpDown, Search } from 'lucide-react'
import { useEffect, useId, useMemo, useRef, useState } from 'react'

import { controlClass } from '@/components/ui/Field'
import {
  filterFrenchCities,
  frenchCities,
} from '@/features/cms-app/domain/frenchCities'

type Props = {
  id?: string
  value: string
  onChange: (city: string) => void
  disabled?: boolean
  placeholder?: string
}

function resolveCity(raw: string): string | null {
  const needle = raw.trim().toLowerCase()
  if (!needle) return ''
  const exact = frenchCities.find((city) => city.toLowerCase() === needle)
  if (exact) return exact
  const matches = filterFrenchCities(raw, 8)
  if (matches.length === 1) return matches[0]!
  return null
}

/**
 * Searchable city picker (21st-style combobox) over the Flutter frenchCities list.
 * Commits on list pick, Enter, or blur when the typed value resolves uniquely.
 */
export function CityCombobox({
  id,
  value,
  onChange,
  disabled,
  placeholder = 'Rechercher une ville…',
}: Props) {
  const listId = useId()
  const rootRef = useRef<HTMLDivElement>(null)
  const [open, setOpen] = useState(false)
  const [query, setQuery] = useState(value)
  const [activeIndex, setActiveIndex] = useState(0)

  useEffect(() => {
    if (!open) setQuery(value)
  }, [value, open])

  const commitQuery = (raw: string) => {
    const resolved = resolveCity(raw)
    if (resolved === null) {
      setQuery(value)
      return false
    }
    onChange(resolved)
    setQuery(resolved)
    return true
  }

  useEffect(() => {
    if (!open) return
    const onPointer = (event: MouseEvent) => {
      if (!rootRef.current?.contains(event.target as Node)) {
        commitQuery(query)
        setOpen(false)
      }
    }
    window.addEventListener('mousedown', onPointer)
    return () => window.removeEventListener('mousedown', onPointer)
    // eslint-disable-next-line react-hooks/exhaustive-deps -- commit current query on outside click
  }, [open, query, value])

  const options = useMemo(() => filterFrenchCities(query, 48), [query])

  useEffect(() => {
    setActiveIndex(0)
  }, [query])

  const pick = (city: string) => {
    onChange(city)
    setQuery(city)
    setOpen(false)
  }

  return (
    <div ref={rootRef} className="relative">
      <div className="flex gap-1.5">
        <div className="relative min-w-0 flex-1">
          <Search
            className="pointer-events-none absolute left-2.5 top-1/2 size-3.5 -translate-y-1/2 text-muted-foreground"
            strokeWidth={1.5}
          />
          <input
            id={id}
            type="text"
            role="combobox"
            aria-expanded={open}
            aria-controls={listId}
            aria-autocomplete="list"
            disabled={disabled}
            value={open ? query : value}
            placeholder={placeholder}
            onFocus={() => setOpen(true)}
            onChange={(event) => {
              setQuery(event.target.value)
              setOpen(true)
            }}
            onBlur={() => {
              // Let list button click land first; outside-click handler also commits.
              window.setTimeout(() => {
                if (!rootRef.current?.contains(document.activeElement)) {
                  commitQuery(query)
                  setOpen(false)
                }
              }, 120)
            }}
            onKeyDown={(event) => {
              if (event.key === 'ArrowDown') {
                event.preventDefault()
                setOpen(true)
                setActiveIndex((i) =>
                  Math.min(i + 1, Math.max(0, options.length - 1)),
                )
              } else if (event.key === 'ArrowUp') {
                event.preventDefault()
                setActiveIndex((i) => Math.max(0, i - 1))
              } else if (event.key === 'Enter') {
                event.preventDefault()
                if (open && options[activeIndex]) pick(options[activeIndex]!)
                else commitQuery(query)
                setOpen(false)
              } else if (event.key === 'Escape') {
                setOpen(false)
                setQuery(value)
              }
            }}
            className={`${controlClass} pl-8 pr-8`}
          />
          <ChevronsUpDown
            className="pointer-events-none absolute right-2.5 top-1/2 size-3.5 -translate-y-1/2 text-muted-foreground"
            strokeWidth={1.5}
          />
        </div>
        {value ? (
          <button
            type="button"
            disabled={disabled}
            onClick={() => {
              onChange('')
              setQuery('')
              setOpen(true)
            }}
            className="h-9 shrink-0 rounded-lg border border-border px-2 text-[11px] text-muted-foreground hover:bg-muted"
          >
            Effacer
          </button>
        ) : null}
      </div>

      {open && (
        <ul
          id={listId}
          role="listbox"
          className="absolute z-50 mt-1 max-h-56 w-full overflow-y-auto rounded-xl border border-border bg-card py-1 shadow-lg"
        >
          {options.length === 0 ? (
            <li className="px-3 py-2.5 text-[12px] text-muted-foreground">
              Aucune ville trouvée — choisissez dans la liste
            </li>
          ) : (
            options.map((city, index) => {
              const selected = city === value
              const active = index === activeIndex
              return (
                <li key={city} role="option" aria-selected={selected}>
                  <button
                    type="button"
                    onMouseDown={(event) => event.preventDefault()}
                    onMouseEnter={() => setActiveIndex(index)}
                    onClick={() => pick(city)}
                    className={`flex w-full items-center justify-between px-3 py-2 text-left text-[13px] ${
                      active
                        ? 'bg-accent text-accent-foreground'
                        : 'text-foreground'
                    }`}
                  >
                    <span>{city}</span>
                    {selected ? (
                      <Check
                        className="size-3.5 shrink-0 text-primary"
                        strokeWidth={2}
                      />
                    ) : null}
                  </button>
                </li>
              )
            })
          )}
        </ul>
      )}
    </div>
  )
}
