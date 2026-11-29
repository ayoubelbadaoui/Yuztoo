/**
 * Audit A02 — a client's first welcome-bon claim.
 *
 * The app shows the welcome bon as soon as a client is connected to a shop
 * (before any passage) and, on « Utiliser », creates the client's own
 * loyalty row with the claim (FirestoreClientLoyaltyRepository.claimWelcomeBon,
 * first-connexion branch). Only store staff could create loyalty rows, so
 * that write was always denied.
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
import { doc, setDoc, updateDoc, serverTimestamp, Timestamp } from 'firebase/firestore';

const __dirname = dirname(fileURLToPath(import.meta.url));
const rulesPath = join(__dirname, '../../../firestore.rules');

const GIFT_SHOP = 'gift_shop';
const NO_GIFT_SHOP = 'no_gift_shop';
const LOYALTY_OFF_SHOP = 'loyalty_off_shop';
const PROGRAM_OFF_SHOP = 'program_off_shop';
const OWNER = 'owner_uid';
const CLIENT = 'client_uid';
const OTHER_CLIENT = 'other_client_uid';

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
    const shop = (extra) => ({
      owner_uid: OWNER,
      name: 'Shop',
      loyalty_enabled: true,
      loyalty_program: { program_enabled: true, trigger_type: 'visitCount' },
      welcome_gift_description: 'Un café offert',
      ...extra,
    });
    await setDoc(doc(db, 'merchants', GIFT_SHOP), shop({}));
    await setDoc(doc(db, 'merchants', NO_GIFT_SHOP), shop({ welcome_gift_description: '  ' }));
    await setDoc(doc(db, 'merchants', LOYALTY_OFF_SHOP), shop({ loyalty_enabled: false }));
    await setDoc(
      doc(db, 'merchants', PROGRAM_OFF_SHOP),
      shop({ loyalty_program: { program_enabled: false } }),
    );
  });
});

const authed = (uid) => testEnv.authenticatedContext(uid).firestore();
const row = (db, shop, uid) => doc(db, 'merchants', shop, 'loyalty_clients', uid);

/** Exactly what claimWelcomeBon writes when the client has no row yet. */
const firstClaim = () => ({
  first_visit_at: serverTimestamp(),
  welcome_bon_claimed_at: serverTimestamp(),
  validated_passages: 0,
  cumulative_spend_euros: 0,
  updated_at: serverTimestamp(),
});

describe('A02 welcome bon — first claim creates the client\'s own row', () => {
  test('A02 client with no loyalty row claims the welcome bon → allowed', async () => {
    await assertSucceeds(
      setDoc(row(authed(CLIENT), GIFT_SHOP, CLIENT), firstClaim(), { merge: true }),
    );
  });

  test('control: cannot create a row for another client', async () => {
    await assertFails(
      setDoc(row(authed(CLIENT), GIFT_SHOP, OTHER_CLIENT), firstClaim(), { merge: true }),
    );
  });

  test('control: cannot create a row with passages', async () => {
    await assertFails(
      setDoc(row(authed(CLIENT), GIFT_SHOP, CLIENT), { ...firstClaim(), validated_passages: 3 }),
    );
  });

  test('control: cannot create a row with spend', async () => {
    await assertFails(
      setDoc(row(authed(CLIENT), GIFT_SHOP, CLIENT), { ...firstClaim(), cumulative_spend_euros: 50 }),
    );
  });

  test('control: cannot create a plain row (no welcome claim)', async () => {
    const { welcome_bon_claimed_at: _omit, ...plain } = firstClaim();
    await assertFails(setDoc(row(authed(CLIENT), GIFT_SHOP, CLIENT), plain));
  });

  test('control: cannot backdate the claim', async () => {
    await assertFails(
      setDoc(row(authed(CLIENT), GIFT_SHOP, CLIENT), {
        ...firstClaim(),
        welcome_bon_claimed_at: Timestamp.fromDate(new Date('2025-01-01')),
      }),
    );
  });

  test('control: cannot add other fields (e.g. enrolled programme)', async () => {
    await assertFails(
      setDoc(row(authed(CLIENT), GIFT_SHOP, CLIENT), {
        ...firstClaim(),
        enrolled_loyalty_program: { visits_required: 1 },
      }),
    );
  });

  for (const [name, shop] of [
    ['shop without a welcome gift', NO_GIFT_SHOP],
    ['shop with loyalty off', LOYALTY_OFF_SHOP],
    ['shop with the programme off', PROGRAM_OFF_SHOP],
  ]) {
    test(`control: ${name} → denied`, async () => {
      await assertFails(setDoc(row(authed(CLIENT), shop, CLIENT), firstClaim(), { merge: true }));
    });
  }

  test('control: signed-out user → denied', async () => {
    const db = testEnv.unauthenticatedContext().firestore();
    await assertFails(setDoc(row(db, GIFT_SHOP, CLIENT), firstClaim(), { merge: true }));
  });

  test('control: client with an existing row still claims by update', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(row(context.firestore(), GIFT_SHOP, CLIENT), {
        validated_passages: 2,
        cumulative_spend_euros: 0,
        first_visit_at: Timestamp.now(),
        updated_at: Timestamp.now(),
      });
    });
    await assertSucceeds(
      updateDoc(row(authed(CLIENT), GIFT_SHOP, CLIENT), {
        welcome_bon_claimed_at: serverTimestamp(),
        updated_at: serverTimestamp(),
      }),
    );
  });

  test('control: staff create path unchanged', async () => {
    await assertSucceeds(
      setDoc(row(authed(OWNER), GIFT_SHOP, CLIENT), {
        validated_passages: 1,
        cumulative_spend_euros: 0,
        updated_at: serverTimestamp(),
        first_visit_at: serverTimestamp(),
        last_passage_at: serverTimestamp(),
      }),
    );
  });
});
