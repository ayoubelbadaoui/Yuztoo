/**
 * Targeted AUTOMATIC and SCHEDULED merchant notifications: a failed CRM read
 * must never count as "nouveau" (which sent « nouveaux clients » messages to
 * VIPs). Runs the real triggers from ../index against the in-memory
 * Firestore of ./support.
 */
import { ts } from "./support/fake_firestore";
import { fakeDb, handler } from "./support/firebase_mocks";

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
const SCHEDULED = `merchants/${M}/scheduled_notifications/s1`;

function seedShop(extra: Record<string, unknown> = {}) {
  fakeDb.seed(`merchants/${M}`, {
    owner_uid: "owner",
    name: "Boulangerie Alpha",
    ...extra,
  });
}

function follow(uid: string) {
  fakeDb.seed(`users/${uid}/followed_merchants/${M}`, { merchant_id: M });
}

function passages(uid: string, n: number) {
  fakeDb.seed(`${LOYALTY}/${uid}`, {
    validated_passages: n,
    last_passage_at: ts(new Date()),
  });
}

/** What a client received from the shop (owner « X vous suit » excluded). */
const received = (type: string) =>
  fakeDb
    .notificationsFor()
    .filter((n) => n.data.type === type && n.uid !== "owner")
    .map((n) => n.uid)
    .sort();

beforeEach(() => {
  fakeDb.docs.clear();
  fakeDb.writes.length = 0;
  fakeDb.failingReads.clear();
});

// ── Automatic « Nouveau client connecté » targeted at new clients ──────────

async function newFollower(uid: string) {
  follow(uid);
  await handler("create:users/{clientId}/followed_merchants/{merchantId}")(
    { data: () => ({ merchant_id: M }) },
    { params: { clientId: uid, merchantId: M } }
  );
}

function seedAutoNotification() {
  fakeDb.seed(`merchants/${M}/auto_notifications/welcome`, {
    is_enabled: true,
    trigger: "Nouveau client connecté",
    audience: "Certains clients",
    target_segments: ["nouveau"],
    text: "Bienvenue !",
  });
}

describe("automatic notification (shouldSendToClient)", () => {
  test("SRV-3 manual label unreadable → the labelled VIP is not sent the « nouveau » message", async () => {
    seedShop();
    seedAutoNotification();
    fakeDb.seed(`${MANUAL}/f_vip`, { manual_segment: "vip" });
    fakeDb.failingReads.add(MANUAL);

    await newFollower("f_vip");

    expect(received("auto")).toEqual([]);
  });

  test("SRV-3b loyalty row unreadable → not sent", async () => {
    seedShop();
    seedAutoNotification();
    passages("f_vip", 12);
    fakeDb.failingReads.add(LOYALTY);

    await newFollower("f_vip");

    expect(received("auto")).toEqual([]);
  });

  test("control: a genuinely new follower receives it", async () => {
    seedShop();
    seedAutoNotification();

    await newFollower("f_new");

    expect(received("auto")).toEqual(["f_new"]);
  });

  test("control: a known VIP does not", async () => {
    seedShop();
    seedAutoNotification();
    passages("f_vip", 12);

    await newFollower("f_vip");

    expect(received("auto")).toEqual([]);
  });
});

// ── Scheduled « Certains clients » send ────────────────────────────────────

async function tick() {
  await handler("schedule:*/5 * * * *")();
}

function seedScheduled(segments: string[]) {
  fakeDb.seed(SCHEDULED, {
    status: "pending",
    scheduled_at: ts(new Date(Date.now() - 60_000)),
    text: "Offre de bienvenue",
    audience: "Certains clients",
    segments,
  });
}

const scheduledStatus = () => fakeDb.docs.get(SCHEDULED)?.status;

describe("scheduled notification", () => {
  test("SRV-4 segments unreadable → nothing sent, back to pending for the next tick", async () => {
    seedShop();
    follow("f_new");
    follow("f_vip");
    passages("f_vip", 12);
    seedScheduled(["nouveau"]);
    fakeDb.failingReads.add(LOYALTY);

    await tick();

    expect(received("auto").length + received("scheduled").length).toBe(0);
    expect(fakeDb.notificationsFor()).toEqual([]);
    expect(scheduledStatus()).toBe("pending");
  });

  test("SRV-4 control: CRM back → next tick sends to the new client only", async () => {
    seedShop();
    follow("f_new");
    follow("f_vip");
    passages("f_vip", 12);
    seedScheduled(["nouveau"]);

    await tick();

    expect(fakeDb.notificationsFor().map((n) => n.uid)).toEqual(["f_new"]);
    expect(scheduledStatus()).toBe("sent");
  });

  test("SRV-4b shop thresholds apply (VIP from 4 passages)", async () => {
    seedShop({ gratification_config: { habituel_threshold: 2, vip_threshold: 4 } });
    follow("f_four");
    passages("f_four", 4);
    seedScheduled(["vip"]);

    await tick();

    expect(fakeDb.notificationsFor().map((n) => n.uid)).toEqual(["f_four"]);
  });
});
