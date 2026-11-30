/**
 * Retry / fail policy for processScheduledNotifications.
 *
 * Once follower inbox writes have started, the job must never return to
 * `pending` — that caused duplicate pushes on the next 5-minute tick.
 */

export const SCHEDULED_NOTIF_MAX_ATTEMPTS = 3;

/** processing docs older than this are considered stuck (function timeout / kill). */
export const STALE_PROCESSING_MS = 12 * 60 * 1000;

export type ScheduledNotifFailureDisposition =
  | { action: "retry_pending" }
  | { action: "fail"; reason: string };

export function dispositionAfterScheduledNotifError(args: {
  fanoutStarted: boolean;
  attempts: number;
  maxAttempts?: number;
}): ScheduledNotifFailureDisposition {
  const max = args.maxAttempts ?? SCHEDULED_NOTIF_MAX_ATTEMPTS;
  if (args.fanoutStarted) {
    return { action: "fail", reason: "partial_or_post_fanout" };
  }
  if (args.attempts >= max) {
    return { action: "fail", reason: "pre_fanout_exhausted" };
  }
  return { action: "retry_pending" };
}

export function dispositionForStaleProcessing(args: {
  fanoutStarted: boolean;
  attempts: number;
  processingAgeMs: number;
  staleAfterMs?: number;
  maxAttempts?: number;
}): ScheduledNotifFailureDisposition | { action: "noop" } {
  const staleAfter = args.staleAfterMs ?? STALE_PROCESSING_MS;
  if (args.processingAgeMs < staleAfter) {
    return { action: "noop" };
  }
  if (args.fanoutStarted) {
    return { action: "fail", reason: "stale_processing_after_fanout" };
  }
  const max = args.maxAttempts ?? SCHEDULED_NOTIF_MAX_ATTEMPTS;
  if (args.attempts >= max) {
    return { action: "fail", reason: "stale_processing_exhausted" };
  }
  return { action: "retry_pending" };
}
