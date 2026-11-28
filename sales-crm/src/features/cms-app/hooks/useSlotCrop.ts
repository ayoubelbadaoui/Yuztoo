import { cropImageToSlot } from '@/features/cms-app/services/cmsMediaService'

/**
 * Gives the media editor its crop action without importing the service.
 * The crop itself (canvas, encoding) stays in `cmsMediaService`.
 */
export function useSlotCrop() {
  return { cropToSlot: cropImageToSlot }
}
