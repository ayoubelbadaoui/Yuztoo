import * as functions from "firebase-functions";
import { getAuth } from "firebase-admin/auth";
import {
  DocumentData,
  DocumentSnapshot,
  FieldPath,
  FieldValue,
  Query,
  getFirestore,
} from "firebase-admin/firestore";
import {
  ADMIN_REGION,
  AdminCaller,
  optionalStringArg,
  pageLimitArg,
  requireStringArg,
  writeAuditLog,
} from "./guard";
import { toJsonValue } from "./serialize";
import {
  clientDisplayName,
  nameCandidates,
  phoneCandidates,
} from "./crm_yuztoo_news_lookup";

// ─── CMS catalog bridge (Sales CRM → Firebase) ───────────────────────────────
//
// Product catalogue for `?cms=1` (dashboard / boutiques / clients).
// Auth: shared `CRM_BRIDGE_SECRET` (same as crmBridgeYuztooNews). No Firebase
// Admin claim in the SPA — Supabase Edge authenticates the operator first.
// Client writes mirror adminUpdateUser / adminSetUserStatus (allowlisted).

const ADMIN_REGION_LOCAL = ADMIN_REGION;

type CmsMerchantStatus = "draft" | "published" | "unpublished" | "deleted";
type CmsClientStatus = "active" | "blocked" | "deleted";

type CmsMerchant = {
  id: string;
  name: string;
  displayName: string;
  city: string;
  email: string | null;
  phone: string | null;
  address: string | null;
  description: string | null;
  websiteUrl: string | null;
  logoUrl: string | null;
  bannerUrl: string | null;
  ownerUid: string | null;
  status: CmsMerchantStatus;
  updatedAt: string;
  salesCrmLeadId: string | null;
};

type CmsMerchantOwner = {
  id: string;
  displayName: string;
  email: string | null;
  phone: string | null;
  hasClientRole: boolean;
  hasMerchantRole: boolean;
  primaryRole: "client" | "merchant" | null;
};

type CmsClient = {
  id: string;
  displayName: string;
  firstName: string | null;
  lastName: string | null;
  email: string | null;
  phone: string | null;
  city: string;
  dateOfBirth: string | null;
  photoUrl: string | null;
  status: CmsClientStatus;
  createdAt: string;
  salesCrmLeadId: string | null;
  hasClientRole: boolean;
  hasMerchantRole: boolean;
  primaryRole: "client" | "merchant" | null;
  merchantId: string | null;
  onboardingClient: string | null;
  onboardingMerchant: string | null;
};

type CmsClientAuth = {
  disabled: boolean;
  emailVerified: boolean;
  lastSignInTime: string | null;
  creationTime: string | null;
  providers: string[];
};

type CmsClientLinkedMerchant = {
  id: string;
  displayName: string;
  city: string;
  status: string | null;
};

function db() {
  return getFirestore();
}

function str(raw: unknown): string | null {
  return typeof raw === "string" && raw.trim() ? raw.trim() : null;
}

function asIso(raw: unknown): string | null {
  const v = toJsonValue(raw);
  if (typeof v === "string" && v.trim()) {
    const d = new Date(v);
    return Number.isNaN(d.getTime()) ? null : d.toISOString();
  }
  return null;
}

function isDeleted(data: DocumentData | undefined): boolean {
  return Boolean(data?.deleted_at);
}

function mapMerchantStatus(data: DocumentData): CmsMerchantStatus {
  if (isDeleted(data)) return "deleted";
  if (data.status === "active") return "published";
  if (data.status === "inactive") return "unpublished";
  return "draft";
}

function mapMerchant(doc: DocumentSnapshot): CmsMerchant {
  const data = doc.data() ?? {};
  const name = str(data.name) || str(data.display_name) || "Boutique sans nom";
  return {
    id: doc.id,
    name,
    displayName: str(data.display_name) || name,
    city: str(data.city) ?? "",
    email: str(data.email),
    phone: str(data.phone),
    address: str(data.address),
    description: str(data.description),
    websiteUrl: str(data.website_url),
    logoUrl: str(data.logo_url),
    bannerUrl: str(data.banner_url),
    ownerUid: str(data.owner_uid),
    status: mapMerchantStatus(data),
    updatedAt:
      asIso(data.updated_at) ?? asIso(data.created_at) ?? new Date(0).toISOString(),
    salesCrmLeadId: str(data.sales_crm_lead_id),
  };
}

function mapClientStatus(data: DocumentData): CmsClientStatus {
  if (isDeleted(data)) return "deleted";
  if (data.status === "blocked") return "blocked";
  return "active";
}

function pickName(
  data: Record<string, unknown>,
  camel: string,
  snake: string
): string | null {
  return str(data[camel]) ?? str(data[snake]);
}

function pickDob(data: Record<string, unknown>): string | null {
  const raw =
    str(data.date_of_birth) ?? str(data.birth_date) ?? asIso(data.birth_date);
  if (!raw) return null;
  // Normalize to YYYY-MM-DD when possible.
  const d = new Date(raw);
  if (!Number.isNaN(d.getTime()) && raw.includes("T")) {
    return raw.slice(0, 10);
  }
  if (/^\d{4}-\d{2}-\d{2}/.test(raw)) return raw.slice(0, 10);
  return raw;
}

