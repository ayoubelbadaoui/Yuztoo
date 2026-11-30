/**
 * Client CRM segments for notification targeting — pure helpers, no Firebase.
 *
 * Mirrors the app (`ClientGratificationConfig.fromMap` / `segmentKeyFor` and
 * `FirestoreClientLoyaltyRepository.getClientSegments`) so a client is put in
 * the same segment on the server as in the merchant's CRM view:
 *   - thresholds come from `merchants/{id}.gratification_config`
 *     (defaults 3 / 10 / 60 when absent);
 *   - the visit anchor is `last_passage_at`, else legacy `updated_at`;
 *   - whole days since that visit (like Dart `Duration.inDays`);
 *   - no loyalty row = `nouveau` — ONLY after a successful read.
 */

export interface SegmentThresholds {
  habitue: number;
  vip: number;
  inactifAfterDays: number;
}

export const DEFAULT_SEGMENT_THRESHOLDS: SegmentThresholds = {
  habitue: 3,
  vip: 10,
  inactifAfterDays: 60,
};

/** Segments a merchant can set manually (`merchants/{id}/clients/{uid}`). */
export const KNOWN_CLIENT_SEGMENTS = new Set([
  "vip",
  "habitue",
  "nouveau",
  "inactif",
  "abonne",
]);

/** `gratification_config` map → thresholds (same fallbacks as the app). */
export function thresholdsFromGratificationConfig(
  raw: unknown
): SegmentThresholds {
  const map =
    raw && typeof raw === "object" ? (raw as Record<string, unknown>) : {};
  const count = (key: string, fallback: number): number => {
    const v = map[key];
    return typeof v === "number" && Number.isFinite(v) ? Math.trunc(v) : fallback;
  };
  return {
    habitue: count("habituel_threshold", DEFAULT_SEGMENT_THRESHOLDS.habitue),
    vip: count("vip_threshold", DEFAULT_SEGMENT_THRESHOLDS.vip),
    inactifAfterDays: count(
      "inactif_after_days",
      DEFAULT_SEGMENT_THRESHOLDS.inactifAfterDays
    ),
  };
}

export function segmentFor(
  validatedPassages: number,
  daysSinceLastVisit: number,
  t: SegmentThresholds = DEFAULT_SEGMENT_THRESHOLDS
): string {
  if (daysSinceLastVisit > t.inactifAfterDays) return "inactif";
  if (validatedPassages >= t.vip) return "vip";
  if (validatedPassages >= t.habitue) return "habitue";
  return "nouveau";
}

type TimestampLike = { toDate: () => Date };

const isTimestamp = (v: unknown): v is TimestampLike =>
  !!v && typeof (v as TimestampLike).toDate === "function";

/** Segment of one `loyalty_clients` row; `undefined` row → `nouveau`. */
export function segmentFromLoyaltyRow(
  row: Record<string, unknown> | undefined,
  nowMs: number,
  t: SegmentThresholds = DEFAULT_SEGMENT_THRESHOLDS
): string {
  if (!row) return "nouveau";
  const validated =
    typeof row.validated_passages === "number" ? row.validated_passages : 0;
  const anchor = isTimestamp(row.last_passage_at)
    ? row.last_passage_at
    : isTimestamp(row.updated_at)
      ? row.updated_at
      : undefined;
  const days = anchor
    ? Math.floor((nowMs - anchor.toDate().getTime()) / 86_400_000)
    : 999;
  return segmentFor(validated, days, t);
}

/** Valid manual label of a `merchants/{id}/clients/{uid}` doc, else null. */
export function manualSegmentOf(
  data: Record<string, unknown> | undefined
): string | null {
  const v = data?.manual_segment;
  if (typeof v !== "string") return null;
  const trimmed = v.trim();
  return trimmed.length > 0 && KNOWN_CLIENT_SEGMENTS.has(trimmed)
    ? trimmed
    : null;
}

/**
 * Thrown when the CRM data a targeted send depends on could not be read.
 * Callers must then send to nobody they cannot classify — never treat the
 * failure as "no loyalty row" (which would make everyone `nouveau`).
 */
export class SegmentsUnavailableError extends Error {
  constructor(
    readonly merchantId: string,
    readonly step: string,
    readonly reason: unknown
  ) {
    super(`CRM segments unavailable for ${merchantId} (${step})`);
    this.name = "SegmentsUnavailableError";
  }
}
