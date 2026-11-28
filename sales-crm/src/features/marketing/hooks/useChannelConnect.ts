import {
  disconnectChannel,
  startMetaConnect,
} from '@/features/marketing/services/metaConnectService'

/** Connect (Meta OAuth start) and disconnect actions of the channels page. */
export function useChannelConnect() {
  return { startMetaConnect, disconnectChannel }
}
