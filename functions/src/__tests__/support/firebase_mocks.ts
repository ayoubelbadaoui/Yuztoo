/**
 * Test support: firebase-admin / firebase-functions mocks that run the REAL
 * handlers of ../../index against [fakeDb] and capture every trigger.
 *
 * In a test file (jest.mock is hoisted, so require inside the factory):
 *   jest.mock("firebase-admin", () => require("./support/firebase_mocks").adminMock());
 *   jest.mock("firebase-functions", () => require("./support/firebase_mocks").functionsMock());
 *   import { fakeDb, handler } from "./support/firebase_mocks";
 *   require("../index");
 */
import { FakeFirestore } from "./fake_firestore";

export const fakeDb = new FakeFirestore();

type Handler = (...args: unknown[]) => unknown;
const handlers: Record<string, Handler> = {};

/** A captured trigger, e.g. `create:merchants/{merchantId}/promotions/{promoId}`
 *  or `schedule:every 5 minutes` (the cron string). */
export function handler(key: string): Handler {
  const h = handlers[key];
  if (!h) throw new Error(`No trigger captured for ${key}`);
  return h;
}

const timestamp = (d: Date) => ({
  toDate: () => d,
  toMillis: () => d.getTime(),
});

export function adminMock() {
  const firestore = Object.assign(() => fakeDb, {
    FieldValue: {
      serverTimestamp: () => "SERVER_TIMESTAMP",
      increment: (n: number) => ({ increment: n }),
      delete: () => "DELETE",
      arrayUnion: (...v: unknown[]) => ({ arrayUnion: v }),
      arrayRemove: (...v: unknown[]) => ({ arrayRemove: v }),
    },
    Timestamp: {
      now: () => timestamp(new Date()),
      fromDate: (d: Date) => timestamp(d),
      fromMillis: (ms: number) => timestamp(new Date(ms)),
    },
    FieldPath: { documentId: () => "__name__" },
    GeoPoint: class {},
  });
  return {
    initializeApp: () => undefined,
    firestore,
    messaging: () => ({ send: async () => "msg-id" }),
    auth: () => ({}),
    storage: () => ({}),
  };
}

export function functionsMock() {
  const capture = (key: string) => (h: Handler) => {
    handlers[key] = h;
    return h;
  };
  const region: Record<string, unknown> = {
    firestore: {
      document: (path: string) => ({
        onCreate: capture(`create:${path}`),
        onUpdate: capture(`update:${path}`),
        onWrite: capture(`write:${path}`),
        onDelete: capture(`delete:${path}`),
      }),
    },
    pubsub: {
      schedule: (cron: string) => ({
        timeZone: () => ({ onRun: capture(`schedule:${cron}`) }),
        onRun: capture(`schedule:${cron}`),
      }),
    },
    https: { onCall: (h: unknown) => h, onRequest: (h: unknown) => h },
    auth: { user: () => ({ onDelete: capture("auth:onDelete") }) },
  };
  region.runWith = () => region;
  class HttpsError extends Error {}
  const noop = () => undefined;
  return {
    region: () => region,
    runWith: () => region,
    logger: { info: noop, warn: noop, error: noop },
    https: { HttpsError },
    config: () => ({}),
  };
}
