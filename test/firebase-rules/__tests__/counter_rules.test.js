/**
 * Audit A09 / A17 — counters any signed-in user may touch must only move by
 * the app's own step: +1 (monthly counters may also restart at 1 when the
 * month changes, to the current month only).
 *
 * Mirrors the app's writes:
 * - promotions/{id}.view_count: FieldValue.increment(1)
 *   (FirestorePromotionRepository)
 * - merchants/{id}.rappels_monthly_{connected_clients,validated_passages} +
 *   *_ym: transaction set(merge) — increment(1) in the same month, else 1
 *   with the new 'YYYY-MM' (followed_merchants / loyalty repositories)
 * - sent_notifications/{id}.open_count: increment(1) (client inbox read)
 *
 * Run via: npm test (starts the Firestore emulator via firebase emulators:exec)
 */
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { doc, increment, setDoc, updateDoc } from 'firebase/firestore';

const __dirname = dirname(fileURLToPath(import.meta.url));
const rulesPath = join(__dirname, '../../../firestore.rules');

const SHOP = 'shop';
const OWNER = 'owner_uid';
const CLIENT = 'client_uid';

/** 'YYYY-MM' of now in UTC (what the rules see as request.time). */
const ymNow = () => new Date().toISOString().slice(0, 7);
const LAST_YEAR = `${new Date().getUTCFullYear() - 1}-06`;

/** @type {import('@firebase/rules-unit-testing').RulesTestEnvironment} */
let testEnv;

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'yuztoo-rules-test',
    firestore: {
      rules: readFileSync(rulesPath, 'utf8'),
      host: '127.0.0.1',
      port: 9555,
    },
  });
});

afterAll(async () => {
  await testEnv?.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'merchants', SHOP), {
      owner_uid: OWNER,
      name: 'Shop',
      rappels_monthly_connected_clients: 4,
      rappels_monthly_connected_ym: ymNow(),
      rappels_monthly_validated_passages: 9,
      rappels_monthly_validated_ym: LAST_YEAR,
    });
    await setDoc(doc(db, 'merchants', SHOP, 'promotions', 'p1'), {
      title: 'Promo',
      view_count: 20,
    });
    await setDoc(doc(db, 'merchants', SHOP, 'sent_notifications', 'n1'), {
      text: 'Hello',
      sent_count: 10,
      open_count: 3,
    });
  });
});

const client = () => testEnv.authenticatedContext(CLIENT).firestore();
const shopRef = (db) => doc(db, 'merchants', SHOP);
const promoRef = (db) => doc(db, 'merchants', SHOP, 'promotions', 'p1');
const sentRef = (db, id = 'n1') => doc(db, 'merchants', SHOP, 'sent_notifications', id);

describe('A09 promotion view_count', () => {
  test('control: +1 (the app\'s increment) → allowed', async () => {
    await assertSucceeds(updateDoc(promoRef(client()), { view_count: increment(1) }));
  });
  test('A09 set to an arbitrary value → denied', async () => {
    await assertFails(updateDoc(promoRef(client()), { view_count: 999999 }));
  });
  test('A09 +5 → denied', async () => {
    await assertFails(updateDoc(promoRef(client()), { view_count: increment(5) }));
  });
  test('A09 decrease → denied', async () => {
    await assertFails(updateDoc(promoRef(client()), { view_count: 0 }));
  });
});

describe('A09 monthly counters on the shop', () => {
  test('control: same month +1 (connected clients) → allowed', async () => {
    await assertSucceeds(
      setDoc(
        shopRef(client()),
        { rappels_monthly_connected_clients: increment(1), rappels_monthly_connected_ym: ymNow() },
        { merge: true },
      ),
    );
  });
  test('control: new month restarts at 1 (validated passages) → allowed', async () => {
    await assertSucceeds(
      setDoc(
        shopRef(client()),
        { rappels_monthly_validated_passages: 1, rappels_monthly_validated_ym: ymNow() },
        { merge: true },
      ),
    );
  });
  test('A09 same month set to an arbitrary value → denied', async () => {
    await assertFails(
      updateDoc(shopRef(client()), { rappels_monthly_connected_clients: 5000 }),
    );
  });
  test('A09 same month +3 → denied', async () => {
    await assertFails(
      updateDoc(shopRef(client()), { rappels_monthly_connected_clients: increment(3) }),
    );
  });
  test('A09 new month with a count other than 1 → denied', async () => {
    await assertFails(
      setDoc(
        shopRef(client()),
        { rappels_monthly_validated_passages: 40, rappels_monthly_validated_ym: ymNow() },
        { merge: true },
      ),
    );
  });
  test('A09 restart into a month that is not now → denied', async () => {
    await assertFails(
      setDoc(
        shopRef(client()),
        { rappels_monthly_connected_clients: 1, rappels_monthly_connected_ym: '2099-01' },
        { merge: true },
      ),
    );
  });
  test('control: other shop fields stay owner-only', async () => {
    await assertFails(updateDoc(shopRef(client()), { name: 'Hacked' }));
  });
});

describe('A17 sent_notifications open_count', () => {
  test('control: +1 when opening an inbox message → allowed', async () => {
    await assertSucceeds(updateDoc(sentRef(client()), { open_count: increment(1) }));
  });
  test('A17 set to an arbitrary value → denied', async () => {
    await assertFails(updateDoc(sentRef(client()), { open_count: 999 }));
  });
  test('A17 decrease → denied', async () => {
    await assertFails(updateDoc(sentRef(client()), { open_count: 0 }));
  });
  test('control: a client still cannot create a sent record (A07 path)', async () => {
    await assertFails(
      setDoc(sentRef(client(), 'missing'), { open_count: increment(1) }, { merge: true }),
    );
  });
});
