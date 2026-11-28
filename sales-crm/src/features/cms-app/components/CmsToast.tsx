import { useEffect } from 'react'
import { Check } from 'lucide-react'

type Props = {
  message: string | null
  onDismiss: () => void
  durationMs?: number
}

/** Success-only flash — mount only after a confirmed write. */
export function CmsToast({ message, onDismiss, durationMs = 3200 }: Props) {
  useEffect(() => {
    if (!message) return
    const timer = window.setTimeout(onDismiss, durationMs)
    return () => window.clearTimeout(timer)
  }, [message, onDismiss, durationMs])

  if (!message) return null

  return (
    <div
      role="status"
      className="fixed bottom-6 left-1/2 z-50 flex -translate-x-1/2 items-center gap-2 rounded-xl border border-emerald-500/30 bg-emerald-600 px-4 py-2.5 text-[13px] font-medium text-white shadow-lg"
    >
      <Check className="size-4 shrink-0" strokeWidth={2.5} />
      {message}
    </div>
  )
}
