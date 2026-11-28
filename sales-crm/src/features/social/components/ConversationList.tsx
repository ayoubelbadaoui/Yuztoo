import { Badge } from '@/components/ui/Badge'
import { leadTypeLabels } from '@/features/leads/domain/lead'
import { PlatformDot } from '@/features/social/components/PlatformTabs'
import type { SocialConversation } from '@/features/social/domain/conversation'
import { initialsFromName } from '@/features/social/domain/conversation'

type Props = {
  conversations: SocialConversation[]
  selectedId: string | null
  onSelect: (id: string) => void
  emptyLabel: string
}

function formatTime(iso: string): string {
  const date = new Date(iso)
  const now = new Date()
  const sameDay =
    date.getFullYear() === now.getFullYear() &&
    date.getMonth() === now.getMonth() &&
    date.getDate() === now.getDate()
  if (sameDay) {
    return date.toLocaleTimeString('fr-FR', {
      hour: '2-digit',
      minute: '2-digit',
    })
  }
  return date.toLocaleDateString('fr-FR', {
    day: '2-digit',
    month: 'short',
  })
}

export function ConversationList({
  conversations,
  selectedId,
  onSelect,
  emptyLabel,
}: Props) {
  if (conversations.length === 0) {
    return (
      <p className="p-4 text-[13px] text-muted-foreground">{emptyLabel}</p>
    )
  }

  return (
    <ul className="flex min-h-0 flex-col gap-0.5 overflow-y-auto p-1.5">
      {conversations.map((conversation) => {
        const active = conversation.id === selectedId
        const unread = conversation.unread > 0
        return (
          <li key={conversation.id}>
            <button
              type="button"
              onClick={() => onSelect(conversation.id)}
              aria-current={active}
              className={`flex w-full gap-2.5 rounded-lg px-2 py-2 text-left transition-colors ${
                active ? 'bg-accent' : 'hover:bg-muted/60'
              }`}
            >
              <span className="relative mt-0.5 flex size-9 shrink-0 items-center justify-center rounded-full bg-muted text-[11px] font-semibold text-muted-foreground">
                {initialsFromName(conversation.displayName)}
                <span className="absolute -bottom-0.5 -right-0.5">
                  <PlatformDot platform={conversation.platform} />
                </span>
              </span>

              <span className="min-w-0 flex-1">
                <span className="flex items-center gap-2">
                  <span
                    className={`min-w-0 flex-1 truncate text-[13px] ${
                      unread
                        ? 'font-semibold text-foreground'
                        : 'font-medium text-foreground'
                    }`}
                  >
                    {conversation.displayName}
                  </span>
                  <span className="shrink-0 text-[11px] tabular-nums text-muted-foreground">
                    {formatTime(conversation.lastMessageAt)}
                  </span>
                </span>

                <span className="mt-0.5 flex items-center gap-1.5">
                  {conversation.lead ? (
                    <Badge
                      tone={
                        conversation.lead.type === 'merchant'
                          ? 'primary'
                          : 'neutral'
                      }
                    >
                      {leadTypeLabels[conversation.lead.type]}
                    </Badge>
                  ) : (
                    <span className="rounded-md border border-dashed border-border px-1.5 py-0.5 text-[10px] text-muted-foreground">
                      Sans lead
                    </span>
                  )}
                  <span className="min-w-0 flex-1 truncate text-[11px] text-muted-foreground">
                    {conversation.lead?.company &&
                    conversation.lead.company !== '—'
                      ? conversation.lead.company
                      : conversation.channelName}
                  </span>
                  {unread && (
                    <span className="shrink-0 rounded-full bg-primary px-1.5 text-[10px] font-semibold tabular-nums text-primary-foreground">
                      {conversation.unread}
                    </span>
                  )}
                </span>

                {conversation.lastPreview && (
                  <span
                    className={`mt-0.5 line-clamp-1 text-[12px] ${
                      unread
                        ? 'font-medium text-foreground/80'
                        : 'text-muted-foreground'
                    }`}
                  >
                    {conversation.lastPreview}
                  </span>
                )}
              </span>
            </button>
          </li>
        )
      })}
    </ul>
  )
}