function mapRoles(data: Record<string, unknown>): {
  hasClientRole: boolean;
  hasMerchantRole: boolean;
  primaryRole: "client" | "merchant" | null;
} {
  const roles =
    data.roles && typeof data.roles === "object" && !Array.isArray(data.roles)
      ? (data.roles as Record<string, unknown>)
      : null;
  let hasClientRole = roles?.client === true;
  let hasMerchantRole = roles?.merchant === true;
  const primaryRaw = str(data.primary_role)?.toLowerCase() ?? null;
  const primaryRole =
    primaryRaw === "merchant" || primaryRaw === "client" ? primaryRaw : null;
  if (!roles) {
    if (primaryRole === "merchant") {
      hasMerchantRole = true;
      hasClientRole = false;
    } else if (primaryRole === "client") {
      hasClientRole = true;
      hasMerchantRole = false;
    } else {
      hasClientRole = true;
    }
  }
  return { hasClientRole, hasMerchantRole, primaryRole };
}

function mapOnboarding(data: Record<string, unknown>): {
  onboardingClient: string | null;
  onboardingMerchant: string | null;
} {
  const onboarding =
    data.onboarding &&
    typeof data.onboarding === "object" &&
    !Array.isArray(data.onboarding)
      ? (data.onboarding as Record<string, unknown>)
      : null;
  return {
    onboardingClient: str(onboarding?.client)?.toLowerCase() ?? null,
    onboardingMerchant: str(onboarding?.merchant)?.toLowerCase() ?? null,
  };
}

function mapClient(doc: DocumentSnapshot): CmsClient {
  const data = (doc.data() ?? {}) as Record<string, unknown>;
  const roles = mapRoles(data);
  const onboarding = mapOnboarding(data);
  return {
    id: doc.id,
    displayName: clientDisplayName({
      ...data,
      firstName: pickName(data, "firstName", "first_name"),
      lastName: pickName(data, "lastName", "last_name"),
    }),
    firstName: pickName(data, "firstName", "first_name"),
    lastName: pickName(data, "lastName", "last_name"),
    email: str(data.email),
    phone: str(data.phone),
    city: str(data.city) ?? "",
    dateOfBirth: pickDob(data),
    photoUrl: str(data.photoUrl),
    status: mapClientStatus(data as DocumentData),
    createdAt: asIso(data.created_at) ?? new Date(0).toISOString(),
    salesCrmLeadId: str(data.sales_crm_lead_id),
    hasClientRole: roles.hasClientRole,
    hasMerchantRole: roles.hasMerchantRole,
    primaryRole: roles.primaryRole,
    merchantId: str(data.merchant_id),
    onboardingClient: onboarding.onboardingClient,
    onboardingMerchant: onboarding.onboardingMerchant,
  };
}

async function countOf(query: Query): Promise<number | null> {
  try {
    const snapshot = await query.count().get();
    return snapshot.data().count;
  } catch (e) {
    functions.logger.warn("crmBridgeCmsCatalog: count failed", { error: e });
    return null;
  }
}

/** Dashboard KPIs — same counts as adminGetOverview, CMS field names. */
export async function getOverviewHandler(): Promise<{
  merchantsTotal: number | null;
  merchantsPublished: number | null;
  merchantsDeleted: number | null;
  clientsTotal: number | null;
  clientsBlocked: number | null;
  clientsDeleted: number | null;
}> {
  const merchants = db().collection("merchants");
  const users = db().collection("users");

  const [
    merchantsOnline,
    merchantsTotal,
    merchantsDeleted,
    clientsTotal,
    clientsBlocked,
    clientsDeleted,
  ] = await Promise.all([
    countOf(merchants.where("status", "==", "active")),
    countOf(merchants),
    countOf(merchants.where("deleted_at", "!=", null)),
    countOf(users),
    countOf(users.where("status", "==", "blocked")),
    countOf(users.where("deleted_at", "!=", null)),
  ]);

  const subtract = (total: number | null, removed: number | null) =>
    total === null ? null : total - (removed ?? 0);

  return {
    merchantsTotal: subtract(merchantsTotal, merchantsDeleted),
    merchantsPublished: merchantsOnline,
    merchantsDeleted,
    clientsTotal: subtract(clientsTotal, clientsDeleted),
    clientsBlocked,
    clientsDeleted,
  };
}

type ListMode = "active" | "deleted" | "all";

function cmsMerchantFilterToMode(
  status: string | null
): { listMode: ListMode; firebaseStatus: "active" | "inactive" | null } {
  if (status === "deleted") return { listMode: "deleted", firebaseStatus: null };
  if (status === "published")
    return { listMode: "active", firebaseStatus: "active" };
  if (status === "unpublished")
    return { listMode: "active", firebaseStatus: "inactive" };
  if (status === "draft")
    return { listMode: "active", firebaseStatus: null }; // rare; filter in memory
  return { listMode: "all", firebaseStatus: null };
}

