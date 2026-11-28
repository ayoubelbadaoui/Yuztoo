import {
  convertToLead,
  setMessageStatus,
} from '@/features/inbox/services/inboxService'

/** Convert-to-lead and status actions of an inbox message. */
export function useMessageActions() {
  return { convertToLead, setStatus: setMessageStatus }
}
