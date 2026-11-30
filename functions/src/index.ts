import * as admin from "firebase-admin";
import * as functions from "firebase-functions";
import {
  AUTO_NOTIFICATION_TRIGGERS,
  autoNotificationSegmentMatches,
  compareNotificationsBySpecificity,
  filterEnabledNotificationsForTrigger,
  isMerchantAutoNotificationsEnabled,
  parisCalendarDayFromDate,
  resolveMerchantPublicName,
  shouldSendBirthdayThisYear,
  shouldSendConnectionAnniversary,
  shouldSendInactiveReturn,
} from "./auto_notification_core";
import {
  isInsidePassageCooldown,
  isPassageSessionAutoConfirmed,
  merchantPassageValidationIsAutomatic,
  parisYearMonth,
  passageValidatedNotification,
  resolvePassageProgram,
  rewardUnlockedNotification,
  visitRewardJustUnlocked,
} from "./passage_auto_confirm_core";
import {
  isOverWeeklyNotificationQuota,
  NOTIFICATION_QUOTA_WINDOW_MS,
} from "./notification_quota_core";
import { merchantCityKeys, sameKeys } from "./merchant_city_keys_core";
import {
  manualSegmentOf,
  SegmentsUnavailableError,
  segmentFor,
  segmentFromLoyaltyRow,
  SegmentThresholds,
  thresholdsFromGratificationConfig,
} from "./client_segment_core";
import {
  SCHEDULED_NOTIF_MAX_ATTEMPTS,
  STALE_PROCESSING_MS,
  dispositionAfterScheduledNotifError,
  dispositionForStaleProcessing,
} from "./scheduled_notification_retry";

admin.initializeApp();

const db = admin.firestore();
const messaging = admin.messaging();
const FieldPath = admin.firestore.FieldPath;

// ─── helpers ──────────────────────────────────────────────────────────────────

/**
 * Process an array of items with a bounded concurrency limit.
 * Prevents spawning thousands of simultaneous Firestore reads (G8 fix).
 */
async function processInChunks<T>(
  items: T[],
  concurrency: number,
  fn: (item: T) => Promise<void>
): Promise<void> {
  for (let i = 0; i < items.length; i += concurrency) {
    await Promise.all(items.slice(i, i + concurrency).map(fn));
  }
}

/** FCM token at `users/{userId}/push_tokens/device`. */
async function getUserDeviceFcmToken(userId: string): Promise<string | null> {
  if (!userId) return null;
  const tokenDoc = await db
    .collection("users")
    .doc(userId)
    .collection("push_tokens")
    .doc("device")
    .get();
  if (!tokenDoc.exists) return null;
  const fcmToken: string | undefined = tokenDoc.data()?.fcm_token;
  return fcmToken?.trim() ? fcmToken : null;
}

/** High-priority visible push (passage validation, merchant alerts). */
async function sendHighPriorityAlertPush(
  token: string,
  title: string,
  body: string,
  data: Record<string, string>
): Promise<void> {
  const message: admin.messaging.Message = {
    token,
    notification: { title, body },
    data,
    android: {
      priority: "high",
      notification: {
        channelId: "yuztoo_promo_v2",
        priority: "high",
        defaultSound: true,
      },
    },
    apns: {
      headers: {
        "apns-priority": "10",
        "apns-push-type": "alert",
      },
      payload: {
        aps: {
          sound: "default",
          "content-available": 1,
        },
      },
    },
  };
  await messaging.send(message);
}

/** In-app inbox doc → [onNotificationCreated] sends the FCM push. */
async function writeClientInAppNotification(
  clientId: string,
  fields: {
    merchantId: string;
    merchantName: string;
    type: string;
    title: string;
    body: string;
  }
): Promise<void> {
  await db
    .collection("users")
    .doc(clientId)
    .collection("notifications")
    .add({
      client_id: clientId,
      merchant_id: fields.merchantId,
      merchant_name: fields.merchantName,
      type: fields.type,
      title: fields.title,
      body: fields.body,
      is_read: false,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    });
}

/**
 * Delete every Firestore doc in a collection group whose document id equals
 * [uid] (e.g. path …/loyalty_clients/{uid} under any merchant). Catches merchants
 * the user unfollowed after data was written — followed_merchants alone is incomplete.
 */
async function deleteCollectionGroupDocsWhereIdEquals(
  collectionId: string,
  uid: string
): Promise<void> {
  try {
    const snap = await db
      .collectionGroup(collectionId)
      .where(FieldPath.documentId(), "==", uid)
      .get();
    await processInChunks(snap.docs, 24, async (doc) => {
      try {
        await doc.ref.delete();
      } catch (e) {
        functions.logger.warn(
          `purgeAccount: delete ${collectionId} doc failed`,
          { uid, path: doc.ref.path, error: e }
        );
      }
    });
  } catch (e) {
    functions.logger.error(
      `purgeAccount: collectionGroup ${collectionId} query/delete failed`,
      { uid, error: e }
    );
  }
}

/** Merchant-scoped loyalty docs keyed by client uid (doc id = uid). */
const MERCHANT_CLIENT_SUBCOLLECTIONS = [
  "loyalty_clients",
  "pending_clients",
  "active_validations",
  "clients",
] as const;

/**
 * Fallback when collection-group-by-document-id queries fail (missing index).
 * Deletes known paths for merchants the user still follows / followed.
 */
async function deleteMerchantClientDocsForUidViaFollows(uid: string): Promise<void> {
  const merchantIds = new Set<string>();
  try {
    const followedSnap = await db
      .collection("users")
      .doc(uid)
      .collection("followed_merchants")
      .get();
    for (const doc of followedSnap.docs) {
      merchantIds.add(doc.id);
    }
  } catch (e) {
    functions.logger.warn("purgeAccount: followed_merchants read failed", {
      uid,
      error: e,
    });
  }

  try {
    const userDoc = await db.collection("users").doc(uid).get();
    const ownMerchantId = (userDoc.data()?.merchant_id as string | undefined)?.trim();
    if (ownMerchantId) merchantIds.add(ownMerchantId);
  } catch (e) {
    functions.logger.warn("purgeAccount: user doc read for merchant_id failed", {
      uid,
      error: e,
    });
  }

  await processInChunks(Array.from(merchantIds), 12, async (merchantId) => {
    for (const sub of MERCHANT_CLIENT_SUBCOLLECTIONS) {
      try {
        await db
          .collection("merchants")
          .doc(merchantId)
          .collection(sub)
          .doc(uid)
          .delete();
      } catch (e) {
        functions.logger.warn("purgeAccount: merchant client doc delete failed", {
          uid,
          merchantId,
          sub,
          error: e,
        });
      }
    }
  });
}

async function deleteAllMerchantClientFootprintForUid(uid: string): Promise<void> {
  for (const collectionId of MERCHANT_CLIENT_SUBCOLLECTIONS) {
    await deleteCollectionGroupDocsWhereIdEquals(collectionId, uid);
  }
  await deleteMerchantClientDocsForUidViaFollows(uid);
}

/** Best-effort wipe of all Storage objects under a path prefix. */
async function deleteStoragePrefix(prefix: string): Promise<void> {
  if (!prefix.endsWith("/")) {
    prefix = `${prefix}/`;
  }
  try {
    const bucket = admin.storage().bucket();
    await bucket.deleteFiles({ prefix });
  } catch (e) {
    functions.logger.warn("purgeAccount: storage deleteFiles failed", {
      prefix,
      error: e,
    });
  }
}

/**
 * Fetch enabled auto_notifications for a merchant matching a trigger (canonical
 * or legacy alias). Single-field query — no composite index on (is_enabled, trigger).
 */
async function getEnabledNotifications(
  merchantId: string,
  trigger: string
): Promise<admin.firestore.QueryDocumentSnapshot[]> {
  const snap = await db
    .collection("merchants")
    .doc(merchantId)
    .collection("auto_notifications")
    .where("is_enabled", "==", true)
    .get();
  return filterEnabledNotificationsForTrigger(snap.docs, trigger);
}

/**
 * Return all follower UIDs for a merchant (collection-group query).
 */
async function getFollowerIds(merchantId: string): Promise<string[]> {
  const snap = await db
    .collectionGroup("followed_merchants")
    .where("merchant_id", "==", merchantId)
    .get();
  return snap.docs
    .map((d) => d.ref.parent.parent?.id ?? "")
    .filter((id) => id !== "");
}

// ─── auto-notification idempotency log ────────────────────────────────────────
//
// Per-merchant stable record of which auto-notifications already fired for a
// given client this year. The legacy idempotency was stored on the follow doc
// (`users/{uid}/followed_merchants/{merchantId}.last_birthday_auto_year`),
// which got wiped whenever a client unfollowed and re-followed — letting them
// receive the same birthday notif twice the same year by toggling the follow.
//
// Schema (admin-only, no client rule needed since rules-v2 deny-by-default):
//   /merchants/{merchantId}/auto_notification_log/{clientId}
//     {
//       last_birthday_year:               number,
//       last_birthday_at:                 Timestamp,
//       last_connection_anniversary_year: number,
//       last_connection_anniversary_at:   Timestamp,
//     }
//
// Reads always consider BOTH the new log doc AND the legacy follow-doc field
// and take the max — so existing data survives the migration with zero loss
// and an in-flight retry doesn't double-send.

function autoNotificationLogRef(
  merchantId: string,
  clientId: string
): admin.firestore.DocumentReference {
  return db
    .collection("merchants")
    .doc(merchantId)
    .collection("auto_notification_log")
    .doc(clientId);
}

async function getLastBirthdayYearSent(
  merchantId: string,
  clientId: string,
  followData: Record<string, unknown>
): Promise<number | undefined> {
  const legacyYear = followData.last_birthday_auto_year as number | undefined;
  const logSnap = await autoNotificationLogRef(merchantId, clientId).get();
  const logYear = logSnap.exists
    ? (logSnap.data()?.last_birthday_year as number | undefined)
    : undefined;
  if (legacyYear === undefined && logYear === undefined) return undefined;
  if (legacyYear === undefined) return logYear;
  if (logYear === undefined) return legacyYear;
  return Math.max(legacyYear, logYear);
}