/**
 * Page through merchants and map to CMS shape.
 * Search = prefix on `name_lowercase` (same as adminListMerchants).
 */
export async function listMerchantsHandler(data: unknown): Promise<{
  items: CmsMerchant[];
  total: number;
  page: number;
  pageSize: number;
  totalPages: number;
}> {
  const pageSize = pageLimitArg(data);
  const rawPage = Number(
    (data as Record<string, unknown> | undefined)?.page ?? 1
  );
  const page = Number.isFinite(rawPage) && rawPage >= 1 ? Math.floor(rawPage) : 1;
  // Keep original casing for doc-id lookup (UIDs are case-sensitive).
  const searchRaw = optionalStringArg(data, "search", 120);
  const search = searchRaw?.toLowerCase() ?? null;
  const statusFilter = optionalStringArg(data, "status", 32);
  const status =
    statusFilter && statusFilter !== "all" ? statusFilter : null;

  if (status === "draft") {
    // Firebase stores rarely use a distinct draft flag; keep empty rather than
    // inventing rows.
    return { items: [], total: 0, page: 1, pageSize, totalPages: 1 };
  }

  const { listMode, firebaseStatus } = cmsMerchantFilterToMode(status);
  const skip = (page - 1) * pageSize;
  const needed = skip + pageSize;

  let query: Query = db().collection("merchants");
  if (firebaseStatus) {
    query = query.where("status", "==", firebaseStatus);
  }
  // Exact id / email short-circuit before name prefix.
  if (searchRaw) {
    const byId = await db().collection("merchants").doc(searchRaw).get();
    if (byId.exists) {
      const item = mapMerchant(byId);
      if (status && item.status !== status) {
        return { items: [], total: 0, page: 1, pageSize, totalPages: 1 };
      }
      return { items: [item], total: 1, page: 1, pageSize, totalPages: 1 };
    }
    if (searchRaw.includes("@")) {
      const variants = [...new Set([searchRaw, searchRaw.toLowerCase()])];
      const snaps = await Promise.all(
        variants.map((email) =>
          db()
            .collection("merchants")
            .where("email", "==", email)
            .limit(pageSize)
            .get()
        )
      );
      const seen = new Set<string>();
      let items: CmsMerchant[] = [];
      for (const snap of snaps) {
        for (const doc of snap.docs) {
          if (seen.has(doc.id)) continue;
          seen.add(doc.id);
          items.push(mapMerchant(doc));
        }
      }
      if (status) items = items.filter((m) => m.status === status);
      return {
        items,
        total: items.length,
        page: 1,
        pageSize,
        totalPages: 1,
      };
    }
  }

  if (search) {
    query = query
      .where("name_lowercase", ">=", search)
      .where("name_lowercase", "<", `${search}\uf8ff`)
      .orderBy("name_lowercase");
  } else if (listMode === "deleted") {
    query = query.orderBy("deleted_at", "desc");
  } else {
    query = query.orderBy("updated_at", "desc");
  }

  const matched: CmsMerchant[] = [];
  let cursor: DocumentSnapshot | null = null;
  let safety = 0;

  while (matched.length < needed && safety < 40) {
    safety += 1;
    let batchQuery = query;
    if (cursor) batchQuery = batchQuery.startAfter(cursor);
    const snap = await batchQuery.limit(100).get();
    if (snap.empty) break;
    for (const doc of snap.docs) {
      cursor = doc;
      const deleted = isDeleted(doc.data());
      if (listMode === "active" && deleted) continue;
      if (listMode === "deleted" && !deleted) continue;
      if (listMode === "all" && status === null) {
        // include all
      }
      matched.push(mapMerchant(doc));
      if (matched.length >= needed) break;
    }
    if (snap.size < 100) break;
  }

  // Approximate total: when no search, use counts; with search use matched+hasMore.
  let total: number;
  if (!search && !firebaseStatus && listMode === "all") {
    const all = await countOf(db().collection("merchants"));
    total = all ?? matched.length;
  } else if (!search && listMode === "deleted") {
    total =
      (await countOf(
        db().collection("merchants").where("deleted_at", "!=", null)
      )) ?? matched.length;
  } else if (!search && firebaseStatus === "active") {
    total =
      (await countOf(
        db().collection("merchants").where("status", "==", "active")
      )) ?? matched.length;
  } else if (!search && firebaseStatus === "inactive") {
    // inactive live = total live − active; approximate via two counts
    const [all, deleted, active] = await Promise.all([
      countOf(db().collection("merchants")),
      countOf(db().collection("merchants").where("deleted_at", "!=", null)),
      countOf(db().collection("merchants").where("status", "==", "active")),
    ]);
    if (all != null && deleted != null && active != null) {
      total = Math.max(0, all - deleted - active);
    } else {
      total = matched.length + (matched.length >= needed ? pageSize : 0);
    }
  } else {
    total =
      matched.length >= needed
        ? skip + matched.length + 1 // at least one more page
        : matched.length;
  }

  const totalPages = Math.max(1, Math.ceil(total / pageSize));
  const safePage = Math.min(page, totalPages);
  const items = matched.slice(skip, skip + pageSize);

  return {
    items,
    total,
    page: safePage,
    pageSize,
    totalPages,
  };
}

