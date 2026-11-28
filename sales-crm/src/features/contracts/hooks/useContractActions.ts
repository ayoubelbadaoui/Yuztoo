import {
  declineContract,
  sendContract,
} from '@/features/contracts/services/contractService'

/** Send-for-signature and decline actions of the contract panel. */
export function useContractActions() {
  return { send: sendContract, decline: declineContract }
}