async function recordBirthdaySent(
  merchantId: string,
  clientId: string,
  year: number,
  followRef: admin.firestore.DocumentReference
): Promise<void> {
  // Mirror the year to the stable log doc + the legacy follow-doc field so
  // any code path still reading the legacy location continues to work.
  await Promise.all([
    autoNotificationLogRef(merchantId, clientId).set(
      {
        last_birthday_year: year,
        last_birthday_at: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    ),
    followRef.set(
      { last_birthday_auto_year: year },
      { merge: true }
    ),
  ]);
}

async function getLastConnectionAnniversaryYearSent(
  merchantId: string,
  clientId: string,
  followData: Record<string, unknown>
): Promise<number | undefined> {
  const legacyYear = followData.last_connection_anniversary_year as
    | number
    | undefined;
  const logSnap = await autoNotificationLogRef(merchantId, clientId).get();
  const logYear = logSnap.exists
    ? (logSnap.data()?.last_connection_anniversary_year as number | undefined)
    : undefined;
  if (legacyYear === undefined && logYear === undefined) return undefined;
  if (legacyYear === undefined) return logYear;
  if (logYear === undefined) return legacyYear;
  return Math.max(legacyYear, logYear);
}

async function recordConnectionAnniversarySent(
  merchantId: string,
  clientId: string,
  year: number,
  followRef: admin.firestore.DocumentReference
): Promise<void> {
  await Promise.all([
    autoNotificationLogRef(merchantId, clientId).set(
      {
        last_connection_anniversary_year: year,
        last_connection_anniversary_at:
          admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    ),
    followRef.set(
      { last_connection_anniversary_year: year },
      { merge: true }
    ),
  ]);
}

// ─── Loyalty bon helpers ─────────────────────────────────────────────────────
//
// Persisted reward bons live at users/{clientId}/loyalty_bons/{bonId}. Schema:
//   merchant_id, kind ('welcome' | 'milestone'), description (snapshotted),
//   issued_at, valid_until_at (nullable — null = evergreen), redeemed_at,
//   notified_expiring_at, notified_expired_at.
// Welcome bons use a deterministic ID (`welcome_${merchantId}`) so issuance is
// naturally idempotent across CF retries. Milestone bons use random IDs but
// the issuer pre-checks for an active (unredeemed) one before creating.

/**
 * Compute valid_until_at from a merchant's loyalty config.
 * Returns null when the merchant has not enabled validity (evergreen bon).
 *
 * Exported so unit tests can verify the (config) → (timestamp | null)
 * mapping without spinning up Firestore.
 */
export function computeBonValidUntil(
  loyaltyConfig: Record<string, unknown> | undefined
): admin.firestore.Timestamp | null {
  if (!loyaltyConfig) return null;
  const enabled = Boolean(loyaltyConfig.reward_validity_enabled);
  const days = Number(loyaltyConfig.reward_validity_days ?? 0);
  if (!enabled || !Number.isFinite(days) || days <= 0) return null;
  const ms = Date.now() + days * 24 * 60 * 60 * 1000;
  return admin.firestore.Timestamp.fromMillis(ms);
}

/**
 * Issue a welcome bon doc when a client first appears in a merchant's
 * loyalty_clients (first_visit_at). Idempotent: deterministic ID +
 * existence check. No-op when the merchant has no welcome gift configured.
 */
async function issueWelcomeBonIfEligible(
  clientId: string,
  merchantId: string,
  merchantData: Record<string, unknown>
): Promise<void> {
  const welcomeGift = String(
    merchantData.welcome_gift_description ?? ""
  ).trim();
  if (welcomeGift.length === 0) return;
  const bonId = `welcome_${merchantId}`;
  const ref = db
    .collection("users")
    .doc(clientId)
    .collection("loyalty_bons")
    .doc(bonId);
  try {
    const existing = await ref.get();
    if (existing.exists) return;
    const loyaltyConfig =
      (merchantData.loyalty_program as Record<string, unknown>) ?? {};
    const validUntil = computeBonValidUntil(loyaltyConfig);
    await ref.set({
      merchant_id: merchantId,
      kind: "welcome",
      description: welcomeGift,
      issued_at: admin.firestore.FieldValue.serverTimestamp(),
      valid_until_at: validUntil,
      redeemed_at: null,
      notified_expiring_at: null,
      notified_expired_at: null,
    });
  } catch (e) {
    functions.logger.warn("issueWelcomeBon failed", {
      clientId,
      merchantId,
      error: e,
    });
  }
}

/**
 * Issue a milestone bon doc when a client crosses the threshold AND there
 * is no other active (unredeemed) milestone bon for this client+merchant
 * pair. The latter constraint avoids duplicates if the trigger fires twice
 * (CF retry, write amplification, etc.).
 */
async function issueMilestoneBonIfEligible(
  clientId: string,
  merchantId: string,
  merchantData: Record<string, unknown>
): Promise<void> {
  const ref = db
    .collection("users")
    .doc(clientId)
    .collection("loyalty_bons");
  try {
    // Active (unredeemed) milestone bon for this merchant?
    const existing = await ref
      .where("merchant_id", "==", merchantId)
      .where("kind", "==", "milestone")
      .where("redeemed_at", "==", null)
      .limit(1)
      .get();
    if (!existing.empty) return;
    const loyaltyConfig =
      (merchantData.loyalty_program as Record<string, unknown>) ?? {};
    const description = String(merchantData.name ?? "Bon fidélité");
    const validUntil = computeBonValidUntil(loyaltyConfig);
    await ref.add({
      merchant_id: merchantId,
      kind: "milestone",
      description: `Bon fidélité — ${description}`,
      issued_at: admin.firestore.FieldValue.serverTimestamp(),
      valid_until_at: validUntil,
      redeemed_at: null,
      notified_expiring_at: null,
      notified_expired_at: null,
    });
  } catch (e) {
    functions.logger.warn("issueMilestoneBon failed", {
      clientId,
      merchantId,
      error: e,
    });
  }
}

/**
 * Mark the (single) active bon of a given kind as redeemed for a
 * client+merchant pair. Used when the merchant decrements
 * validated_passages (milestone redemption) or when the client claims
 * the welcome bon (welcome_bon_claimed_at transitions null→set).
 */
async function markActiveBonRedeemed(
  clientId: string,
  merchantId: string,
  kind: "welcome" | "milestone"
): Promise<void> {
  try {
    const snap = await db
      .collection("users")
      .doc(clientId)
      .collection("loyalty_bons")
      .where("merchant_id", "==", merchantId)
      .where("kind", "==", kind)
      .where("redeemed_at", "==", null)
      .limit(1)
      .get();
    if (snap.empty) return;
    await snap.docs[0].ref.update({
      redeemed_at: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (e) {
    functions.logger.warn("markActiveBonRedeemed failed", {
      clientId,
      merchantId,
      kind,
      error: e,
    });
  }
}

// ─── Segment helpers ──────────────────────────────────────────────────────────

/**
 * Passage-based segment with the DEFAULT thresholds (3 / 10 / 60 days).
 * Targeted sends use the shop's own thresholds ([loadSegmentThresholds]);
 * this stays for the segment-change trigger and its unit tests.
 *
 * Exported for unit testing; intentionally pure (no Firebase calls).
 */
export function computeSegment(
  validatedPassages: number,
  daysSinceLastVisit: number
): string {
  return segmentFor(validatedPassages, daysSinceLastVisit);
}

/** Loyalty doc snapshot → segment (for onWrite before/after). */
function computeSegmentFromLoyaltyData(
  data: Record<string, unknown>
): string {
  const validatedPassages =
    typeof data.validated_passages === "number" ? data.validated_passages : 0;
  const updatedAt = data.updated_at as
    | FirebaseFirestore.Timestamp
    | undefined;
  const daysSinceLastVisit = updatedAt
    ? (Date.now() - updatedAt.toDate().getTime()) / (1000 * 60 * 60 * 24)
    : 999;
  return computeSegment(validatedPassages, daysSinceLastVisit);
}

// Every CRM read below decides who may receive a TARGETED send. A failed read
// throws [SegmentsUnavailableError]; it is never turned into "no loyalty row"
// (everyone `nouveau`) or "no manual label" — either would widen the audience.
// Callers exclude what they cannot classify.

async function readOrUnavailable<T>(
  merchantId: string,
  step: string,
  read: () => Promise<T>
): Promise<T> {
  try {
    return await read();
  } catch (e) {
    throw new SegmentsUnavailableError(merchantId, step, e);
  }
}

/** The shop's segment thresholds (`gratification_config`), like the app. */
async function loadSegmentThresholds(
  merchantId: string
): Promise<SegmentThresholds> {
  const snap = await readOrUnavailable(merchantId, "gratification_config", () =>
    db.collection("merchants").doc(merchantId).get()
  );
  return thresholdsFromGratificationConfig(snap.data()?.gratification_config);
}

/**
 * Effective CRM segment of one client: `manual_segment` on
 * `merchants/{merchantId}/clients/{clientId}` wins over the passage-based
 * segment. Throws [SegmentsUnavailableError] if any read fails.
 */
async function getClientSegment(
  clientId: string,
  merchantId: string,
  thresholds?: SegmentThresholds
): Promise<string> {
  const merchantRef = db.collection("merchants").doc(merchantId);
  const manualSnap = await readOrUnavailable(merchantId, "manual_segment", () =>
    merchantRef.collection("clients").doc(clientId).get()
  );
  const manual = manualSegmentOf(manualSnap.data());
  if (manual) return manual;
  const t = thresholds ?? (await loadSegmentThresholds(merchantId));
  const loyaltySnap = await readOrUnavailable(merchantId, "loyalty_clients", () =>
    merchantRef.collection("loyalty_clients").doc(clientId).get()
  );
  return segmentFromLoyaltyRow(
    loyaltySnap.exists ? loyaltySnap.data() : undefined,
    Date.now(),
    t
  );
}

/**
 * Segment of every follower of [merchantId] in three bulk reads (thresholds,
 * loyalty rows, manual labels). Throws [SegmentsUnavailableError] if any
 * read fails.
 */
async function loadAudienceSegments(
  merchantId: string,
  followerIds: string[]
): Promise<Map<string, string>> {
  const merchantRef = db.collection("merchants").doc(merchantId);
  const thresholds = await loadSegmentThresholds(merchantId);
  const loyaltySnap = await readOrUnavailable(merchantId, "loyalty_clients", () =>
    merchantRef.collection("loyalty_clients").get()
  );
  const manualSnap = await readOrUnavailable(merchantId, "manual_segment", () =>
    merchantRef.collection("clients").get()
  );
  const rows = new Map<string, Record<string, unknown>>();
  for (const doc of loyaltySnap.docs) rows.set(doc.id, doc.data() ?? {});
  const manual = new Map<string, string>();
  for (const doc of manualSnap.docs) {
    const seg = manualSegmentOf(doc.data());
    if (seg) manual.set(doc.id, seg);
  }
  const now = Date.now();
  const out = new Map<string, string>();
  for (const id of followerIds) {
    out.set(
      id,
      manual.get(id) ?? segmentFromLoyaltyRow(rows.get(id), now, thresholds)
    );
  }
  return out;
}

/**
 * Returns true if the notifDoc's audience/segment config allows sending to
 * this client. Centralises the segment-filter logic so it can be reused in
 * both dispatchTrigger and dailyScheduledTriggers.
 *
 * Rules:
 *   - audience == "Tous mes clients" → always true
 *   - audience == "Certains clients" with empty segments → true (broadcast)
 *   - audience == "Certains clients" with segments → true iff client's segment
 *     is in the (normalised) list
 *
 * Backward compatibility: stored "abonne" segments are remapped to "nouveau"
 * so that auto-notifications created before the model change still fire.
 * The passage-based model never produces "abonne", so "abonne" → "nouveau"
 * is the closest semantic equivalent (active follower with low engagement).
 */
async function isMerchantBlockedByClient(
  clientId: string,
  merchantId: string
): Promise<boolean> {
  try {
    const snap = await db
      .collection("users")
      .doc(clientId)
      .collection("blocked_merchants")
      .doc(merchantId)
      .get();
    return snap.exists;
  } catch (e) {
    functions.logger.warn("isMerchantBlockedByClient: lookup failed", {
      clientId,
      merchantId,
      error: e,
    });
    // Fail-safe: when the lookup itself errors, default to NOT blocked so
    // legitimate clients still get their notifications. The block is a
    // user opt-in feature; missing it once is far less harmful than
    // silencing every notification because of a transient Firestore blip.
    return false;
  }
}

async function shouldSendToClient(
  notifDoc: admin.firestore.QueryDocumentSnapshot,
  clientId: string,
  merchantId: string
): Promise<boolean> {
  // Hard gate: a client who blocked this merchant must NEVER receive any
  // automated notification from them — segment match or not. Checked first
  // so we short-circuit the more expensive segment lookup.
  if (await isMerchantBlockedByClient(clientId, merchantId)) return false;

  const data = notifDoc.data();
  const audience: string = data.audience ?? "Tous mes clients";
  const rawSegments: string[] = data.target_segments ?? [];

  if (audience !== "Certains clients" || rawSegments.length === 0) return true;

  // Targeted: a client whose segment cannot be read is NOT sent to — the
  // failure must not count as "nouveau" (that widened the audience).
  let clientSegment: string;
  try {
    clientSegment = await getClientSegment(clientId, merchantId);
  } catch (e) {
    functions.logger.warn("shouldSendToClient: segment unavailable — skipped", {
      clientId,
      merchantId,
      error: e instanceof SegmentsUnavailableError ? e.reason : e,
    });
    return false;
  }
  return autoNotificationSegmentMatches(clientSegment, rawSegments);
}

/**
 * Send an in-app notification document → triggers onNotificationCreated push.
 * Also increments sent_count + last_sent_at on the auto_notification document.
 */
async function fireAutoNotification(
  notifDoc: admin.firestore.QueryDocumentSnapshot,
  merchantId: string,
  clientId: string
): Promise<void> {
  const data = notifDoc.data();
  const merchantSnap = await db.collection("merchants").doc(merchantId).get();
  // Resolve the public name (display_name → name → "Votre commerce")
  // at SEND time, not at template creation. Ensures merchants who
  // updated their commercial name see the new value in pushes.
  const merchantName: string = resolveMerchantPublicName(merchantSnap.data());

  await db
    .collection("users")
    .doc(clientId)
    .collection("notifications")
    .add({
      client_id: clientId,
      merchant_id: merchantId,
      merchant_name: merchantName,
      // 'auto' type — client app routes tap to the vitrine when `merchant_id`
      // is present (FCM data); otherwise falls back to the notifications inbox.
      // merchant_id is always set here so pushes can deep-link without schema churn.
      type: "auto",
      title: data.title ?? merchantName,
      body: data.text ?? "",
      is_read: false,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    });

  // Increment delivery stats on the auto_notification doc (best-effort).
  notifDoc.ref
    .set(
      {
        sent_count: admin.firestore.FieldValue.increment(1),
        last_sent_at: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    )
    .catch((e) =>
      functions.logger.warn("Could not update sent_count", { error: e })
    );
}

/**
 * Trigger notifications for all followers (or a single client) matching a trigger.
 * If `targetClientId` is given, only notify that one client (event-based triggers).
 * When audience is "Certains clients" and `target_segments` is non-empty, only
 * followers whose CRM segment matches are notified.
 */
async function dispatchTrigger(
  merchantId: string,
  trigger: string,
  targetClientId?: string
): Promise<void> {
  const merchantSnap = await db.collection("merchants").doc(merchantId).get();
  if (!merchantSnap.exists) return;
  if (!isMerchantAutoNotificationsEnabled(merchantSnap.data())) {
    functions.logger.info("dispatchTrigger skipped — auto-notifs disabled", {
      merchantId,
      trigger,
    });
    return;
  }

  const notifDocs = await getEnabledNotifications(merchantId, trigger);
  if (notifDocs.length === 0) return;

  const clientIds: string[] = targetClientId
    ? [targetClientId]
    : await getFollowerIds(merchantId);

  for (const notifDoc of notifDocs) {
    for (const clientId of clientIds) {
      // Segment check: passage-based via shouldSendToClient.
      // "Certains clients" with empty segments = broadcast to all (same as Tous).
      const allowed = await shouldSendToClient(notifDoc, clientId, merchantId);
      if (!allowed) continue;

      await fireAutoNotification(notifDoc, merchantId, clientId).catch((e) =>
        functions.logger.error("fireAutoNotification error", { clientId, error: e })
      );
    }
  }
}

// ─── 1. onNotificationCreated — FCM push ─────────────────────────────────────

/**
 * Triggered when a new ClientNotification document is created at
 * users/{userId}/notifications/{notificationId}.
 * Reads FCM token and sends a push notification.
 */
export const onNotificationCreated = functions
  .region("europe-west1")
  .firestore.document("users/{userId}/notifications/{notificationId}")
  .onCreate(async (snap, context) => {
    const { userId } = context.params;
    const data = snap.data();
    if (!data) return null;

    const tokenDoc = await db
      .collection("users")
      .doc(userId)
      .collection("push_tokens")
      .doc("device")
      .get();

    if (!tokenDoc.exists) return null;
    const fcmToken: string | undefined = tokenDoc.data()?.fcm_token;
    if (!fcmToken) return null;

    const title: string = data.title ?? "Yuztoo";
    const body: string = data.body ?? "";
    const notificationId: string = snap.id;
    const promotionId: string | undefined = data.promotion_id;
    const merchantId: string | undefined = data.merchant_id;

    // Count unread notifications for this user to use as the iOS badge count.
    // The new notification doc is already created (is_read: false by default),
    // so this returns the true unread count including the new one.
    let badgeCount = 1;
    try {
      const unreadSnap = await db
        .collection("users")
        .doc(userId)
        .collection("notifications")
        .where("is_read", "==", false)
        .count()
        .get();
      badgeCount = unreadSnap.data().count;
    } catch (_) {
      // count() requires Firestore Blaze plan — fall back to 1 if unavailable.
      badgeCount = 1;
    }

    const message: admin.messaging.Message = {
      token: fcmToken,
      notification: { title, body },
      data: {
        notification_id: notificationId,
        type: data.type ?? "auto",
        ...(promotionId ? { promotion_id: promotionId } : {}),
        ...(merchantId ? { merchant_id: merchantId } : {}),
      },
      android: {
        priority: "high",
        notification: {
          channelId: "yuztoo_promo_v2",
          priority: "high",
          defaultSound: true,
        },
      },
      apns: {
        // apns-priority 10 = immediate delivery (default for alert messages but
        // must be explicit when using HTTP/2 headers directly).
        // apns-push-type 'alert' required by Apple for visible notifications.
        headers: {
          "apns-priority": "10",
          "apns-push-type": "alert",
        },
        payload: {
          aps: {
            sound: "default",
            badge: badgeCount,
            // content-available 1 wakes the app in background for data processing.
            // Harmless when notification block is also present (alert still shown).
            "content-available": 1,
          },
        },
      },
    };

    try {
      await messaging.send(message);
      functions.logger.info("Push sent", {
        userId,
        notificationId,
        type: data.type ?? "auto",
      });
    } catch (error: any) {
      const code: string = error?.errorInfo?.code ?? "";
      // Full set of FCM/APNs codes that signal a permanently dead token.
      // On any of these we delete the Firestore doc immediately so the
      // Flutter app's Firestore watch triggers re-registration.
      // NOTE: rate-limit errors (device-message-rate-exceeded, etc.) are NOT
      // dead-token errors — we log them but keep the token intact.
      const isDeadToken =
        code === "messaging/registration-token-not-registered" ||
        code === "messaging/invalid-registration-token" ||
        // Returned by Firebase Admin when the APNs token has no record
        // (app deleted from device) and Admin can't map it to a valid token.
        code === "messaging/mismatched-credential";
      if (isDeadToken) {
        functions.logger.warn("Dead FCM token — deleting", { userId, code });
        // Wrap in try/catch: if delete() fails (network error, permission issue),
        // the CF would fail and GCP would retry, leading to a retry loop where
        // messaging.send() fails again → delete() fails again → infinite retries.
        await tokenDoc.ref.delete().catch((deleteErr) => {
          functions.logger.error("Failed to delete dead FCM token", {
            userId,
            code,
            deleteErr,
          });
        });
      } else {
        functions.logger.error("Failed to send push", {
          userId,
          notificationId,
          code,
          error: String(error),
        });
      }
    }
    return null;
  });

// ─── 2. New client followed a merchant ───────────────────────────────────────

/**
 * Adjust denormalized follower count on merchants/{merchantId}.
 * Used for client-readable vitrine stats without collection-group reads.
 */
async function adjustMerchantPublicFollowersCount(
  merchantId: string,
  delta: 1 | -1
): Promise<void> {
  const ref = db.collection("merchants").doc(merchantId);
  try {
    // Never create the shop: a follow of an unknown / deleted shop id used
    // set(merge: true) on +1, leaving a "ghost" merchants/{id} that held
    // only public_followers_count (audit A08).
    await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      if (!snap.exists) return;
      const raw = snap.data()?.public_followers_count;
      const cur = typeof raw === "number" && Number.isFinite(raw) ? raw : 0;
      tx.update(ref, {
        public_followers_count: Math.max(0, cur + delta),
      });
    });
  } catch (e) {
    functions.logger.warn("adjustMerchantPublicFollowersCount failed", {
      merchantId,
      delta,
      error: e,
    });
  }
}

/** Public label for a client user doc (follow / CRM copy). */
export function resolveClientPublicName(
  data: Record<string, unknown> | undefined
): string {
  if (!data) return "Un client";
  const displayRaw = data.displayName ?? data.display_name;
  const display =
    typeof displayRaw === "string" ? displayRaw.trim() : "";
  if (display.length > 0) return display;
  const firstRaw = data.firstName ?? data.first_name;
  const lastRaw = data.lastName ?? data.last_name;
  const first = typeof firstRaw === "string" ? firstRaw.trim() : "";
  const last = typeof lastRaw === "string" ? lastRaw.trim() : "";
  const full = `${first} ${last}`.trim();
  return full.length > 0 ? full : "Un client";
}

/**
 * Fires when a client follows a merchant.
 * - Auto-rappel « Nouveau client connecté » to the follower (if configured).
 * - Yuztoo push + inbox to the merchant owner (« X vous suit »).
 */
export const onFollowedMerchantCreated = functions
  .region("europe-west1")
  .firestore.document("users/{clientId}/followed_merchants/{merchantId}")
  .onCreate(async (snap, context) => {
    const { clientId, merchantId } = context.params;
    functions.logger.info("New follow", { clientId, merchantId });
    await dispatchTrigger(
      merchantId,
      AUTO_NOTIFICATION_TRIGGERS.newFollower,
      clientId
    );
    if (clientId !== merchantId) {
      await adjustMerchantPublicFollowersCount(merchantId, 1);
    }

    // Notify the commerce owner that someone started following them.
    // Skip self-follow (own shop / dual-profile).
    try {
      const merchantSnap = await db.collection("merchants").doc(merchantId).get();
      if (!merchantSnap.exists) return null;
      const merchantData = merchantSnap.data() ?? {};
      const ownerUid: string =
        typeof merchantData.owner_uid === "string"
          ? merchantData.owner_uid
          : merchantId;
      if (!ownerUid || ownerUid === clientId || clientId === merchantId) {
        return null;
      }

      const clientSnap = await db.collection("users").doc(clientId).get();
      const clientName = resolveClientPublicName(
        clientSnap.data() as Record<string, unknown> | undefined
      );
      const shopName = resolveMerchantPublicName(merchantData);

      await writeClientInAppNotification(ownerUid, {
        merchantId,
        merchantName: clientName,
        type: "auto",
        title: "Nouveau follower",
        body: `${clientName} suit maintenant ${shopName}.`,
      });
      functions.logger.info("Merchant new-follower notification written", {
        merchantId,
        clientId,
        ownerUid,
      });
    } catch (error: unknown) {
      functions.logger.error("Merchant new-follower notification failed", {
        merchantId,
        clientId,
        error: String(error),
      });
    }

    return null;
  });

/**
 * When a client unfollows, decrement the public follower counter (best-effort).
 * Uses [onWrite] (delete branch) for compatibility with firebase-functions v1
 * test shims that do not expose [onDelete].
 */
export const onFollowedMerchantDeleted = functions
  .region("europe-west1")
  .firestore.document("users/{clientId}/followed_merchants/{merchantId}")
  .onWrite(async (change, context) => {
    if (!change.before.exists || change.after.exists) return null;
    const { clientId, merchantId } = context.params;
    if (clientId === merchantId) return null;
    await adjustMerchantPublicFollowersCount(merchantId, -1);
    return null;
  });

// ─── 2a. Expire stale passage-validation sessions ───────────────────────────

/** Matches [ActiveValidationRequest.isExpired] in the Flutter app (15 minutes). */
const ACTIVE_VALIDATION_TTL_MS = 15 * 60 * 1000;

/**
 * Cancels `awaiting` active_validations older than 15 minutes so merchant
 * queues stay clean and clients are not stuck forever.
 *
 * Index: collection-group `active_validations` on (status, created_at).
 */
export const cleanupStaleActiveValidations = functions
  .region("europe-west1")
  .pubsub.schedule("every 15 minutes")
  .timeZone("Europe/Paris")
  .onRun(async () => {
    const cutoff = admin.firestore.Timestamp.fromMillis(
      Date.now() - ACTIVE_VALIDATION_TTL_MS
    );
    let total = 0;
    for (;;) {
      const snap = await db
        .collectionGroup("active_validations")
        .where("status", "==", "awaiting")
        .where("created_at", "<", cutoff)
        .limit(200)
        .get();
      if (snap.empty) break;

      const batch = db.batch();
      for (const doc of snap.docs) {
        batch.update(doc.ref, {
          status: "cancelled",
          cancel_reason: "session_expired",
          completed_at: admin.firestore.FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      total += snap.size;
      if (snap.size < 200) break;
    }
    if (total > 0) {
      functions.logger.info("cleanupStaleActiveValidations", { total });
    }
    return null;
  });

// ─── 2b. Client requests passage validation (merchant push) ─────────────────

/**
 * Automatic mode: records the passage the merchant would have validated, in
 * the same transaction shape as the app's `applyPassageDeltas` +
 * `ConfirmActiveValidation`. The client phone may not write
 * `loyalty_clients`, so without this the passage was silently lost.
 * The merchant app races this on the same `awaiting` guard; one side wins.
 */
async function autoConfirmPassageSession(
  merchantId: string,
  clientUid: string,
  merchantData: admin.firestore.DocumentData | undefined
): Promise<void> {
  const merchantRef = db.collection("merchants").doc(merchantId);
  const sessionRef = merchantRef.collection("active_validations").doc(clientUid);
  const loyaltyRef = merchantRef.collection("loyalty_clients").doc(clientUid);
  const cooldownEnabled = merchantData?.passage_cooldown_enabled !== false;

  type Outcome =
    | { kind: "completed"; validatedAfter: number; program: Record<string, unknown> }
    | { kind: "cooldown" }
    | { kind: "stale" };

  const outcome = await db.runTransaction(async (tx): Promise<Outcome> => {
    const sessionSnap = await tx.get(sessionRef);
    const loyaltySnap = await tx.get(loyaltyRef);
    const session = sessionSnap.data();
    if (!session || session.status !== "awaiting") return { kind: "stale" };

    const loyalty = loyaltySnap.data() ?? {};
    const program = resolvePassageProgram(loyaltySnap.data(), session);
    const ts = admin.firestore.FieldValue.serverTimestamp();
    const lastPassageAt = loyalty.last_passage_at;
    const lastMs =
      lastPassageAt instanceof admin.firestore.Timestamp
        ? lastPassageAt.toMillis()
        : null;

    if (isInsidePassageCooldown(lastMs, Date.now(), cooldownEnabled)) {
      tx.update(sessionRef, {
        status: "cancelled",
        cancel_reason: "passage_cooldown",
        completed_at: ts,
      });
      return { kind: "cooldown" };
    }

    const validatedAfter = (Number(loyalty.validated_passages) || 0) + 1;
    tx.set(
      loyaltyRef,
      {
        validated_passages: validatedAfter,
        cumulative_spend_euros: Number(loyalty.cumulative_spend_euros) || 0,
        updated_at: ts,
        last_passage_at: ts,
        ...(loyaltySnap.exists
          ? {}
          : {
              first_visit_at: ts,
              enrolled_loyalty_program: program,
              enrolled_at: ts,
              program_status: "active",
            }),
      },
      { merge: true }
    );
    tx.update(sessionRef, {
      status: "completed",
      completed_at: ts,
      result_validated_delta: 1,
      result_spend_delta: 0,
    });
    return { kind: "completed", validatedAfter, program };
  });

  functions.logger.info("autoConfirmPassageSession", {
    merchantId,
    clientUid,
    outcome: outcome.kind,
  });
  if (outcome.kind !== "completed") return;

  // Best-effort, like the app: the passage is already recorded.
  try {
    await incrementMonthlyValidatedPassages(merchantRef);
  } catch (e) {
    functions.logger.warn("monthly validated passages increment failed", {
      merchantId,
      error: e,
    });
  }

  const merchantName = resolveMerchantPublicName(merchantData);
  try {
    await writeClientInAppNotification(clientUid, {
      merchantId,
      merchantName,
      type: "loyalty",
      ...passageValidatedNotification(
        merchantName,
        outcome.program,
        outcome.validatedAfter
      ),
    });
    if (visitRewardJustUnlocked(outcome.program, outcome.validatedAfter)) {
      await writeClientInAppNotification(clientUid, {
        merchantId,
        merchantName,
        type: "loyalty",
        ...rewardUnlockedNotification(merchantName, outcome.program),
      });
    }
  } catch (e) {
    functions.logger.warn("auto-confirmed passage notification failed", {
      merchantId,
      clientUid,
      error: e,
    });
  }
}

async function incrementMonthlyValidatedPassages(
  merchantRef: admin.firestore.DocumentReference
): Promise<void> {
  const currentYm = parisYearMonth(new Date());
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(merchantRef);
    const storedYm = snap.data()?.rappels_monthly_validated_ym;
    tx.set(
      merchantRef,
      {
        rappels_monthly_validated_passages:
          storedYm === currentYm ? admin.firestore.FieldValue.increment(1) : 1,
        rappels_monthly_validated_ym: currentYm,
      },
      { merge: true }
    );
  });
}

/**
 * When an `active_validations` session is created (`awaiting`) or completed,
 * notify both the merchant owner and the client (FCM + client inbox on request).
 */
export const onActiveValidationAwaiting = functions
  .region("europe-west1")
  .firestore.document(
    "merchants/{merchantId}/active_validations/{clientUid}"
  )
  .onWrite(async (change, context) => {
    const after = change.after.data();
    if (!after) return null;

    const before = change.before.data();
    const statusAfter = after.status as string | undefined;
    const statusBefore = before?.status as string | undefined;
    if (!statusAfter || statusAfter === statusBefore) return null;

    const { merchantId, clientUid } = context.params;
    const merchantSnap = await db.collection("merchants").doc(merchantId).get();
    if (!merchantSnap.exists) return null;
    const merchantData = merchantSnap.data();
    const ownerUid: string | undefined = merchantData?.owner_uid;
    if (!ownerUid) return null;

    const merchantName = resolveMerchantPublicName(merchantData);
    const clientName: string =
      (after.client_display_name as string) || "Un client";

    // ── Client requested validation ─────────────────────────────────────────
    if (statusAfter === "awaiting" && statusBefore !== "awaiting") {
      const loyaltySnap = await db
        .collection("merchants")
        .doc(merchantId)
        .collection("loyalty_clients")
        .doc(clientUid)
        .get();
      if (isPassageSessionAutoConfirmed(merchantData, after, loyaltySnap.data())) {
        await autoConfirmPassageSession(merchantId, clientUid, merchantData);
        return null;
      }
      // BLE sessions are accepted on the merchant device (proximity), never
      // via this push. Amount-based programmes fall through even in
      // automatic mode: only the merchant can type the purchase.
      if (
        merchantPassageValidationIsAutomatic(merchantData) &&
        after.source === "ble"
      ) {
        functions.logger.info("Skip passage push: automatic BLE session", {
          merchantId,
          clientUid,
        });
        return null;
      }

      const merchantToken = await getUserDeviceFcmToken(ownerUid);
      if (merchantToken) {
        try {
          await sendHighPriorityAlertPush(
            merchantToken,
            "Passage à valider",
            `${clientName} attend votre validation`,
            {
              type: "loyalty_passage_request",
              merchant_id: merchantId,
              client_uid: clientUid,
              client_name: clientName,
            }
          );
          functions.logger.info("Merchant passage-request push sent", {
            merchantId,
            clientUid,
            ownerUid,
          });
        } catch (error: unknown) {
          functions.logger.error("Merchant passage-request push failed", {
            merchantId,
            clientUid,
            error: String(error),
          });
        }
      }

      try {
        await writeClientInAppNotification(clientUid, {
          merchantId,
          merchantName,
          type: "loyalty",
          title: `Validation en cours chez ${merchantName}`,
          body:
            "Votre passage est en attente de validation par le commerçant.",
        });
        functions.logger.info("Client passage-pending notification written", {
          merchantId,
          clientUid,
        });
      } catch (error: unknown) {
        functions.logger.error("Client passage-pending notification failed", {
          merchantId,
          clientUid,
          error: String(error),
        });
      }

      return null;
    }

    // ── Merchant validated the passage ──────────────────────────────────────
    if (statusAfter === "completed" && statusBefore === "awaiting") {
      const merchantToken = await getUserDeviceFcmToken(ownerUid);
      if (merchantToken) {
        try {
          await sendHighPriorityAlertPush(
            merchantToken,
            "Passage validé",
            `Passage enregistré pour ${clientName}`,
            {
              type: "loyalty_passage_validated",
              merchant_id: merchantId,
              client_uid: clientUid,
              client_name: clientName,
            }
          );
          functions.logger.info("Merchant passage-validated push sent", {
            merchantId,
            clientUid,
            ownerUid,
          });
        } catch (error: unknown) {
          functions.logger.error("Merchant passage-validated push failed", {
            merchantId,
            clientUid,
            error: String(error),
          });
        }
      }

      // Client push + inbox: written by ConfirmActiveValidation in the app
      // (writePassageValidatedNotification → onNotificationCreated).
      return null;
    }

    return null;
  });

// ─── 3. Loyalty progress updated ─────────────────────────────────────────────

/**
 * Fires when a client's loyalty progress document changes.
 * Triggers: "Passage fidélité validé", "Récompense disponible", "Récompense proche"
 */
export const onLoyaltyProgressUpdated = functions
  .region("europe-west1")
  .firestore.document(
    "merchants/{merchantId}/loyalty_clients/{clientId}"
  )
  .onWrite(async (change, context) => {
    const { merchantId, clientId } = context.params;
    if (!change.after.exists) return null; // document deleted

    const before = change.before.data() ?? {};
    const after = change.after.data() ?? {};

    // ── G3 fix: server-side auto-follow on first loyalty passage ─────────────
    // When the app is killed between recording a passage and calling
    // toggleMerchantFollow, the follow document is silently lost.
    // This server-side trigger creates it idempotently — it is not subject to
    // app lifecycle and runs even if the client device is offline.
    // Creating the follow doc triggers onFollowedMerchantCreated → fires
    // "Nouveau client connecté" auto-notifications (correct first-contact UX).
    if (!change.before.exists) {
      try {
        const followRef = db
          .collection("users")
          .doc(clientId)
          .collection("followed_merchants")
          .doc(merchantId);
        const followSnap = await followRef.get();
        if (!followSnap.exists) {
          await followRef.set({
            merchant_id: merchantId,
            followed_at: admin.firestore.FieldValue.serverTimestamp(),
          });
          functions.logger.info("Auto-follow created via loyalty passage", {
            clientId,
            merchantId,
          });
        }
      } catch (e) {
        // Non-fatal — passage is still recorded, follow will retry on next
        // passage if the client returns. Log and continue.
        functions.logger.error("onLoyaltyProgressUpdated: auto-follow failed", {
          clientId,
          merchantId,
          error: e,
        });
      }
    }
    // ─────────────────────────────────────────────────────────────────────────

    const beforeValidated: number = before.validated_passages ?? 0;
    const afterValidated: number = after.validated_passages ?? 0;

    if (change.before.exists) {
      const segmentBefore = computeSegmentFromLoyaltyData(before);
      const segmentAfter = computeSegmentFromLoyaltyData(after);
      if (segmentBefore !== segmentAfter) {
        await dispatchTrigger(
          merchantId,
          AUTO_NOTIFICATION_TRIGGERS.segmentChange,
          clientId
        );
      }
    }

    // ── Welcome bon issuance (first visit only) ──────────────────────────────
    // Tied to the same `!change.before.exists` predicate the auto-follow
    // branch uses — this is the canonical "first visit" boundary.
    if (!change.before.exists) {
      try {
        const merchantSnap = await db
          .collection("merchants")
          .doc(merchantId)
          .get();
        const merchantData = merchantSnap.data() ?? {};
        await issueWelcomeBonIfEligible(clientId, merchantId, merchantData);
      } catch (e) {
        functions.logger.warn("welcome bon issuance lookup failed", {
          clientId,
          merchantId,
          error: e,
        });
      }
    }

    // ── Welcome bon redemption (client tapped "Utiliser") ────────────────────
    // The `welcome_bon_claimed_at` field is set by the existing welcome-claim
    // path (FirestoreClientLoyaltyRepository.claimWelcomeBon). Mirror the
    // claim onto the bon doc so the UI sees a coherent state.
    if (!before.welcome_bon_claimed_at && after.welcome_bon_claimed_at) {
      await markActiveBonRedeemed(clientId, merchantId, "welcome");
    }

    const beforeSpend: number = before.cumulative_spend_euros ?? 0;
    const afterSpend: number = after.cumulative_spend_euros ?? 0;
    const spendValidated =
      afterSpend > beforeSpend && afterValidated <= beforeValidated;

    // Passage was just validated (visit-count increment or spend increment).
    if (afterValidated > beforeValidated || spendValidated) {
      await dispatchTrigger(
        merchantId,
        AUTO_NOTIFICATION_TRIGGERS.passageValidated,
        clientId
      );

      // Check if reward is now available — requires merchant loyalty config.
      const merchantSnap = await db
        .collection("merchants")
        .doc(merchantId)
        .get();
      const merchantData = merchantSnap.data() ?? {};
      const loyaltyConfig = merchantData.loyalty_program ?? {};
      const visitsRequired: number =
        loyaltyConfig.visits_required ?? loyaltyConfig.visit_count ?? 10;
      const spendRequired: number =
        loyaltyConfig.cumulative_spend_required_euros ?? 100;

      const visitRewardUnlocked = afterValidated >= visitsRequired;
      const spendRewardUnlocked = afterSpend >= spendRequired;

      if (visitRewardUnlocked || spendRewardUnlocked) {
        // Reward unlocked.
        await dispatchTrigger(
          merchantId,
          AUTO_NOTIFICATION_TRIGGERS.rewardAvailable,
          clientId
        );
        // Persist a milestone bon doc so the scheduled expiration scan
        // can warn / expire it later. Idempotent — won't re-issue if an
        // active one already exists.
        await issueMilestoneBonIfEligible(clientId, merchantId, merchantData);
      } else if (
        afterValidated === visitsRequired - 1 ||
        (spendRequired > 0 &&
          afterSpend < spendRequired &&
          afterSpend >= spendRequired - 1)
      ) {
        // One step away from reward (last visit or last euro of spend goal).
        await dispatchTrigger(
          merchantId,
          AUTO_NOTIFICATION_TRIGGERS.rewardNear,
          clientId
        );
      }
    }

    // ── Milestone bon redemption (merchant honored the bon) ──────────────────
    // RedeemLoyaltyReward decrements validated_passages by `visitsRequired`.
    // Any decrement is treated as a redemption signal so the active bon is
    // marked as redeemed. Safe even on edge cases (manual correction, etc.):
    // markActiveBonRedeemed is a no-op when no active bon exists.
    if (afterValidated < beforeValidated) {
      await markActiveBonRedeemed(clientId, merchantId, "milestone");
    }

    return null;
  });

// ─── 4. Promotion created or activated ───────────────────────────────────────

/**
 * Fires when a new promotion document is created.
 *
 * Does a GUARANTEED fan-out to all eligible followers — identical logic to the
 * Flutter-side NotifyFollowersOfPromotion use case (which was removed to avoid
 * the duplicate that existed when both paths ran simultaneously).
 *
 * Segment filtering:
 *   - client_type == "premium" && target_segments non-empty → only matching followers
 *   - all other promotions (gratuit, payant, or empty segments) → broadcast to all
 *   - On segment read failure we resolve each follower via [getClientSegment]
 *     (same as manual notifications) instead of broadcasting to all.
 *
 * Writes type:"promotion" with promotion_id so clients can deep-link to the promo.
 */
export const onPromotionCreated = functions
  .region("europe-west1")
  .firestore.document("merchants/{merchantId}/promotions/{promoId}")
  .onCreate(async (snap, context) => {
    const { merchantId, promoId } = context.params;
    const promoData = snap.data() ?? {};

    // Skip offline promotions (is_online: false) — merchant deliberately chose
    // not to publish yet. They will be handled by onPromotionActivated when
    // is_online flips to true (Flutter-side toggle still calls notifyFollowers).
    if (promoData.is_online === false) return null;

    const merchantSnap = await db.collection("merchants").doc(merchantId).get();
    // Resolve at fan-out time so a renamed commerce surfaces the
    // current name in the promotion push.
    const merchantName: string = resolveMerchantPublicName(merchantSnap.data());
    const promoTitle: string = promoData.title ?? "Nouvelle promotion";
    const clientType: string = promoData.client_type ?? "gratuit";
    const targetSegments: string[] = Array.isArray(promoData.target_segments)
      ? promoData.target_segments
      : [];

    // 1. Resolve all follower IDs.
    const followerIds = await getFollowerIds(merchantId);
    if (followerIds.length === 0) return null;

    // 2. Apply segment filter for premium promotions with explicit targets.
    //    gratuit and payant promotions broadcast to all followers.
    let targetIds = followerIds;
    const mustFilter = clientType === "premium" && targetSegments.length > 0;

    if (mustFilter) {
      // A targeted promotion reaches only clients whose segment is KNOWN.
      // If the CRM cannot be read, nobody is notified (logged as an error):
      // treating the failure as "no loyalty data" would make every follower
      // `nouveau` and send a « nouveaux clients » promotion to VIPs.
      let segments: Map<string, string>;
      try {
        segments = await loadAudienceSegments(merchantId, followerIds);
      } catch (e) {
        functions.logger.error(
          "onPromotionCreated: CRM segments unavailable — targeted promotion NOT sent",
          {
            merchantId,
            promoId,
            targetSegments,
            followers: followerIds.length,
            step: e instanceof SegmentsUnavailableError ? e.step : "unknown",
            error: e instanceof SegmentsUnavailableError ? e.reason : e,
          }
        );
        return null;
      }
      targetIds = followerIds.filter((clientId) =>
        autoNotificationSegmentMatches(
          segments.get(clientId) ?? "nouveau",
          targetSegments
        )
      );
    }

    if (targetIds.length === 0) return null;

    // 2b. Drop clients who blocked this merchant — they must NEVER receive
    //     a promo from a merchant they silenced. Done here (before the doc
    //     write) so we don't even create the notification document, which
    //     also prevents the onNotificationCreated FCM push.
    if (targetIds.length > 0) {
      const filtered: string[] = [];
      await processInChunks(targetIds, 16, async (clientId) => {
        const blocked = await isMerchantBlockedByClient(clientId, merchantId);
        if (!blocked) filtered.push(clientId);
      });
      targetIds = filtered;
    }
    if (targetIds.length === 0) return null;

    // 3. Write one type:"promotion" notification per eligible follower.
    //    onNotificationCreated will forward the FCM push for each doc.
    const BATCH_SIZE = 499;
    let batch = db.batch();
    let batchCount = 0;

    for (const clientId of targetIds) {
      // Deterministic doc ID = promo_{promoId} so that if GCP fires this
      // trigger twice (at-least-once delivery), the second batch.set() is a
      // no-op overwrite on the same document.  onNotificationCreated is an
      // onCreate trigger — it only fires on the first creation, so no
      // duplicate push is sent on a retry invocation.
      const notifRef = db
        .collection("users")
        .doc(clientId)
        .collection("notifications")
        .doc(`promo_${promoId}`);

      batch.set(notifRef, {
        client_id: clientId,
        merchant_id: merchantId,
        merchant_name: merchantName,
        type: "promotion",
        title: "Nouvelle promotion",
        body: `${merchantName}\u202f: ${promoTitle}`,
        promotion_id: promoId,
        is_read: false,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      batchCount++;
      if (batchCount >= BATCH_SIZE) {
        await batch.commit();
        batch = db.batch();
        batchCount = 0;
      }
    }

    if (batchCount > 0) {
      await batch.commit();
    }

    functions.logger.info("onPromotionCreated fan-out complete", {
      merchantId,
      promoId,
      totalFollowers: followerIds.length,
      notified: targetIds.length,
      segmentFiltered: mustFilter,
    });

    return null;
  });

// ─── 5b. Weekly quota reset ──────────────────────────────────────────────────

/**
 * Runs every Monday at 00:00 Europe/Paris.
 * Resets weekly_notif_sent_count to 0 on every merchant document so the
 * Rappels quota is refreshed. Without this, merchants are permanently blocked
 * after reaching the 5-notification limit.
 *
 * Uses a batched write (max 500 per batch) to be resilient to large merchant
 * counts without exceeding Firestore batch limits.
 */
export const weeklyQuotaReset = functions
  .region("europe-west1")
  .pubsub.schedule("0 0 * * 1") // Every Monday at 00:00
  .timeZone("Europe/Paris")
  .onRun(async () => {
    functions.logger.info("Running weekly quota reset");

    const merchantsSnap = await db.collection("merchants").get();
    if (merchantsSnap.empty) return null;

    const BATCH_SIZE = 499;
    let batch = db.batch();
    let batchCount = 0;
    let totalReset = 0;

    for (const merchantDoc of merchantsSnap.docs) {
      const data = merchantDoc.data() ?? {};
      // Skip merchants that already have a zero count to avoid unnecessary writes.
      if ((data.weekly_notif_sent_count ?? 0) === 0) continue;

      batch.update(merchantDoc.ref, { weekly_notif_sent_count: 0 });
      batchCount++;
      totalReset++;

      if (batchCount >= BATCH_SIZE) {
        // G7 fix: wrap each commit in try/catch so a single batch failure
        // does not prevent the remaining merchants from being reset.
        // Affected merchants in a failed batch stay at their current count
        // until the next Monday — far better than blocking all merchants.
        try {
          await batch.commit();
        } catch (e) {
          functions.logger.error("weeklyQuotaReset: batch commit failed", {
            failedMerchantCount: batchCount,
            error: e,
          });
        }
        batch = db.batch();
        batchCount = 0;
      }
    }

    if (batchCount > 0) {
      try {
        await batch.commit();
      } catch (e) {
        functions.logger.error("weeklyQuotaReset: final batch commit failed", {
          failedMerchantCount: batchCount,
          error: e,
        });
      }
    }

    functions.logger.info(`Weekly quota reset complete: ${totalReset} merchants reset`);
    return null;
  });

// ─── 5. Daily scheduled triggers (birthday, anniversary, inactive) ───────────

/**
 * Runs every day at 09:00 UTC.
 * Handles birthday, anniversary of connection, and inactive client triggers.
 * NOTE: these require user.date_of_birth and follow date data in user profiles.
 */
export const dailyScheduledTriggers = functions
  .region("europe-west1")
  .pubsub.schedule("0 9 * * *")
  .timeZone("Europe/Paris")
  .onRun(async () => {
    functions.logger.info("Running daily scheduled triggers");

    const now = new Date();
    const parisToday = parisCalendarDayFromDate(now);
    const todayMD = parisToday.md;
    const calendarYear = parisToday.year;

    // Scan all merchants that have enabled auto notifications for birthday/anniversary.
    // G8 fix: process merchants with bounded concurrency (10 at a time) instead of
    // sequential await. At 1000 merchants × 500 followers, the old sequential loop
    // would take ~25,000 seconds — far beyond the 9-minute CF timeout.
    // With MERCHANT_CONCURRENCY=10 and CLIENT_CONCURRENCY=50, worst-case is:
    //   ceil(1000/10) * ceil(500/50) * ~50ms ≈ 50,000ms < 9 minutes.
    const merchantsSnap = await db.collection("merchants").get();
    const MERCHANT_CONCURRENCY = 10;
    const CLIENT_CONCURRENCY = 50;

    await processInChunks(
      merchantsSnap.docs,
      MERCHANT_CONCURRENCY,
      async (merchantDoc) => {
        const merchantId = merchantDoc.id;
        const merchantData = merchantDoc.data() ?? {};

        if (!isMerchantAutoNotificationsEnabled(merchantData)) {
          return;
        }

        // Fetch all 3 trigger types in parallel (was 3 sequential awaits).
        const [birthdayNotifs, anniversaryNotifs, inactiveNotifs] =
          await Promise.all([
            getEnabledNotifications(
              merchantId,
              AUTO_NOTIFICATION_TRIGGERS.birthday
            ),
            getEnabledNotifications(
              merchantId,
              AUTO_NOTIFICATION_TRIGGERS.connectionAnniversary
            ),
            getEnabledNotifications(
              merchantId,
              AUTO_NOTIFICATION_TRIGGERS.inactiveReturn
            ),
          ]);

        if (
          birthdayNotifs.length === 0 &&
          anniversaryNotifs.length === 0 &&
          inactiveNotifs.length === 0
        ) {
          return;
        }

        // Get all followers.
        const followerIds = await getFollowerIds(merchantId);

        // Process clients with bounded concurrency within each merchant.
        await processInChunks(
          followerIds,
          CLIENT_CONCURRENCY,
          async (clientId) => {
            try {
              const userSnap = await db
                .collection("users")
                .doc(clientId)
                .get();
              const userData = userSnap.data() ?? {};

              const followRef = db
                .collection("users")
                .doc(clientId)
                .collection("followed_merchants")
                .doc(merchantId);
              const followedMerchantSnap = await followRef.get();
              const followData = followedMerchantSnap.data() ?? {};

              // At most one daily auto-notif per client/merchant. Birthday
              // wins over connection anniversary, which wins over inactive
              // return — avoids stacking multiple messages the same morning.
              let sentDailyAuto = false;

              // Birthday trigger — once per calendar year per client/merchant.
              //
              // Idempotency reads from BOTH the legacy follow-doc field and
              // the stable per-merchant log doc — the legacy location was
              // wiped on unfollow + re-follow, which let a client receive
              // the same birthday notif twice the same year.
              //
              // When the merchant has multiple birthday templates, we sort
              // narrow-audience templates first (e.g. "Certains clients
              // (vip)") and break after the first match — a client can only
              // ever receive ONE birthday message from a given merchant per
              // year, even if they would qualify for several templates.
              if (birthdayNotifs.length > 0) {
                const dob = userData.date_of_birth as string | undefined;
                const lastBirthdayYear = await getLastBirthdayYearSent(
                  merchantId,
                  clientId,
                  followData
                );
                if (
                  shouldSendBirthdayThisYear(
                    dob,
                    todayMD,
                    now,
                    lastBirthdayYear,
                    calendarYear
                  )
                ) {
                  const sortedBirthdayNotifs = [...birthdayNotifs].sort(
                    compareNotificationsBySpecificity
                  );
                  let sentBirthday = false;
                  for (const notifDoc of sortedBirthdayNotifs) {
                    const allowed = await shouldSendToClient(
                      notifDoc,
                      clientId,
                      merchantId
                    );
                    if (!allowed) continue;
                    await fireAutoNotification(
                      notifDoc,
                      merchantId,
                      clientId
                    ).catch((e) =>
                      functions.logger.warn("Birthday notif error", { e })
                    );
                    sentBirthday = true;
                    break; // cap at one birthday notif per client/merchant/year
                  }
                  if (sentBirthday) {
                    await recordBirthdaySent(
                      merchantId,
                      clientId,
                      calendarYear,
                      followRef
                    );
                    sentDailyAuto = true;
                  }
                }
              }

              // Anniversary of first connection — once per calendar year.
              // Same idempotency + cap-at-one-per-merchant guarantees as the
              // birthday branch above. Skipped when a birthday notif already
              // fired for this client today (daily spacing).
              if (
                !sentDailyAuto &&
                anniversaryNotifs.length > 0 &&
                followedMerchantSnap.exists
              ) {
                const followedAt: FirebaseFirestore.Timestamp | undefined =
                  followData.followed_at;
                if (followedAt) {
                  const followParis = parisCalendarDayFromDate(
                    followedAt.toDate()
                  );
                  const lastAnniversaryYear =
                    await getLastConnectionAnniversaryYearSent(
                      merchantId,
                      clientId,
                      followData
                    );
                  if (
                    shouldSendConnectionAnniversary(
                      followParis.md,
                      todayMD,
                      followParis.year,
                      calendarYear,
                      lastAnniversaryYear
                    )
                  ) {
                    const sortedAnniversaryNotifs = [...anniversaryNotifs].sort(
                      compareNotificationsBySpecificity
                    );
                    let sentAnniversary = false;
                    for (const notifDoc of sortedAnniversaryNotifs) {
                      const allowed = await shouldSendToClient(
                        notifDoc,
                        clientId,
                        merchantId
                      );
                      if (!allowed) continue;
                      await fireAutoNotification(
                        notifDoc,
                        merchantId,
                        clientId
                      ).catch((e) =>
                        functions.logger.warn("Anniversary notif error", {
                          e,
                        })
                      );
                      sentAnniversary = true;
                      break; // cap at one anniversary notif per client/merchant/year
                    }
                    if (sentAnniversary) {
                      await recordConnectionAnniversarySent(
                        merchantId,
                        clientId,
                        calendarYear,
                        followRef
                      );
                      sentDailyAuto = true;
                    }
                  }
                }
              }

              // Inactive client — ≥60 days without visit, max once per 30 days.
              // Skipped when birthday or anniversary already fired today.
              if (!sentDailyAuto && inactiveNotifs.length > 0) {
                const loyaltyRef = db
                  .collection("merchants")
                  .doc(merchantId)
                  .collection("loyalty_clients")
                  .doc(clientId);
                const loyaltySnap = await loyaltyRef.get();
                if (loyaltySnap.exists) {
                  const loyaltyData = loyaltySnap.data() ?? {};
                  const updatedAt: FirebaseFirestore.Timestamp | undefined =
                    loyaltyData.updated_at;
                  if (updatedAt) {
                    const daysSinceVisit =
                      (now.getTime() - updatedAt.toDate().getTime()) /
                      (1000 * 60 * 60 * 24);
                    const lastInactiveAt = loyaltyData.last_inactive_auto_at as
                      | FirebaseFirestore.Timestamp
                      | undefined;
                    const lastInactiveMs = lastInactiveAt?.toMillis();
                    if (
                      shouldSendInactiveReturn(
                        daysSinceVisit,
                        lastInactiveMs,
                        now.getTime()
                      )
                    ) {
                      let sentInactive = false;
                      for (const notifDoc of inactiveNotifs) {
                        const allowed = await shouldSendToClient(
                          notifDoc,
                          clientId,
                          merchantId
                        );
                        if (!allowed) continue;
                        await fireAutoNotification(
                          notifDoc,
                          merchantId,
                          clientId
                        ).catch((e) =>
                          functions.logger.warn("Inactive notif error", { e })
                        );
                        sentInactive = true;
                      }
                      if (sentInactive) {
                        await loyaltyRef.set(
                          {
                            last_inactive_auto_at:
                              admin.firestore.FieldValue.serverTimestamp(),
                          },
                          { merge: true }
                        );
                      }
                    }
                  }
                }
              }
            } catch (e) {
              // Per-client errors are isolated — one bad client doc does not
              // block the rest of the fan-out for this merchant.
              functions.logger.error(
                "dailyScheduledTriggers: error processing client",
                { clientId, merchantId, error: e }
              );
            }
          }
        );
      }
    );

    return null;
  });

// ─── 5b. New merchant partner ─────────────────────────────────────────────────

/**
 * Fires when a merchant adds a recommended partner on their vitrine.
 * Trigger: "Nouveau partenaire" → all eligible followers.
 */
export const onMerchantPartnerCreated = functions
  .region("europe-west1")
  .firestore.document("merchants/{merchantId}/partners/{partnerId}")
  .onCreate(async (_snap, context) => {
    const { merchantId } = context.params;
    await dispatchTrigger(merchantId, AUTO_NOTIFICATION_TRIGGERS.newPartner);
    return null;
  });

// ─── 5c. Exceptional closure flag on merchant hours ─────────────────────────

/**
 * When a merchant toggles `hasExceptionalClosure` on their hours map,
 * notify followers once.
 */
export const onMerchantHoursUpdated = functions
  .region("europe-west1")
  .firestore.document("merchants/{merchantId}")
  .onUpdate(async (change, context) => {
    const before = change.before.data() ?? {};
    const after = change.after.data() ?? {};
    if (!isMerchantAutoNotificationsEnabled(after)) return null;

    const beforeHours = before.hours as Record<string, unknown> | undefined;
    const afterHours = after.hours as Record<string, unknown> | undefined;
    const wasClosed = beforeHours?.hasExceptionalClosure === true;
    const isClosed = afterHours?.hasExceptionalClosure === true;
    if (!wasClosed && isClosed) {
      await dispatchTrigger(
        context.params.merchantId,
        AUTO_NOTIFICATION_TRIGGERS.exceptionalClosure
      );
    }
    return null;
  });

// ─── 5d. Keep `city_keys` in sync with the merchant's city ───────────────────

/**
 * Découvrir asks Firestore for active shops whose `city_keys` contain one of
 * the client's local-area communes (array-contains-any), so it reads only the
 * matching shops instead of the newest N of the whole base. Every writer of
 * `city` (app, CRM, scripts) is covered here; only writes when the key set
 * changes, so the update this makes does not loop.
 */
export const onMerchantCityKeysSync = functions
  .region("europe-west1")
  .firestore.document("merchants/{merchantId}")
  .onWrite(async (change) => {
    if (!change.after.exists) return null;
    const data = change.after.data() ?? {};
    const keys = merchantCityKeys(data);
    if (sameKeys(data.city_keys, keys)) return null;
    await change.after.ref.update({ city_keys: keys });
    return null;
  });

// ─── 7. Daily bon expiration scan ────────────────────────────────────────────
//
// Counterpart to `onLoyaltyProgressUpdated` issuance: scans every active
// (unredeemed) loyalty bon across all users via collection-group query
// and pushes two kinds of notification:
//
//   • "expire bientôt" — bon whose valid_until_at falls in the next
//     three days, idempotently marked via notified_expiring_at.
//   • "expiré"          — bon whose valid_until_at has already passed,
//     idempotently marked via notified_expired_at.
//
// Idempotency is essential because Firestore's pubsub schedule offers
// at-least-once delivery — without the markers we'd notify twice on a
// retry. The markers themselves act as the cursor: any bon whose
// notified_*_at is already set is excluded from the result set on the
// next run.
//
// Bons without a valid_until_at (evergreen — merchant did not enable
// validity) are filtered out by the index; they never expire and never
// generate alerts.
//
// Scheduled at the SAME 09:00 Europe/Paris slot as the existing
// dailyScheduledTriggers — keeps "user-visible activity" centred at one
// predictable time of day rather than dripping notifications at random
// hours.
//
// Required Firestore index: collection-group `loyalty_bons` on
// (redeemed_at ASC, notified_expired_at ASC, valid_until_at ASC) for the
// expired query, and a parallel one with notified_expiring_at for the
// expiring query. Deploy via `firebase deploy --only firestore:indexes`
// after adding the entries to firestore.indexes.json.
export const dailyBonExpirationScan = functions
  .region("europe-west1")
  .runWith({ timeoutSeconds: 540, memory: "512MB" })
  .pubsub.schedule("0 9 * * *")
  .timeZone("Europe/Paris")
  .onRun(async () => {
    functions.logger.info("Running daily bon expiration scan");
    const now = admin.firestore.Timestamp.now();
    const inThreeDays = admin.firestore.Timestamp.fromMillis(
      now.toMillis() + 3 * 24 * 60 * 60 * 1000
    );

    // 1) Bons that have expired and weren't notified yet.
    let expiredCount = 0;
    try {
      const expiredSnap = await db
        .collectionGroup("loyalty_bons")
        .where("redeemed_at", "==", null)
        .where("notified_expired_at", "==", null)
        .where("valid_until_at", "<=", now)
        .get();
      await processInChunks(expiredSnap.docs, 20, async (doc) => {
        const userId = doc.ref.parent.parent?.id;
        if (!userId) return;
        const data = doc.data();
        const merchantId = String(data.merchant_id ?? "");
        const description = String(data.description ?? "votre bon fidélité");
        try {
          // Push notification — write to user's notifications subcollection,
          // onNotificationCreated forwards the FCM push.
          await db
            .collection("users")
            .doc(userId)
            .collection("notifications")
            .add({
              client_id: userId,
              merchant_id: merchantId,
              merchant_name: "",
              type: "bon_expired",
              title: "Bon expiré",
              body: `${description} a expiré.`,
              is_read: false,
              created_at: admin.firestore.FieldValue.serverTimestamp(),
            });
          await doc.ref.update({
            notified_expired_at: admin.firestore.FieldValue.serverTimestamp(),
          });
          expiredCount++;
        } catch (e) {
          functions.logger.warn("expired-bon notify failed", {
            userId,
            bonId: doc.id,
            error: e,
          });
        }
      });
    } catch (e) {
      functions.logger.error("expired bon scan failed", { error: e });
    }

    // 2) Bons expiring within 3 days, not yet notified, not yet expired.
    let expiringCount = 0;
    try {
      const expiringSnap = await db
        .collectionGroup("loyalty_bons")
        .where("redeemed_at", "==", null)
        .where("notified_expiring_at", "==", null)
        .where("valid_until_at", "<=", inThreeDays)
        .where("valid_until_at", ">", now)
        .get();
      await processInChunks(expiringSnap.docs, 20, async (doc) => {
        const userId = doc.ref.parent.parent?.id;
        if (!userId) return;
        const data = doc.data();
        const merchantId = String(data.merchant_id ?? "");
        const description = String(data.description ?? "votre bon fidélité");
        const validUntil = data.valid_until_at as
          | admin.firestore.Timestamp
          | undefined;
        const daysLeft = validUntil
          ? Math.max(
              0,
              Math.ceil(
                (validUntil.toMillis() - now.toMillis()) /
                  (1000 * 60 * 60 * 24)
              )
            )
          : 0;
        try {
          await db
            .collection("users")
            .doc(userId)
            .collection("notifications")
            .add({
              client_id: userId,
              merchant_id: merchantId,
              merchant_name: "",
              type: "bon_expiring",
              title: "Bon bientôt expiré",
              body: `${description} expire dans ${daysLeft} jour${
                daysLeft > 1 ? "s" : ""
              }.`,
              is_read: false,
              created_at: admin.firestore.FieldValue.serverTimestamp(),
            });
          await doc.ref.update({
            notified_expiring_at: admin.firestore.FieldValue.serverTimestamp(),
          });
          expiringCount++;
        } catch (e) {
          functions.logger.warn("expiring-bon notify failed", {
            userId,
            bonId: doc.id,
            error: e,
          });
        }
      });
    } catch (e) {
      functions.logger.error("expiring bon scan failed", { error: e });
    }

    functions.logger.info("Bon expiration scan complete", {
      expiredCount,
      expiringCount,
    });
    return null;
  });

// ─── 8. Scheduled notifications tick ──────────────────────────────────────────
//
// Counterpart to the immediate quick-send path. Merchants who pick
// "Programmer plus tard" write to merchants/{mid}/scheduled_notifications
// instead of firing the SendMerchantNotification use case directly. This
// pubsub-on-tick CF (every 5 minutes Europe/Paris) promotes pending
// docs whose scheduled_at <= now into sent docs by mirroring the same
// fan-out the existing immediate path does (segment + blocklist filter,
// per-client notification doc write that triggers onNotificationCreated
// for FCM).
//
// Idempotency: pending → processing (claim txn) → sent | failed.
// Once follower inbox writes start, fanout_started_at is set and the
// catch path must NEVER return the doc to pending (that re-spammed
// followers every 5 minutes). Pre-fanout errors may retry up to
// SCHEDULED_NOTIF_MAX_ATTEMPTS; stuck "processing" docs older than
// STALE_PROCESSING_MS are recovered on later ticks.
//
// Quota: same rule as immediate sends (see notification_quota_core.ts —
// currently disabled). If the merchant is over quota when a scheduled
// notif fires, the doc is marked
// `failed` with reason `quota_exceeded` rather than dropped — the
// merchant can see why it didn't go out.
//
// Required Firestore index: collection-group scheduled_notifications
// on (status ASC, scheduled_at ASC). status==processing recovery uses
// a single-field collection-group query (auto-indexed).
export const processScheduledNotifications = functions
  .region("europe-west1")
  .runWith({ timeoutSeconds: 540, memory: "512MB" })
  .pubsub.schedule("*/5 * * * *")
  .timeZone("Europe/Paris")
  .onRun(async () => {
    const now = admin.firestore.Timestamp.now();
    const nowMs = now.toMillis();
    let processed = 0;
    let failedQuota = 0;
    let staleRecovered = 0;

    // ── Recover stuck "processing" (timeout / instance kill) ───────────
    try {
      const processingSnap = await db
        .collectionGroup("scheduled_notifications")
        .where("status", "==", "processing")
        .get();
      await processInChunks(processingSnap.docs, 10, async (doc) => {
        const data = doc.data() ?? {};
        const started = data.processing_started_at as
          | admin.firestore.Timestamp
          | undefined;
        const startedMs = started?.toMillis?.() ?? 0;
        // Missing timestamp → treat as immediately stale.
        const ageMs = startedMs > 0 ? nowMs - startedMs : STALE_PROCESSING_MS + 1;
        const attempts = Number(data.attempts ?? 1);
        const fanoutStarted = data.fanout_started_at != null;
        const disposition = dispositionForStaleProcessing({
          fanoutStarted,
          attempts,
          processingAgeMs: ageMs,
        });
        if (disposition.action === "noop") return;
        try {
          if (disposition.action === "retry_pending") {
            await doc.ref.update({ status: "pending" });
          } else {
            await doc.ref.update({
              status: "failed",
              failure_reason: disposition.reason,
              sent_at: admin.firestore.FieldValue.serverTimestamp(),
            });
          }
          staleRecovered++;
        } catch (e) {
          functions.logger.warn("scheduled-notifs stale recovery failed", {
            docId: doc.id,
            error: e,
          });
        }
      });
    } catch (e) {
      functions.logger.error("scheduled-notifs processing query failed", {
        error: e,
      });
    }

    let pendingSnap: admin.firestore.QuerySnapshot;
    try {
      pendingSnap = await db
        .collectionGroup("scheduled_notifications")
        .where("status", "==", "pending")
        .where("scheduled_at", "<=", now)
        .get();
    } catch (e) {
      functions.logger.error("scheduled-notifs query failed", { error: e });
      return null;
    }

    // Bounded concurrency — 10 docs at a time keeps Firestore reads
    // sane even when the queue is large. Each doc spawns its own
    // followers-list read + per-follower writes; sequential within
    // the chunk is fine, parallel between chunks isn't worth the
    // contention risk on the merchant doc (quota write).
    await processInChunks(pendingSnap.docs, 10, async (doc) => {
      const merchantId = doc.ref.parent.parent?.id;
      if (!merchantId) return;
      const data = doc.data();
      const text: string = (data.text ?? "").toString();
      const audience: string = data.audience ?? "Tous mes clients";
      const rawSegments: unknown = data.segments;
      const segments: string[] = Array.isArray(rawSegments)
        ? rawSegments.filter((s): s is string => typeof s === "string")
        : [];

      let attempts = 0;
      let fanoutStarted = false;
      let sent = 0;

      try {
        // Atomic claim — pending → processing, bump attempts.
        // If attempts would exceed max, fail permanently instead.
        const claimed = await db.runTransaction<{
          ok: boolean;
          attempts: number;
        } | null>(async (tx) => {
          const fresh = await tx.get(doc.ref);
          if (!fresh.exists) return null;
          if (fresh.data()?.status !== "pending") return null;
          const nextAttempts = Number(fresh.data()?.attempts ?? 0) + 1;
          if (nextAttempts > SCHEDULED_NOTIF_MAX_ATTEMPTS) {
            tx.update(doc.ref, {
              status: "failed",
              failure_reason: "max_attempts",
              attempts: nextAttempts,
              sent_at: admin.firestore.FieldValue.serverTimestamp(),
            });
            return { ok: false, attempts: nextAttempts };
          }
          tx.update(doc.ref, {
            status: "processing",
            attempts: nextAttempts,
            processing_started_at:
              admin.firestore.FieldValue.serverTimestamp(),
          });
          return { ok: true, attempts: nextAttempts };
        });
        if (!claimed?.ok) return;
        attempts = claimed.attempts;

        // Quota check — same rule as the app (free plan only, and only once
        // the quota is enabled). Failing this is a final state.
        const merchantSnap = await db
          .collection("merchants")
          .doc(merchantId)
          .get();
        const merchantData = merchantSnap.data() ?? {};
        const merchantName: string = resolveMerchantPublicName(merchantData);

        if (isOverWeeklyNotificationQuota(merchantData, nowMs)) {
          await doc.ref.update({
            status: "failed",
            failure_reason: "quota_exceeded",
            sent_at: admin.firestore.FieldValue.serverTimestamp(),
          });
          failedQuota++;
          return;
        }

        const followerIds = await getFollowerIds(merchantId);
        if (followerIds.length === 0) {
          await doc.ref.update({
            status: "failed",
            failure_reason: "no_followers",
            sent_at: admin.firestore.FieldValue.serverTimestamp(),
          });
          return;
        }

        let targetIds = followerIds;
        if (audience === "Certains clients" && segments.length > 0) {
          // Same segments as the app (shop thresholds, manual labels).
          // If any target's segment cannot be read, nothing is written: the
          // error below is a pre-fan-out failure, so the doc goes back to
          // `pending` (up to SCHEDULED_NOTIF_MAX_ATTEMPTS) and a later tick
          // retries. A failure is never counted as "nouveau".
          const thresholds = await loadSegmentThresholds(merchantId);
          const filtered: string[] = [];
          let unclassified = 0;
          await processInChunks(targetIds, 32, async (clientId) => {
            try {
              const seg = await getClientSegment(
                clientId,
                merchantId,
                thresholds
              );
              if (autoNotificationSegmentMatches(seg, segments)) {
                filtered.push(clientId);
              }
            } catch {
              unclassified++;
            }
          });
          if (unclassified > 0) {
            throw new SegmentsUnavailableError(
              merchantId,
              "scheduled_segments",
              `${unclassified} client(s) unclassified — retry next tick`
            );
          }
          targetIds = filtered;
        }

        if (targetIds.length > 0) {
          const after: string[] = [];
          await processInChunks(targetIds, 16, async (clientId) => {
            const blocked = await isMerchantBlockedByClient(
              clientId,
              merchantId
            );
            if (!blocked) after.push(clientId);
          });
          targetIds = after;
        }

        if (targetIds.length === 0) {
          await doc.ref.update({
            status: "sent",
            sent_count: 0,
            sent_at: admin.firestore.FieldValue.serverTimestamp(),
          });
          return;
        }

        const sentNotifRef = db
          .collection("merchants")
          .doc(merchantId)
          .collection("sent_notifications")
          .doc();
        await sentNotifRef.set({
          merchant_id: merchantId,
          text,
          audience,
          segments,
          sent_count: 0,
          open_count: 0,
          sent_at: admin.firestore.FieldValue.serverTimestamp(),
          source: "scheduled",
          scheduled_notification_id: doc.id,
        });

        // Point of no return for retries: inbox writes (and thus FCM) follow.
        await doc.ref.update({
          fanout_started_at: admin.firestore.FieldValue.serverTimestamp(),
          sent_notification_id: sentNotifRef.id,
        });
        fanoutStarted = true;

        await processInChunks(targetIds, 32, async (clientId) => {
          try {
            await db
              .collection("users")
              .doc(clientId)
              .collection("notifications")
              .add({
                client_id: clientId,
                merchant_id: merchantId,
                merchant_name: merchantName,
                type: "auto",
                title: merchantName,
                body: text,
                is_read: false,
                sent_notification_id: sentNotifRef.id,
                created_at: admin.firestore.FieldValue.serverTimestamp(),
              });
            sent++;
          } catch (e) {
            functions.logger.warn("scheduled notif write failed", {
              merchantId,
              clientId,
              error: e,
            });
          }
        });

        await sentNotifRef.set({ sent_count: sent }, { merge: true });

        await db.runTransaction(async (tx) => {
          const merchantRef = db.collection("merchants").doc(merchantId);
          const fresh = await tx.get(merchantRef);
          const fdata = fresh.data() ?? {};
          const fCount: number = Number(fdata.weekly_notif_sent_count ?? 0);
          const fReset = fdata.weekly_notif_reset_at;
          const fWindowOpen =
            fReset &&
            nowMs - fReset.toMillis() < NOTIFICATION_QUOTA_WINDOW_MS;
          tx.update(merchantRef, {
            weekly_notif_sent_count: fWindowOpen ? fCount + 1 : 1,
            weekly_notif_reset_at: fWindowOpen
              ? fReset
              : admin.firestore.FieldValue.serverTimestamp(),
          });
        });

        await doc.ref.update({
          status: "sent",
          sent_count: sent,
          sent_at: admin.firestore.FieldValue.serverTimestamp(),
        });
        processed++;
      } catch (e) {
        functions.logger.error("scheduled notif processing failed", {
          merchantId,
          docId: doc.id,
          attempts,
          fanoutStarted,
          sent,
          error: e,
        });
        const disposition = dispositionAfterScheduledNotifError({
          fanoutStarted,
          attempts,
        });
        try {
          if (disposition.action === "retry_pending") {
            await doc.ref.update({ status: "pending" });
          } else {
            const failUpdate: Record<string, unknown> = {
              status: "failed",
              failure_reason: disposition.reason,
              sent_at: admin.firestore.FieldValue.serverTimestamp(),
            };
            if (fanoutStarted) {
              failUpdate.sent_count = sent;
            }
            await doc.ref.update(failUpdate);
          }
        } catch {
          /* swallow */
        }
      }
    });

    functions.logger.info("Scheduled notifications tick complete", {
      processed,
      failedQuota,
      staleRecovered,
    });
    return null;
  });

// ─── RGPD: account deletion with cascade ──────────────────────────────────────
//
// `user.delete()` / Console Auth deletion only removes the Firebase Auth
// account — Firestore (loyalty progress, push tokens, notifications, merchant
// doc) and Storage survive. That violates GDPR erasure and Apple 5.1.1.
//
// Shared cascade (callable + Auth onDelete):
//   1. Read users/{uid} for merchant_id + indexed email / phone (Auth event
//      hints fill gaps when the doc is already gone).
//   2. Delete merchants/*/loyalty_clients|pending_clients|active_validations|clients
//      docs whose id is this uid (collection-group + follow fallback).
//   3. Remove data_export_requests/{uid}.
//   4. Delete Storage prefix users/{uid}/.
//   5. Recursively delete users/{uid}.
//   6. Delete merchants/{merchant_id} (+ Storage) ONLY when that merchant doc
//      exists and owner_uid === uid. Never trust a client-writable
//      users.merchant_id alone (spoof / active-store pointer / team member).
//   7. Free email_index / phone_index (by known ids + uid query).
//
// Idempotent best-effort — safe if purgeAccount already cleaned then Auth
// delete fires onAuthUserDeleted, or Console delete runs the trigger alone.
// Batch Admin deleteUsers() does NOT fire onDelete — delete one-by-one.

type CascadeContactHints = {
  email?: string | null;
  phone?: string | null;
};

async function deleteIndexDocsForUid(
  collection: "email_index" | "phone_index",
  uid: string,
  knownDocId?: string
): Promise<void> {
  const ids = new Set<string>();
  if (knownDocId?.trim()) ids.add(knownDocId.trim());

  try {
    const snap = await db.collection(collection).where("uid", "==", uid).get();
    for (const doc of snap.docs) {
      ids.add(doc.id);
    }
  } catch (e) {
    functions.logger.warn(`cascadeEraseUserData: ${collection} uid query failed`, {
      uid,
      error: e,
    });
  }

  for (const id of ids) {
    try {
      await db.collection(collection).doc(id).delete();
    } catch (e) {
      functions.logger.warn(`cascadeEraseUserData: ${collection} delete failed`, {
        uid,
        id,
        error: e,
      });
    }
  }
}

/**
 * Wipe Firestore + Storage for [uid]. Does not touch Firebase Auth.
 * [hints] come from the Auth onDelete event when the user doc is missing.
 */
async function cascadeEraseUserData(
  uid: string,
  hints: CascadeContactHints = {}
): Promise<{ merchantId: string | null }> {
  functions.logger.info("cascadeEraseUserData: starting", { uid });

  let merchantId: string | undefined;
  let lowercaseEmail: string | undefined;
  let phoneId: string | undefined;

  try {
    const userDoc = await db.collection("users").doc(uid).get();
    const data = userDoc.data() ?? {};
    merchantId = (data.merchant_id as string | undefined) || undefined;
    const email = (data.email as string | undefined) || "";
    lowercaseEmail = email ? email.trim().toLowerCase() : undefined;
    phoneId = (data.phone as string | undefined) || undefined;
  } catch (e) {
    functions.logger.warn("cascadeEraseUserData: user doc read failed", {
      uid,
      error: e,
    });
  }

  const hintEmail = hints.email?.trim().toLowerCase();
  if (!lowercaseEmail && hintEmail) lowercaseEmail = hintEmail;
  const hintPhone = hints.phone?.trim();
  if (!phoneId && hintPhone) phoneId = hintPhone;

  await deleteAllMerchantClientFootprintForUid(uid);

  try {
    await db.collection("data_export_requests").doc(uid).delete();
  } catch (e) {
    functions.logger.warn("cascadeEraseUserData: data_export_requests delete failed", {
      uid,
      error: e,
    });
  }

  await deleteStoragePrefix(`users/${uid}`);

  try {
    await db.recursiveDelete(db.collection("users").doc(uid));
  } catch (e) {
    functions.logger.error("cascadeEraseUserData: recursiveDelete users failed", {
      uid,
      error: e,
    });
  }

  // Only erase a shop the deleted user actually owns. users.merchant_id is
  // client-writable (active store / onboarding link) and must not authorize
  // destroying another merchant's tree + Storage.
  let deletedMerchantId: string | null = null;
  if (merchantId) {
    let owned = false;
    let ownerUid: string | null = null;
    let merchantExists = false;
    try {
      const merchantSnap = await db.collection("merchants").doc(merchantId).get();
      merchantExists = merchantSnap.exists;
      const rawOwner = merchantSnap.data()?.owner_uid;
      ownerUid = typeof rawOwner === "string" ? rawOwner : null;
      owned = merchantExists && ownerUid === uid;
    } catch (e) {
      functions.logger.warn(
        "cascadeEraseUserData: merchant ownership check failed — skipping merchant delete",
        { uid, merchantId, error: e }
      );
    }

    if (!owned) {
      functions.logger.warn(
        "cascadeEraseUserData: refusing to delete merchant — owner_uid mismatch or missing",
        {
          uid,
          merchantId,
          exists: merchantExists,
          ownerUid,
        }
      );
    } else {
      await deleteStoragePrefix(`merchants/${merchantId}`);
      try {
        await db.recursiveDelete(db.collection("merchants").doc(merchantId));
        deletedMerchantId = merchantId;
      } catch (e) {
        functions.logger.error(
          "cascadeEraseUserData: recursiveDelete merchants failed",
          { uid, merchantId, error: e }
        );
      }
    }
  }

  await deleteIndexDocsForUid("email_index", uid, lowercaseEmail);
  await deleteIndexDocsForUid("phone_index", uid, phoneId);

  functions.logger.info("cascadeEraseUserData: completed", {
    uid,
    merchantIdPointed: merchantId ?? null,
    merchantIdDeleted: deletedMerchantId,
  });
  return { merchantId: deletedMerchantId };
}

/**
 * In-app account deletion (GDPR / App Store 5.1.1). Cascades data then
 * deletes the Auth user (which also fires [onAuthUserDeleted] — idempotent).
 */
export const purgeAccount = functions
  .region("europe-west1")
  .runWith({ timeoutSeconds: 540, memory: "1GB" })
  .https.onCall(async (_data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "Sign in required to delete account."
      );
    }
    const uid = context.auth.uid;
    functions.logger.info("purgeAccount: starting", { uid });

    const { merchantId } = await cascadeEraseUserData(uid);

    try {
      await admin.auth().deleteUser(uid);
    } catch (e: unknown) {
      // Mid-failed previous run, or Console already removed Auth — Firestore
      // footprint is what matters for GDPR.
      const code = (e as { code?: string })?.code;
      if (code !== "auth/user-not-found") {
        functions.logger.error("purgeAccount: auth deleteUser failed", {
          uid,
          error: e,
        });
        throw new functions.https.HttpsError(
          "internal",
          "Auth deletion failed; please retry."
        );
      }
    }

    functions.logger.info("purgeAccount: completed", {
      uid,
      merchantId,
    });
    return { ok: true };
  });

/**
 * Console / Admin SDK / client Auth deletion — cascade Firestore + Storage
 * when Auth is removed outside [purgeAccount] (or after it).
 *
 * Auth triggers (1st gen) must run in us-central1.
 * Does not fire for Admin batch deleteUsers([...]).
 */
export const onAuthUserDeleted = functions
  .region("us-central1")
  .runWith({ timeoutSeconds: 540, memory: "1GB" })
  .auth.user()
  .onDelete(async (user) => {
    functions.logger.info("onAuthUserDeleted: starting", { uid: user.uid });
    await cascadeEraseUserData(user.uid, {
      email: user.email,
      phone: user.phoneNumber,
    });
  });

// ─── Admin CRM — retention sweep ─────────────────────────────────────────────
//
// The back-office never hard-deletes. `adminSoftDeleteUser` /
// `adminSoftDeleteMerchant` stamp `deleted_at` and revoke access immediately;
// this job performs the irreversible cascade once the grace period expires,
// which gives an admin a window to undo a mistake and gives a client a window
// to dispute.
//
// Users are processed before stores on purpose: [cascadeEraseUserData] already
// removes `merchants/{merchant_id}` for an owner, so a store soft-deleted
// through the owner cascade is gone by the time the store pass runs, and its
// query simply finds nothing.
//
// Lives here rather than in `admin/` because it reuses [cascadeEraseUserData]
// — the same cascade behind in-app account deletion and the Auth onDelete
// trigger. One deletion path, exercised three ways, is far safer than a
// second implementation that can drift.

const SOFT_DELETE_RETENTION_DAYS = 30;

/** Cap per run so one sweep cannot exhaust the 540s budget. */
const PURGE_BATCH_LIMIT = 50;

function softDeleteCutoff(): Date {
  return new Date(
    Date.now() - SOFT_DELETE_RETENTION_DAYS * 24 * 60 * 60 * 1000
  );
}

/** Hard-delete users whose grace period has expired. */
async function purgeExpiredUsers(cutoff: Date): Promise<number> {
  const snap = await db
    .collection("users")
    .where("deleted_at", "<=", cutoff)
    .orderBy("deleted_at")
    .limit(PURGE_BATCH_LIMIT)
    .get();

  let purged = 0;
  for (const doc of snap.docs) {
    const uid = doc.id;
    try {
      await cascadeEraseUserData(uid);
      try {
        await admin.auth().deleteUser(uid);
      } catch (e: unknown) {
        if ((e as { code?: string })?.code !== "auth/user-not-found") throw e;
      }
      purged++;
      functions.logger.info("purgeSoftDeleted: user purged", { uid });
    } catch (e) {
      // Leave `deleted_at` in place so the next run retries this account.
      functions.logger.error("purgeSoftDeleted: user purge failed", {
        uid,
        error: e,
      });
    }
  }
  return purged;
}

/** Hard-delete stores soft-deleted on their own (owner account retained). */
async function purgeExpiredMerchants(cutoff: Date): Promise<number> {
  const snap = await db
    .collection("merchants")
    .where("deleted_at", "<=", cutoff)
    .orderBy("deleted_at")
    .limit(PURGE_BATCH_LIMIT)
    .get();

  let purged = 0;
  for (const doc of snap.docs) {
    const merchantId = doc.id;
    const ownerUid = doc.data()?.owner_uid as string | undefined;
    try {
      await deleteStoragePrefix(`merchants/${merchantId}`);
      await db.recursiveDelete(doc.ref);

      // Detach the owner so the app does not route them into a storefront
      // that no longer exists. The account itself survives.
      if (ownerUid) {
        try {
          await db.collection("users").doc(ownerUid).update({
            merchant_id: null,
            updated_at: admin.firestore.FieldValue.serverTimestamp(),
          });
        } catch (e) {
          functions.logger.warn("purgeSoftDeleted: owner detach failed", {
            merchantId,
            ownerUid,
            error: e,
          });
        }
      }

      purged++;
      functions.logger.info("purgeSoftDeleted: merchant purged", {
        merchantId,
      });
    } catch (e) {
      functions.logger.error("purgeSoftDeleted: merchant purge failed", {
        merchantId,
        error: e,
      });
    }
  }
  return purged;
}

/**
 * Daily sweep that turns expired soft deletes into real ones.
 *
 * Runs at 03:00 Europe/Paris, off-peak. Each failure is logged and left for
 * the next run rather than aborting the sweep, so one wedged account cannot
 * block every other pending deletion.
 */
export const purgeSoftDeletedRecords = functions
  .region("europe-west1")
  .runWith({ timeoutSeconds: 540, memory: "1GB" })
  .pubsub.schedule("0 3 * * *")
  .timeZone("Europe/Paris")
  .onRun(async () => {
    const cutoff = softDeleteCutoff();
    functions.logger.info("purgeSoftDeleted: starting", {
      cutoff: cutoff.toISOString(),
      retentionDays: SOFT_DELETE_RETENTION_DAYS,
    });

    const users = await purgeExpiredUsers(cutoff);
    const merchants = await purgeExpiredMerchants(cutoff);

    functions.logger.info("purgeSoftDeleted: completed", {
      usersPurged: users,
      merchantsPurged: merchants,
    });
    return null;
  });

// ─── Admin CRM — callable endpoints ──────────────────────────────────────────
//
// Re-exported so the Firebase CLI discovers them. The modules resolve
// `admin.firestore()` lazily because these `require` calls are hoisted above
// the `admin.initializeApp()` at the top of this file.
export {
  adminListMerchants,
  adminGetMerchant,
  adminCreateMerchant,
  adminUpdateMerchant,
  adminSetMerchantStatus,
  adminSoftDeleteMerchant,
  adminRestoreMerchant,
} from "./admin/crm_merchants";

export { adminGetOverview } from "./admin/crm_overview";

export {
  adminListUsers,
  adminGetUser,
  adminCreateClient,
  adminUpdateUser,
  adminSetUserStatus,
  adminSoftDeleteUser,
  adminRestoreUser,
} from "./admin/crm_clients";

export {
  adminGetForceUpdate,
  adminSetForceUpdate,
} from "./admin/crm_force_update";

export {
  adminListYuztooNews,
  adminUpsertYuztooNews,
  adminSetYuztooNewsRelease,
  adminSetYuztooNewsActive,
  adminDeleteYuztooNews,
  crmBridgeYuztooNews,
} from "./admin/crm_yuztoo_news";

export { crmBridgeCmsCatalog } from "./admin/crm_cms_catalog";