/**
 * Page through clients.
 * Search: UID, email, phone (06 / +33 / +212), or exact first / display name
 * (same lookup strategy as Actu `findClient` — Firestore has no substring index).
 */
export async function listClientsHandler(data: unknown): Promise<{
  items: CmsClient[];
  total: number;
  page: number;
  pageSize: number;
  totalPages: number;
}> {
  const pageSize = pageLimitArg(data);
  const rawPage = Number(
    (data as Record<string, unknown> | undefined)?.page ?? 1
  );
  const page = Number.isFinite(rawPage) && rawPage >= 1 ? Math.floor(rawPage) : 1;
  const search = optionalStringArg(data, "search", 320);
  const statusFilter = optionalStringArg(data, "status", 32);
  const status =
    statusFilter && statusFilter !== "all" ? statusFilter : null;

  if (search) {
    const users = db().collection("users");
    const found = new Map<string, DocumentSnapshot>();
    const add = (doc: DocumentSnapshot) => {
      if (doc.exists) found.set(doc.id, doc);
    };

    // Firebase Auth UIDs are typically 28 alphanumerics.
    if (!search.includes("@") && /^[A-Za-z0-9]{20,128}$/.test(search)) {
      add(await users.doc(search).get());
    }

    if (search.includes("@")) {
      const variants = [...new Set([search, search.toLowerCase()])];
      const snaps = await Promise.all(
        variants.map((email) =>
          users.where("email", "==", email).limit(pageSize).get()
        )
      );
      snaps.forEach((snap) => snap.docs.forEach(add));
    } else {
      const phones = phoneCandidates(search);
      if (phones.length > 0) {
        const snap = await users
          .where("phone", "in", phones.slice(0, 10))
          .limit(pageSize)
          .get();
        snap.docs.forEach(add);
      } else {
        // Exact first name / full displayName (no substring search in Firestore).
        const names = nameCandidates(search);
        if (names.first.length > 0) {
          const snaps = await Promise.all([
            users.where("firstName", "in", names.first).limit(30).get(),
            users.where("displayName", "in", names.full).limit(30).get(),
          ]);
          snaps.forEach((snap) => snap.docs.forEach(add));
        }
      }
    }

    let items = [...found.values()].map(mapClient);
    if (status) items = items.filter((c) => c.status === status);
    return {
      items,
      total: items.length,
      page: 1,
      pageSize,
      totalPages: 1,
    };
  }

  let listMode: ListMode = "all";
  if (status === "deleted") listMode = "deleted";
  else if (status === "active" || status === "blocked") listMode = "active";

  const skip = (page - 1) * pageSize;
  const needed = skip + pageSize;

  let query: Query = db().collection("users");
  if (status === "blocked") {
    query = query.where("status", "==", "blocked").orderBy(FieldPath.documentId());
  } else if (listMode === "deleted") {
    query = query.orderBy("deleted_at", "desc");
  } else {
    query = query.orderBy("created_at", "desc");
  }

  const matched: CmsClient[] = [];
  let cursor: DocumentSnapshot | null = null;
  let safety = 0;

  while (matched.length < needed && safety < 40) {
    safety += 1;
    let batchQuery = query;
    if (cursor) batchQuery = batchQuery.startAfter(cursor);
    const snap = await batchQuery.limit(100).get();
    if (snap.empty) break;
    for (const doc of snap.docs) {
      cursor = doc;
      const data = doc.data();
      const deleted = isDeleted(data);
      if (listMode === "active" && deleted) continue;
      if (listMode === "deleted" && !deleted) continue;
      const client = mapClient(doc);
      if (status === "active" && client.status !== "active") continue;
      if (status === "blocked" && client.status !== "blocked") continue;
      matched.push(client);
      if (matched.length >= needed) break;
    }
    if (snap.size < 100) break;
  }

  let total: number;
  if (status === "blocked") {
    total =
      (await countOf(
        db().collection("users").where("status", "==", "blocked")
      )) ?? matched.length;
  } else if (listMode === "deleted") {
    total =
      (await countOf(
        db().collection("users").where("deleted_at", "!=", null)
      )) ?? matched.length;
  } else if (status === "active") {
    const [all, deleted, blocked] = await Promise.all([
      countOf(db().collection("users")),
      countOf(db().collection("users").where("deleted_at", "!=", null)),
      countOf(db().collection("users").where("status", "==", "blocked")),
    ]);
    if (all != null && deleted != null && blocked != null) {
      total = Math.max(0, all - deleted - blocked);
    } else {
      total = matched.length >= needed ? skip + matched.length + 1 : matched.length;
    }
  } else {
    const all = await countOf(db().collection("users"));
    total = all ?? matched.length;
  }

  const totalPages = Math.max(1, Math.ceil(total / pageSize));
  const safePage = Math.min(page, totalPages);
  const items = matched.slice(skip, skip + pageSize);

  return {
    items,
    total,
    page: safePage,
    pageSize,
    totalPages,
  };
}

