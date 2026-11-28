import { useCallback, useEffect, useMemo, useState } from 'react'

import { useAuth } from '@/features/auth/hooks/useAuth'
import type { LeadType } from '@/features/leads/domain/lead'
import { getLeadById } from '@/features/leads/services/leadService'
import type {
  PlatformFilter,
  SocialConversation,
  SocialMessage,
} from '@/features/social/domain/conversation'
import {
  createLeadFromConversation,
  getConversations,
  getMessages,
  linkConversationLead,
  markRead,
  sendMessage,
  subscribeToWorkspaceMessages,
} from '@/features/social/services/socialInboxService'

export function useSocialInbox() {
  const { session } = useAuth()
  const workspaceId = session?.activeWorkspaceId ?? null

  const [conversations, setConversations] = useState<SocialConversation[]>([])
  const [selectedId, setSelectedId] = useState<string | null>(null)
  const [messages, setMessages] = useState<SocialMessage[]>([])
  const [platform, setPlatform] = useState<PlatformFilter>('all')
  const [search, setSearch] = useState('')
  const [error, setError] = useState<Error | null>(null)
  const [isLoading, setIsLoading] = useState(true)
  const [isSending, setIsSending] = useState(false)
  const [isAttachingLead, setIsAttachingLead] = useState(false)

  const loadConversations = useCallback(async () => {
    if (!workspaceId) {
      setConversations([])
      setIsLoading(false)
      return
    }
    const { data, error: failure } = await getConversations(workspaceId)
    setConversations(data ?? [])
    setError(failure)
    setIsLoading(false)
  }, [workspaceId])

  const loadMessages = useCallback(async (conversationId: string | null) => {
    if (!conversationId) {
      setMessages([])
      return
    }
    const { data } = await getMessages(conversationId)
    setMessages(data ?? [])
  }, [])

  useEffect(() => {
    void loadConversations()
  }, [loadConversations])

  useEffect(() => {
    void loadMessages(selectedId)
  }, [loadMessages, selectedId])

  useEffect(() => {
    if (!workspaceId) return
    return subscribeToWorkspaceMessages(workspaceId, () => {
      void loadConversations()
      void loadMessages(selectedId)
    })
  }, [workspaceId, loadConversations, loadMessages, selectedId])

  const select = useCallback(
    async (conversationId: string) => {
      setSelectedId(conversationId)
      await markRead(conversationId)
      void loadConversations()
    },
    [loadConversations],
  )

  const send = useCallback(
    async (text: string) => {
      if (!selectedId) return
      setIsSending(true)
      const { error: failure } = await sendMessage(selectedId, text)
      setError(failure)
      setIsSending(false)
      if (!failure) {
        await loadMessages(selectedId)
        void loadConversations()
      }
    },
    [selectedId, loadConversations, loadMessages],
  )

  const createLead = useCallback(
    async (type: LeadType = 'client') => {
      if (!workspaceId || !selectedId) return
      const conversation = conversations.find((item) => item.id === selectedId)
      if (!conversation || conversation.lead) return
      setIsAttachingLead(true)
      const { data, error: failure } = await createLeadFromConversation(
        workspaceId,
        conversation,
        type,
      )
      setIsAttachingLead(false)
      if (failure) {
        setError(failure)
        return
      }
      if (data) {
        setConversations((current) =>
          current.map((item) =>
            item.id === selectedId
              ? {
                  ...item,
                  lead: data,
                  displayName: data.name,
                }
              : item,
          ),
        )
      }
      void loadConversations()
    },
    [conversations, loadConversations, selectedId, workspaceId],
  )

  const linkLead = useCallback(
    async (leadId: string) => {
      if (!workspaceId || !selectedId) return
      const conversation = conversations.find((item) => item.id === selectedId)
      if (!conversation || conversation.lead) return
      setIsAttachingLead(true)
      const linked = await linkConversationLead(
        workspaceId,
        selectedId,
        leadId,
      )
      if (linked.error) {
        setIsAttachingLead(false)
        setError(linked.error)
        return
      }
      const { data: lead } = await getLeadById(workspaceId, leadId)
      setIsAttachingLead(false)
      if (lead) {
        setConversations((current) =>
          current.map((item) =>
            item.id === selectedId
              ? {
                  ...item,
                  lead: {
                    id: lead.id,
                    name: lead.name,
                    company: lead.company,
                    type: lead.type,
                    stage: lead.stage,
                    instagram: lead.instagram,
                  },
                  displayName: lead.name,
                }
              : item,
          ),
        )
      }
      void loadConversations()
    },
    [conversations, loadConversations, selectedId, workspaceId],
  )

  const selected =
    conversations.find((conversation) => conversation.id === selectedId) ??
    null

  const query = search.trim().toLowerCase()
  const visible = useMemo(() => {
    return conversations.filter((conversation) => {
      if (platform !== 'all' && conversation.platform !== platform) return false
      if (!query) return true
      const haystack = [
        conversation.displayName,
        conversation.peerName ?? '',
        conversation.channelName,
        conversation.lead?.company ?? '',
        conversation.lastPreview ?? '',
      ]
        .join(' ')
        .toLowerCase()
      return haystack.includes(query)
    })
  }, [conversations, platform, query])

  return {
    workspaceId,
    conversations,
    visible,
    selected,
    messages,
    platform,
    setPlatform,
    search,
    setSearch,
    isLoading,
    isSending,
    isAttachingLead,
    error,
    select,
    send,
    createLead,
    linkLead,
    reload: loadConversations,
  }
}
