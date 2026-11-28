import {
  markInvoicePaid,
  retryPayment,
} from '@/features/billing/services/billingService'

/** Actions on an unpaid invoice in the dunning list. */
export function useDunningActions() {
  return { markPaid: markInvoicePaid, retry: retryPayment }
}