async function setAuthDisabled(uid: string, disabled: boolean): Promise<void> {
  try {
    await getAuth().updateUser(uid, { disabled });
  } catch (e: unknown) {
    const code = (e as { code?: string })?.code;
    if (code === "auth/user-not-found") {
      functions.logger.warn("crmBridgeCmsCatalog: auth account missing", {
        uid,
      });
      return;
    }
    throw e;
  }
}

async function getUserOrThrow(uid: string): Promise<DocumentSnapshot> {
  const doc = await db().collection("users").doc(uid).get();
  if (!doc.exists) {
    throw new functions.https.HttpsError("not-found", "Client not found.");
  }
  return doc;
}

function clipStr(value: unknown, max: number): string {
  return typeof value === "string" ? value.trim().slice(0, max) : "";
}

/**
 * Accept https/http, or bare domains like `www.shop.fr` / `Frédérique.fr`
 * (common in merchant profiles). Empty → null; junk without a dot → skip.
 */
function normalizeHttpUrl(
  value: unknown,
  max: number,
  opts?: { httpsOnly?: boolean }
): { ok: true; url: string | null } | { ok: false } {
  const raw = clipStr(value, max);
  if (!raw) return { ok: true, url: null };
  if (/^https:\/\//i.test(raw)) return { ok: true, url: raw };
  if (!opts?.httpsOnly && /^http:\/\//i.test(raw)) return { ok: true, url: raw };
  // Bare host / path — allow unicode labels (IDN) and omit scheme.
  if (
    !/\s/.test(raw) &&
    !raw.includes("://") &&
    raw.includes(".") &&
    raw.length >= 3
  ) {
    return { ok: true, url: `https://${raw}` };
  }
  return { ok: false };
}

/**
 * Full support detail: user + Auth + linked boutique (if any).
 */
export async function getClientHandler(data: unknown): Promise<{
  client: CmsClient;
  auth: CmsClientAuth | null;
  merchant: CmsClientLinkedMerchant | null;
}> {
  const uid = requireStringArg(data, "id", 128);
  const doc = await getUserOrThrow(uid);
  const userData = doc.data() ?? {};

  let auth: CmsClientAuth | null = null;
  try {
    const record = await getAuth().getUser(uid);
    auth = {
      disabled: record.disabled,
      emailVerified: record.emailVerified,
      lastSignInTime: record.metadata.lastSignInTime ?? null,
      creationTime: record.metadata.creationTime ?? null,
      providers: record.providerData.map((p) => p.providerId),
    };
  } catch (e: unknown) {
    if ((e as { code?: string })?.code !== "auth/user-not-found") throw e;
  }

  let merchant: CmsClientLinkedMerchant | null = null;
  const merchantId = str((userData as Record<string, unknown>).merchant_id);
  if (merchantId) {
    const merchantDoc = await db().collection("merchants").doc(merchantId).get();
    if (merchantDoc.exists) {
      const m = merchantDoc.data() ?? {};
      merchant = {
        id: merchantDoc.id,
        displayName:
          str(m.display_name) || str(m.name) || "Boutique sans nom",
        city: str(m.city) ?? "",
        status: str(m.status),
      };
    }
  }

  return { client: mapClient(doc), auth, merchant };
}

/**
 * Tech-support patch. Writes app-canonical snake_case names + camelCase
 * mirrors. Email / phone stay identity keys (not editable).
 * Dual-profile: `roles.client` / `roles.merchant` + optional `primaryRole`.
 */
export async function updateClientHandler(
  data: unknown,
  caller: AdminCaller
): Promise<{
  client: CmsClient;
  auth: CmsClientAuth | null;
  merchant: CmsClientLinkedMerchant | null;
}> {
  const uid = requireStringArg(data, "id", 128);
  const patchRaw = (data as Record<string, unknown> | undefined)?.patch;
  if (!patchRaw || typeof patchRaw !== "object" || Array.isArray(patchRaw)) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "`patch` must be an object."
    );
  }
  const patch = patchRaw as Record<string, unknown>;

  const doc = await getUserOrThrow(uid);
  if (isDeleted(doc.data())) {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "Client is deleted."
    );
  }
  const previous = (doc.data() ?? {}) as Record<string, unknown>;
  const accepted: Record<string, unknown> = {};
  const rejected: string[] = [];

  if ("firstName" in patch) {
    const v = clipStr(patch.firstName, 120);
    accepted.firstName = v || null;
    accepted.first_name = v || null;
  }
  if ("lastName" in patch) {
    const v = clipStr(patch.lastName, 120);
    accepted.lastName = v || null;
    accepted.last_name = v || null;
  }
  if ("displayName" in patch) {
    const dn = clipStr(patch.displayName, 120);
    accepted.displayName = dn || null;
  }
  if ("city" in patch) {
    // Keep string (app city picker); empty clears the field.
    accepted.city = clipStr(patch.city, 120);
  }
  if ("dateOfBirth" in patch) {
    let raw = clipStr(patch.dateOfBirth, 32);
    if (raw.includes("T")) raw = raw.slice(0, 10);
    if (raw && !/^\d{4}-\d{2}-\d{2}$/.test(raw)) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "dateOfBirth must be YYYY-MM-DD."
      );
    }
    // App readiness reads `date_of_birth`; admin allowlist used `birth_date`.
    accepted.date_of_birth = raw || null;
    accepted.birth_date = raw || null;
  }
  if ("photoUrl" in patch) {
    const normalized = normalizeHttpUrl(patch.photoUrl, 2000, {
      httpsOnly: true,
    });
    if (!normalized.ok) {
      // Don't block the whole profile save on a legacy non-https photo path.
      functions.logger.warn("crmBridgeCmsCatalog: skip invalid photoUrl", {
        uid,
      });
    } else {
      accepted.photoUrl = normalized.url;
    }
  }

  if ("roles" in patch) {
    const rolesIn = patch.roles;
    if (!rolesIn || typeof rolesIn !== "object" || Array.isArray(rolesIn)) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "`roles` must be an object."
      );
    }
    const clientOn = (rolesIn as Record<string, unknown>).client === true;
    const merchantOn = (rolesIn as Record<string, unknown>).merchant === true;
    if (!clientOn && !merchantOn) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "At least one role (client or merchant) is required."
      );
    }
    const prevOnboarding =
      previous.onboarding &&
      typeof previous.onboarding === "object" &&
      !Array.isArray(previous.onboarding)
        ? { ...(previous.onboarding as Record<string, unknown>) }
        : { merchant: "not_started", client: "not_started" };

    if (clientOn && !str(prevOnboarding.client)) {
      prevOnboarding.client = "not_started";
    }
    if (merchantOn && !str(prevOnboarding.merchant)) {
      prevOnboarding.merchant = "not_started";
    }

    accepted.roles = {
      client: clientOn,
      merchant: merchantOn,
      provider: merchantOn,
    };
    accepted.onboarding = prevOnboarding;

    let primary =
      typeof patch.primaryRole === "string"
        ? patch.primaryRole.trim().toLowerCase()
        : str(previous.primary_role)?.toLowerCase() ?? null;
    if (primary !== "client" && primary !== "merchant") {
      primary = merchantOn && !clientOn ? "merchant" : "client";
    }
    if (primary === "merchant" && !merchantOn) primary = "client";
    if (primary === "client" && !clientOn) primary = "merchant";
    accepted.primary_role = primary;
  } else if ("primaryRole" in patch) {
    rejected.push("primaryRole");
  }

  // Auto displayName from names when displayName not explicitly patched.
  if (!("displayName" in patch) && ("firstName" in patch || "lastName" in patch)) {
    const fn =
      ("firstName" in accepted
        ? str(accepted.firstName)
        : pickName(previous, "firstName", "first_name")) ?? "";
    const ln =
      ("lastName" in accepted
        ? str(accepted.lastName)
        : pickName(previous, "lastName", "last_name")) ?? "";
    const built = [fn, ln].filter(Boolean).join(" ").trim();
    if (built) accepted.displayName = built.slice(0, 120);
  }

  for (const key of Object.keys(patch)) {
    if (
      ![
        "firstName",
        "lastName",
        "displayName",
        "city",
        "dateOfBirth",
        "photoUrl",
        "roles",
        "primaryRole",
      ].includes(key)
    ) {
      rejected.push(key);
    }
  }

  if (Object.keys(accepted).length === 0) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "No editable fields supplied."
    );
  }

  accepted.updated_at = FieldValue.serverTimestamp();
  await doc.ref.update(accepted);

  const before: Record<string, unknown> = {};
  for (const key of Object.keys(accepted)) {
    if (key === "updated_at") continue;
    before[key] = toJsonValue(previous[key]);
  }

  await writeAuditLog({
    actor: caller,
    action: "user.updated",
    targetType: "user",
    targetId: uid,
    before,
    after: toJsonValue(accepted) as Record<string, unknown>,
    metadata: rejected.length
      ? { rejected_fields: rejected, via: "cms_bridge" }
      : { via: "cms_bridge" },
  });

  return getClientHandler({ id: uid });
}

