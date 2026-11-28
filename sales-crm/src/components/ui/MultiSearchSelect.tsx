import { Check, ChevronsUpDown, Search, X } from 'lucide-react'
import { useEffect, useId, useRef, useState } from 'react'

export type MultiSearchOption = {
  id: string
  label: string
}

type Props = {
  values: string[]
  onChange: (next: string[]) => void
  /** Async loader — never dump the full catalogue into the DOM. */
  loadOptions: (query: string) => Promise<MultiSearchOption[]>
  placeholder: string
  searchPlaceholder: string
  emptyLabel: string
  /** Soft cap on selected tags shown inline before “+N”. */
  maxVisibleTags?: number
}

const DEBOUNCE_MS = 350
const LIST_CAP = 30

/**
 * Searchable multi-select for high-cardinality fields (métiers, villes…).
 * Options load on demand from the server; selected values appear as removable tags.
 */
export function MultiSearchSelect({
  values,
  onChange,
  loadOptions,
  placeholder,
  searchPlaceholder,
  emptyLabel,
  maxVisibleTags = 3,
}: Props) {
  const listId = useId()
  const root = useRef<HTMLDivElement>(null)
  const input = useRef<HTMLInputElement>(null)

  const [isOpen, setIsOpen] = useState(false)
  const [query, setQuery] = useState('')
  const [options, setOptions] = useState<MultiSearchOption[]>([])
  const [isLoading, setIsLoading] = useState(false)
  const [highlighted, setHighlighted] = useState(0)

  useEffect(() => {
    if (!isOpen) return
    input.current?.focus()
    const onPointerDown = (event: PointerEvent) => {
      if (!root.current?.contains(event.target as Node)) setIsOpen(false)
    }
    document.addEventListener('pointerdown', onPointerDown)
    return () => document.removeEventListener('pointerdown', onPointerDown)
  }, [isOpen])

  useEffect(() => {
    if (!isOpen) return
    let cancelled = false
    setIsLoading(true)
    const timer = window.setTimeout(() => {
      void loadOptions(query).then((next) => {
        if (cancelled) return
        setOptions(next.slice(0, LIST_CAP))
        setHighlighted(0)
        setIsLoading(false)
      })
    }, DEBOUNCE_MS)
    return () => {
      cancelled = true
      window.clearTimeout(timer)
    }
  }, [isOpen, query, loadOptions])

  const toggle = (id: string) => {
    onChange(
      values.includes(id)
        ? values.filter((item) => item !== id)
        : [...values, id],
    )
  }

  const visibleTags = values.slice(0, maxVisibleTags)
  const hiddenCount = Math.max(0, values.length - visibleTags.length)

  return (
    <div ref={root} className="relative w-full">
      <button
        type="button"
        onClick={() => setIsOpen((open) => !open)}
        aria-haspopup="listbox"
        aria-expanded={isOpen}
        aria-controls={listId}
        className="flex min-h-9 w-full items-center justify-between gap-2 rounded-lg border border-input bg-background px-2.5 py-1.5 text-left text-[13px] transition-colors hover:border-ring"
      >
        <span className="flex min-w-0 flex-1 flex-wrap items-center gap-1">
          {values.length === 0 && (
            <span className="text-muted-foreground">{placeholder}</span>
          )}
          {visibleTags.map((value) => (
            <span
              key={value}
              className="inline-flex max-w-[9rem] items-center gap-1 rounded-md bg-muted px-1.5 py-0.5 text-[11px] text-foreground"
            >
              <span className="truncate">{value}</span>
              <span
                role="button"
                tabIndex={-1}
                aria-label={`Retirer ${value}`}
                onClick={(event) => {
                  event.stopPropagation()
                  toggle(value)
                }}
                className="rounded p-0.5 text-muted-foreground hover:bg-background hover:text-foreground"
              >
                <X className="size-3" />
              </span>
            </span>
          ))}
          {hiddenCount > 0 && (
            <span className="rounded-md bg-muted px-1.5 py-0.5 text-[11px] text-muted-foreground">
              +{hiddenCount}
            </span>
          )}
        </span>
        <ChevronsUpDown className="size-3.5 shrink-0 text-muted-foreground" />
      </button>

      {isOpen && (
        <div className="absolute z-40 mt-1 w-full overflow-hidden rounded-lg border border-border bg-popover shadow-xl">
          <div className="flex items-center gap-2 border-b border-border px-2.5">
            <Search className="size-3.5 shrink-0 text-muted-foreground" />
            <input
              ref={input}
              value={query}
              onChange={(event) => setQuery(event.target.value)}
              onKeyDown={(event) => {
                if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
                  event.preventDefault()
                  setHighlighted((current) => {
                    const delta = event.key === 'ArrowDown' ? 1 : -1
                    return Math.max(
                      0,
                      Math.min(current + delta, options.length - 1),
                    )
                  })
                }
                if (event.key === 'Enter') {
                  event.preventDefault()
                  const option = options[highlighted]
                  if (option) toggle(option.id)
                }
                if (event.key === 'Escape') {
                  event.preventDefault()
                  setIsOpen(false)
                }
              }}
              placeholder={searchPlaceholder}
              className="h-9 w-full bg-transparent text-[13px] text-popover-foreground outline-none placeholder:text-muted-foreground"
            />
          </div>

          <ul
            id={listId}
            role="listbox"
            aria-multiselectable
            className="crm-scroll max-h-56 overflow-y-auto p-1"
          >
            {isLoading && (
              <li className="px-2 py-3 text-center text-[12px] text-muted-foreground">
                Recherche…
              </li>
            )}
            {!isLoading &&
              options.map((option, index) => {
                const selected = values.includes(option.id)
                return (
                  <li key={option.id}>
                    <button
                      type="button"
                      role="option"
                      aria-selected={selected}
                      onPointerEnter={() => setHighlighted(index)}
                      onClick={() => toggle(option.id)}
                      className={`flex w-full items-center gap-2 rounded-md px-2 py-1.5 text-left transition-colors ${
                        index === highlighted ? 'bg-accent' : ''
                      }`}
                    >
                      <span className="min-w-0 flex-1 truncate text-[13px] text-popover-foreground">
                        {option.label}
                      </span>
                      {selected && (
                        <Check className="size-3.5 shrink-0 text-primary" />
                      )}
                    </button>
                  </li>
                )
              })}
            {!isLoading && options.length === 0 && (
              <li className="px-2 py-3 text-center text-[12px] text-muted-foreground">
                {emptyLabel}
              </li>
            )}
          </ul>

          <p className="border-t border-border px-2.5 py-1.5 text-[11px] text-muted-foreground">
            Tapez pour chercher — max. {LIST_CAP} suggestions.
          </p>
        </div>
      )}
    </div>
  )
}
