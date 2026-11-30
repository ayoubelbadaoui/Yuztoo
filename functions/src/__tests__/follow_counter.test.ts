/**
 * Audit A08 — following a shop id that has no merchant document made the
 * follow trigger CREATE merchants/{id} with only public_followers_count (a
 * "ghost" shop): the +1 used set(merge: true). Real onFollowedMerchantCreated
 * on the in-memory Firestore.
 */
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

async function follow(clientId: string, merchantId: string) {
  fakeDb.seed(`users/${clientId}/followed_merchants/${merchantId}`, {
    merchant_id: merchantId,
  });
  await handler("create:users/{clientId}/followed_merchants/{merchantId}")(
    { data: () => ({ merchant_id: merchantId }) },
    { params: { clientId, merchantId } }
  );
}

beforeEach(() => {
  fakeDb.docs.clear();
  fakeDb.writes.length = 0;
  fakeDb.failingReads.clear();
});

test("A08 following a missing shop creates no merchant document", async () => {
  await follow("client-1", "no-such-shop");
  expect(fakeDb.docs.has("merchants/no-such-shop")).toBe(false);
});

test("control: following an existing shop adds one follower", async () => {
  fakeDb.seed("merchants/shop-1", {
    owner_uid: "owner-1",
    name: "Shop",
    public_followers_count: 4,
  });
  await follow("client-1", "shop-1");
  expect(fakeDb.docs.get("merchants/shop-1")?.public_followers_count).toBe(5);
});