/**
 * Block / unblock — Firestore status + Auth disabled (same as adminSetUserStatus).
 */
export async function setClientStatusHandler(
  data: unknown,
  caller: AdminCaller
): Promise<CmsClient> {
  const uid = requireStringArg(data, "id", 128);
  const status = requireStringArg(data, "status", 16);
  if (status !== "active" && status !== "blocked") {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "`status` must be 'active' or 'blocked'."
    );
  }

  const doc = await getUserOrThrow(uid);
  if (isDeleted(doc.data())) {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "Client is deleted."
    );
  }
  const previous = doc.data() ?? {};

  await setAuthDisabled(uid, status === "blocked");
  await doc.ref.update({
    status,
    updated_at: FieldValue.serverTimestamp(),
  });

  await writeAuditLog({
    actor: caller,
    action: "user.status_changed",
    targetType: "user",
    targetId: uid,
    before: { status: previous.status ?? null },
    after: { status },
    metadata: { via: "cms_bridge" },
  });

  return getClientHandler({ id: uid }).then((detail) => detail.client);
}

async function getMerchantOrThrow(id: string): Promise<DocumentSnapshot> {
  const doc = await db().collection("merchants").doc(id).get();
  if (!doc.exists) {
    throw new functions.https.HttpsError("not-found", "Boutique not found.");
  }
  return doc;
}

