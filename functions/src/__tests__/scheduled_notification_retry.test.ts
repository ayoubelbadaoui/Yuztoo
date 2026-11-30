import {
  SCHEDULED_NOTIF_MAX_ATTEMPTS,
  dispositionAfterScheduledNotifError,
  dispositionForStaleProcessing,
} from "../scheduled_notification_retry";

describe("dispositionAfterScheduledNotifError", () => {
  test("before fan-out, under max attempts → retry pending", () => {
    expect(
      dispositionAfterScheduledNotifError({
        fanoutStarted: false,
        attempts: 1,
      })
    ).toEqual({ action: "retry_pending" });
    expect(
      dispositionAfterScheduledNotifError({
        fanoutStarted: false,
        attempts: SCHEDULED_NOTIF_MAX_ATTEMPTS - 1,
      })
    ).toEqual({ action: "retry_pending" });
  });

  test("before fan-out, at max attempts → fail", () => {
    expect(
      dispositionAfterScheduledNotifError({
        fanoutStarted: false,
        attempts: SCHEDULED_NOTIF_MAX_ATTEMPTS,
      })
    ).toEqual({ action: "fail", reason: "pre_fanout_exhausted" });
  });

  test("after fan-out → always fail, never pending", () => {
    expect(
      dispositionAfterScheduledNotifError({
        fanoutStarted: true,
        attempts: 1,
      })
    ).toEqual({ action: "fail", reason: "partial_or_post_fanout" });
    expect(
      dispositionAfterScheduledNotifError({
        fanoutStarted: true,
        attempts: 99,
      })
    ).toEqual({ action: "fail", reason: "partial_or_post_fanout" });
  });
});

describe("dispositionForStaleProcessing", () => {
  test("young processing → noop", () => {
    expect(
      dispositionForStaleProcessing({
        fanoutStarted: false,
        attempts: 1,
        processingAgeMs: 60_000,
      })
    ).toEqual({ action: "noop" });
  });

  test("stale, no fan-out, under max → retry", () => {
    expect(
      dispositionForStaleProcessing({
        fanoutStarted: false,
        attempts: 1,
        processingAgeMs: 13 * 60 * 1000,
      })
    ).toEqual({ action: "retry_pending" });
  });

  test("stale after fan-out → fail", () => {
    expect(
      dispositionForStaleProcessing({
        fanoutStarted: true,
        attempts: 1,
        processingAgeMs: 13 * 60 * 1000,
      })
    ).toEqual({ action: "fail", reason: "stale_processing_after_fanout" });
  });

  test("stale, no fan-out, exhausted → fail", () => {
    expect(
      dispositionForStaleProcessing({
        fanoutStarted: false,
        attempts: SCHEDULED_NOTIF_MAX_ATTEMPTS,
        processingAgeMs: 13 * 60 * 1000,
      })
    ).toEqual({ action: "fail", reason: "stale_processing_exhausted" });
  });
});
