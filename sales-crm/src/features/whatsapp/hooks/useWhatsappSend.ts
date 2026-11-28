import {
  sendTemplate,
  sendText,
} from '@/features/whatsapp/services/whatsappService'

/** Free-text and template sends of a WhatsApp conversation. */
export function useWhatsappSend() {
  return { sendText, sendTemplate }
}