async function mapOwner(
  ownerUid: string | null
): Promise<CmsMerchantOwner | null> {
  if (!ownerUid) return null;
  const doc = await db().collection("users").doc(ownerUid).get();
  if (!doc.exists) return null;
  const data = (doc.data() ?? {}) as Record<string, unknown>;
  const roles = mapRoles(data);
  return {
    id: doc.id,
    displayName: clientDisplayName({
      ...data,
      firstName: pickName(data, "firstName", "first_name"),
      lastName: pickName(data, "lastName", "last_name"),
    }),
    email: str(data.email),
    phone: str(data.phone),
    hasClientRole: roles.hasClientRole,
    hasMerchantRole: roles.hasMerchantRole,
    primaryRole: roles.primaryRole,
  };
}

export async function getMerchantHandler(data: unknown): Promise<{
  merchant: CmsMerchant;
  owner: CmsMerchantOwner | null;
}> {
  const id = requireStringArg(data, "id", 128);
  const doc = await getMerchantOrThrow(id);
  const merchant = mapMerchant(doc);
  const owner = await mapOwner(merchant.ownerUid);
  return { merchant, owner };
}

/**
 * Support patch for boutiques — mirrors adminUpdateMerchant allowlist subset.
 */
export async function updateMerchantHandler(
  data: unknown,
  caller: AdminCaller
): Promise<{ merchant: CmsMerchant; owner: CmsMerchantOwner | null }> {
  const id = requireStringArg(data, "id", 128);
  const patchRaw = (data as Record<string, unknown> | undefined)?.patch;
  if (!patchRaw || typeof patchRaw !== "object" || Array.isArray(patchRaw)) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "`patch` must be an object."
    );
  }
  const patch = patchRaw as Record<string, unknown>;
  const doc = await getMerchantOrThrow(id);
  if (isDeleted(doc.data())) {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "Boutique is deleted."
    );
  }
  const previous = (doc.data() ?? {}) as Record<string, unknown>;
  const accepted: Record<string, unknown> = {};

  const putStr = (
    key: string,
    firestoreKey: string,
    max: number,
    opts?: { emptyAsNull?: boolean }
  ) => {
    if (!(key in patch)) return;
    const v = clipStr(patch[key], max);
    accepted[firestoreKey] = opts?.emptyAsNull ? v || null : v;
  };

  putStr("name", "name", 120);
  putStr("displayName", "display_name", 120);
  putStr("city", "city", 120);
  putStr("email", "email", 200, { emptyAsNull: true });
  putStr("phone", "phone", 40, { emptyAsNull: true });
  putStr("address", "address", 300, { emptyAsNull: true });
  putStr("description", "description", 4000, { emptyAsNull: true });
  putStr("websiteUrl", "website_url", 500, { emptyAsNull: true });
  putStr("logoUrl", "logo_url", 2000, { emptyAsNull: true });
  putStr("bannerUrl", "banner_url", 2000, { emptyAsNull: true });

  if (accepted.email && typeof accepted.email === "string") {
    accepted.email = accepted.email.toLowerCase();
  }
  for (const urlKey of ["logo_url", "banner_url", "website_url"] as const) {
    if (!(urlKey in accepted)) continue;
    const normalized = normalizeHttpUrl(accepted[urlKey], 2000);
    if (!normalized.ok) {
      // Skip junk values (e.g. "vvhg") instead of failing the whole save.
      functions.logger.warn("crmBridgeCmsCatalog: skip invalid merchant URL", {
        id,
        urlKey,
      });
      delete accepted[urlKey];
    } else {
      accepted[urlKey] = normalized.url;
    }
  }

  const resolvedName =
    (typeof accepted.name === "string" && accepted.name.trim()) ||
    (typeof accepted.display_name === "string" &&
      accepted.display_name.trim()) ||
    str(previous.name) ||
    str(previous.display_name) ||
    "";
  if (!resolvedName) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "Le nom est obligatoire."
    );
  }
  if ("name" in patch || "displayName" in patch) {
    accepted.name =
      (typeof accepted.name === "string" && accepted.name.trim()) ||
      resolvedName;
    accepted.display_name =
      (typeof accepted.display_name === "string" &&
        accepted.display_name.trim()) ||
      accepted.name;
    accepted.name_lowercase = String(accepted.name).toLowerCase();
  }

  if (Object.keys(accepted).length === 0) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "No editable fields supplied."
    );
  }

  accepted.updated_at = FieldValue.serverTimestamp();
  await doc.ref.update(accepted);

  const before: Record<string, unknown> = {};
  for (const key of Object.keys(accepted)) {
    if (key === "updated_at") continue;
    before[key] = toJsonValue(previous[key]);
  }

  await writeAuditLog({
    actor: caller,
    action: "merchant.updated",
    targetType: "merchant",
    targetId: id,
    before,
    after: toJsonValue(accepted) as Record<string, unknown>,
    metadata: { via: "cms_bridge" },
  });

  return getMerchantHandler({ id });
}

