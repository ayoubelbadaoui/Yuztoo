/**
 * Server-side targeted promotion fan-out (onPromotionCreated).
 *
 * Runs the REAL trigger handler from ../index against an in-memory Firestore
 * (support/fake_firestore) in which chosen reads fail like an unavailable
 * backend. Mirrors the app-side regressions RB-2a/b/c
 * (test/feature/client_notification/application/promotion_segment_audience_test.dart).
 */
import { ts } from "./support/fake_firestore";
import { fakeDb as mockDb, handler } from "./support/firebase_mocks";

jest.mock("firebase-admin", () =>
  // eslint-disable-next-line @typescript-eslint/no-var-requires
  require("./support/firebase_mocks").adminMock()
);
jest.mock("firebase-functions", () =>
  // eslint-disable-next-line @typescript-eslint/no-var-requires
  require("./support/firebase_mocks").functionsMock()
);

// eslint-disable-next-line @typescript-eslint/no-var-requires
require("../index");

const M = "shop-a";
const LOYALTY = `merchants/${M}/loyalty_clients`;
const MANUAL = `merchants/${M}/clients`;

function seedShop(gratification?: Record<string, unknown>) {
  mockDb.seed(`merchants/${M}`, {
    owner_uid: "owner",
    name: "Boulangerie Alpha",
    ...(gratification ? { gratification_config: gratification } : {}),
  });
}

function follow(uid: string) {
  mockDb.seed(`users/${uid}/followed_merchants/${M}`, { merchant_id: M });
}

function passages(uid: string, n: number) {
  mockDb.seed(`${LOYALTY}/${uid}`, {
    validated_passages: n,
    last_passage_at: ts(new Date()),
    updated_at: ts(new Date()),
  });
}

async function createPromotion(fields: Record<string, unknown>) {
  await handler("create:merchants/{merchantId}/promotions/{promoId}")(
    { data: () => ({ title: "Bienvenue", is_online: true, ...fields }) },
    { params: { merchantId: M, promoId: "promo-1" } }
  );
}

const targeted = (targets: string[]) => ({
  client_type: "premium",
  target_segments: targets,
});

const recipients = () => mockDb.notificationsFor().map((n) => n.uid).sort();

beforeEach(() => {
  mockDb.docs.clear();
  mockDb.writes.length = 0;
  mockDb.failingReads.clear();
});

describe("onPromotionCreated — a failed CRM read never widens a targeted promotion", () => {
  test("SRV-1a loyalty rows unreadable → no notification (not sent to the VIP)", async () => {
    seedShop();
    follow("f_new");
    follow("f_vip");
    passages("f_vip", 12);
    mockDb.failingReads.add(LOYALTY);

    await createPromotion(targeted(["nouveau"]));

    expect(recipients()).toEqual([]);
  });

  test("SRV-1b manual labels unreadable → no notification (not sent to a labelled VIP)", async () => {
    seedShop();
    follow("f_new");
    follow("f_labelled_vip");
    mockDb.seed(`${MANUAL}/f_labelled_vip`, { manual_segment: "vip" });
    mockDb.failingReads.add(MANUAL);

    await createPromotion(targeted(["nouveau"]));

    expect(recipients()).toEqual([]);
  });
});

describe("onPromotionCreated — the shop's own thresholds decide segments", () => {
  test("SRV-2 shop VIP from 4 passages: a 4-passage client is VIP, not habitué", async () => {
    seedShop({ habituel_threshold: 2, vip_threshold: 4 });
    follow("f_four");
    passages("f_four", 4);

    await createPromotion(targeted(["habitue"]));
    expect(recipients()).toEqual([]);

    mockDb.writes.length = 0;
    await createPromotion(targeted(["vip"]));
    expect(recipients()).toEqual(["f_four"]);
  });
});

describe("onPromotionCreated — controls (successful reads)", () => {
  test("genuinely new follower → nouveau, notified; known VIP excluded", async () => {
    seedShop();
    follow("f_new");
    follow("f_vip");
    passages("f_vip", 12);

    await createPromotion(targeted(["nouveau"]));

    expect(recipients()).toEqual(["f_new"]);
    expect(mockDb.notificationsFor()[0].id).toBe("promo_promo-1");
  });

  test("manual label wins over the computed segment", async () => {
    seedShop();
    follow("f_new");
    follow("f_labelled_vip");
    mockDb.seed(`${MANUAL}/f_labelled_vip`, { manual_segment: "vip" });

    await createPromotion(targeted(["vip"]));

    expect(recipients()).toEqual(["f_labelled_vip"]);
  });

  test("default thresholds when the shop has none (3 → habitué, 10 → VIP)", async () => {
    seedShop();
    follow("f_three");
    follow("f_ten");
    passages("f_three", 3);
    passages("f_ten", 10);

    await createPromotion(targeted(["habitue"]));
    expect(recipients()).toEqual(["f_three"]);
  });

  test("untargeted promotion reads no CRM: everyone, even with the CRM down", async () => {
    seedShop();
    follow("f_new");
    follow("f_vip");
    mockDb.failingReads.add(LOYALTY);
    mockDb.failingReads.add(MANUAL);

    await createPromotion({ client_type: "gratuit", target_segments: [] });

    expect(recipients()).toEqual(["f_new", "f_vip"]);
  });

  test("a client who blocked the shop is never notified", async () => {
    seedShop();
    follow("f_new");
    follow("f_blocker");
    mockDb.seed(`users/f_blocker/blocked_merchants/${M}`, { at: 1 });

    await createPromotion({ client_type: "gratuit" });

    expect(recipients()).toEqual(["f_new"]);
  });

  test("offline promotion → nobody", async () => {
    seedShop();
    follow("f_new");

    await createPromotion({ is_online: false });

    expect(recipients()).toEqual([]);
  });
});
