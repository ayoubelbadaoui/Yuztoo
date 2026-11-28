import { UserPlus } from 'lucide-react'
import { useEffect, useState } from 'react'

import { Badge } from '@/components/ui/Badge'
import { LeadEditPanel } from '@/features/leads/components/LeadEditPanel'
import type { Lead, LeadType } from '@/features/leads/domain/lead'
import {
  leadStageLabels,
  leadTypeLabels,
} from '@/features/leads/domain/lead'
import { getLeadById } from '@/features/leads/services/leadService'
import { AttachLeadMenu } from '@/features/social/components/AttachLeadMenu'
import { PlatformDot } from '@/features/social/components/PlatformTabs'
import type { SocialConversation } from '@/features/social/domain/conversation'
import {
  initialsFromName,
  platformLabel,
} from '@/features/social/domain/conversation'

type Props = {
  conversation: SocialConversation
  workspaceId: string | null
  isAttachingLead: boolean
  onCreateLead: (type: LeadType) => void
  onLinkLead: (leadId: string) => void
  onLeadChanged: () => void
}

export function ConversationHeader({
  conversation,
  workspaceId,
  isAttachingLead,
  onCreateLead,
  onLinkLead,
  onLeadChanged,
}: Props) {
  const [editing, setEditing] = useState<Lead | null>(null)
  const [isOpening, setIsOpening] = useState(false)
  const [menuOpen, setMenuOpen] = useState(false)

  useEffect(() => {
    setEditing(null)
    setMenuOpen(false)
  }, [conversation.id])

  const openLead = async () => {
    if (!workspaceId || !conversation.lead) return
    setIsOpening(true)
    const { data } = await getLeadById(workspaceId, conversation.lead.id)
    setIsOpening(false)
    if (data) setEditing(data)
  }

  return (
    <>
      <header className="flex shrink-0 items-start gap-3 border-b border-border p-3">
        <span className="relative flex size-10 shrink-0 items-center justify-center rounded-full bg-muted text-[12px] font-semibold text-muted-foreground">
          {initialsFromName(conversation.displayName)}
          <span className="absolute -bottom-0.5 -right-0.5">
            <PlatformDot platform={conversation.platform} />
          </span>
        </span>

        <div className="min-w-0 flex-1">
          <p className="truncate text-[14px] font-semibold text-foreground">
            {conversation.displayName}
          </p>
          <p className="truncate text-[12px] text-muted-foreground">
            {platformLabel(conversation.platform)} · {conversation.channelName}
            {conversation.peerName &&
            conversation.peerName !== conversation.displayName
              ? ` · Meta : ${conversation.peerName}`
              : ''}
          </p>

          <div className="relative mt-1.5 flex flex-wrap items-center gap-1.5">
            {conversation.lead ? (
              <>
                <Badge
                  tone={
                    conversation.lead.type === 'merchant'
                      ? 'primary'
                      : 'neutral'
                  }
                >
                  {leadTypeLabels[conversation.lead.type]}
                </Badge>
                <span className="text-[11px] text-muted-foreground">
                  {leadStageLabels[conversation.lead.stage]}
                  {conversation.lead.company !== '—'
                    ? ` · ${conversation.lead.company}`
                    : ''}
                </span>
                <button
                  type="button"
                  disabled={isOpening}
                  onClick={() => void openLead()}
                  className="text-[11px] font-medium text-primary hover:underline disabled:opacity-50"
                >
                  Ouvrir la fiche
                </button>
              </>
            ) : (
              <>
                <button
                  type="button"
                  disabled={isAttachingLead || !workspaceId}
                  onClick={() => setMenuOpen((open) => !open)}
                  className="inline-flex h-8 items-center gap-1.5 rounded-lg bg-primary px-2.5 text-[12px] font-medium text-primary-foreground disabled:opacity-50"
                >
                  <UserPlus className="size-3.5" strokeWidth={1.75} />
                  {isAttachingLead ? 'En cours…' : 'Ajouter comme lead'}
                </button>
                {menuOpen && workspaceId && (
                  <AttachLeadMenu
                    workspaceId={workspaceId}
                    personName={conversation.displayName}
                    isBusy={isAttachingLead}
                    onCreate={(type) => {
                      setMenuOpen(false)
                      onCreateLead(type)
                    }}
                    onLink={(leadId) => {
                      setMenuOpen(false)
                      onLinkLead(leadId)
                    }}
                    onClose={() => setMenuOpen(false)}
                  />
                )}
              </>
            )}
          </div>
        </div>
      </header>

      {editing && (
        <LeadEditPanel
          lead={editing}
          onClose={() => setEditing(null)}
          onSaved={() => {
            setEditing(null)
            onLeadChanged()
          }}
        />
      )}
    </>
  )
}