export async function setMerchantStatusHandler(
  data: unknown,
  caller: AdminCaller
): Promise<{ merchant: CmsMerchant; owner: CmsMerchantOwner | null }> {
  const id = requireStringArg(data, "id", 128);
  const status = requireStringArg(data, "status", 32);
  // CMS vocabulary → Firebase active/inactive
  let firebaseStatus: "active" | "inactive";
  if (status === "published" || status === "active") firebaseStatus = "active";
  else if (
    status === "unpublished" ||
    status === "inactive" ||
    status === "draft"
  ) {
    firebaseStatus = "inactive";
  } else {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "`status` must be published or unpublished."
    );
  }

  const doc = await getMerchantOrThrow(id);
  if (isDeleted(doc.data())) {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "Boutique is deleted."
    );
  }
  const previous = doc.data() ?? {};

  await doc.ref.update({
    status: firebaseStatus,
    updated_at: FieldValue.serverTimestamp(),
  });

  await writeAuditLog({
    actor: caller,
    action: "merchant.status_changed",
    targetType: "merchant",
    targetId: id,
    before: { status: previous.status ?? null },
    after: { status: firebaseStatus },
    metadata: { via: "cms_bridge" },
  });

  return getMerchantHandler({ id });
}

function bridgeCaller(body: Record<string, unknown>): AdminCaller {
  const email =
    typeof body.actor_email === "string" && body.actor_email.trim()
      ? body.actor_email.trim().slice(0, 200)
      : null;
  const uid =
    typeof body.actor_uid === "string" && body.actor_uid.trim()
      ? body.actor_uid.trim().slice(0, 128)
      : "crm-bridge";
  return { uid, email };
}

function bridgeSecretExpected(): string {
  const fromEnv = process.env.CRM_BRIDGE_SECRET?.trim();
  if (fromEnv) return fromEnv;
  try {
    const fromConfig = functions.config()?.crm?.bridge_secret;
    if (typeof fromConfig === "string" && fromConfig.trim()) {
      return fromConfig.trim();
    }
  } catch {
    // emulator / test
  }
  return "";
}

function bridgeSecretOk(req: functions.https.Request): boolean {
  const expected = bridgeSecretExpected();
  if (!expected) return false;
  const header = String(req.get("x-crm-bridge-secret") ?? "").trim();
  return header.length > 0 && header === expected;
}

function httpsErrorToStatus(err: unknown): {
  status: number;
  code: string;
  message: string;
} {
  if (err instanceof functions.https.HttpsError) {
    const map: Record<string, number> = {
      "invalid-argument": 400,
      "failed-precondition": 409,
      "not-found": 404,
      unauthenticated: 401,
      "permission-denied": 403,
    };
    return {
      status: map[err.code] ?? 400,
      code: err.code,
      message: err.message,
    };
  }
  functions.logger.error("crmBridgeCmsCatalog unexpected error", err);
  return { status: 500, code: "internal", message: "Request failed" };
}

/**
 * Sales CRM Edge `cms-catalog` → this HTTPS function.
 * Body: `{ action, actor_uid?, actor_email?, ... }`
 * actions: getOverview | listMerchants | listClients | getClient | updateClient |
 *          setClientStatus | getMerchant | updateMerchant | setMerchantStatus
 */
export const crmBridgeCmsCatalog = functions
  .region(ADMIN_REGION_LOCAL)
  .runWith({ memory: "256MB", timeoutSeconds: 60 })
  .https.onRequest(async (req, res) => {
    res.set("Access-Control-Allow-Origin", "null");
    res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
    res.set(
      "Access-Control-Allow-Headers",
      "content-type, x-crm-bridge-secret"
    );
    if (req.method === "OPTIONS") {
      res.status(204).send("");
      return;
    }
    if (req.method !== "POST") {
      res.status(405).json({ error: "Method not allowed" });
      return;
    }
    if (!bridgeSecretOk(req)) {
      res.status(401).json({ error: "Unauthorized" });
      return;
    }

    const body = (req.body ?? {}) as Record<string, unknown>;
    const action = String(body.action ?? "").trim();
    const caller = bridgeCaller(body);

    try {
      let result: unknown;
      switch (action) {
        case "getOverview":
          result = await getOverviewHandler();
          break;
        case "listMerchants":
          result = await listMerchantsHandler(body);
          break;
        case "listClients":
          result = await listClientsHandler(body);
          break;
        case "getClient":
          result = await getClientHandler(body);
          break;
        case "updateClient":
          result = await updateClientHandler(body, caller);
          break;
        case "setClientStatus":
          result = await setClientStatusHandler(body, caller);
          break;
        case "getMerchant":
          result = await getMerchantHandler(body);
          break;
        case "updateMerchant":
          result = await updateMerchantHandler(body, caller);
          break;
        case "setMerchantStatus":
          result = await setMerchantStatusHandler(body, caller);
          break;
        default:
          res.status(400).json({ error: "Unknown action" });
          return;
      }
      res.status(200).json({ data: result });
    } catch (err) {
      const { status, code, message } = httpsErrorToStatus(err);
      res.status(status).json({ error: message, code });
    }
  });
