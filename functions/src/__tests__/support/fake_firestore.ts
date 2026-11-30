/**
 * Test support: a small in-memory Firestore for driving the real Cloud
 * Function handlers in Jest, with read failures injectable by path.
 *
 * Covers what the notification fan-out paths use: doc().get(),
 * collection().get(), collectionGroup().where('==').get(), batch writes.
 */

type Data = Record<string, unknown>;

export class FakeFirestore {
  readonly docs = new Map<string, Data>();
  /** Paths whose reads (and reads of anything beneath them) throw
   *  `unavailable`. `group:<id>` fails a collection-group query. */
  readonly failingReads = new Set<string>();
  readonly writes: Array<{ path: string; data: Data }> = [];

  seed(path: string, data: Data): void {
    this.docs.set(path, data);
  }

  collection(path: string): FakeCollection {
    return new FakeCollection(this, path);
  }

  doc(path: string): FakeDoc {
    return new FakeDoc(this, path);
  }

  collectionGroup(id: string): FakeGroupQuery {
    return new FakeGroupQuery(this, id, []);
  }

  batch(): FakeBatch {
    return new FakeBatch();
  }

  async runTransaction<T>(
    fn: (tx: {
      get: (ref: FakeDoc) => Promise<FakeSnap>;
      update: (ref: FakeDoc, d: Data) => void;
      set: (ref: FakeDoc, d: Data, o?: unknown) => void;
    }) => Promise<T>
  ): Promise<T> {
    const ops: Array<() => Promise<void>> = [];
    const result = await fn({
      get: (ref) => ref.get(),
      update: (ref, d) => void ops.push(() => ref.update(d)),
      set: (ref, d) => void ops.push(() => ref.set(d)),
    });
    for (const op of ops) await op();
    return result;
  }

  failIfListed(path: string): void {
    const failing = [...this.failingReads].some(
      (f) => path === f || path.startsWith(`${f}/`)
    );
    if (failing) {
      const e = new Error(`14 UNAVAILABLE: read ${path}`) as Error & {
        code: number;
      };
      e.code = 14;
      throw e;
    }
  }

  /** Writes recorded under `users/{uid}/notifications`. */
  notificationsFor(): Array<{ uid: string; id: string; data: Data }> {
    return this.writes
      .filter((w) => /^users\/[^/]+\/notifications\/[^/]+$/.test(w.path))
      .map((w) => {
        const [, uid, , id] = w.path.split("/");
        return { uid, id, data: w.data };
      });
  }
}

export class FakeDoc {
  constructor(
    private readonly db: FakeFirestore,
    readonly path: string
  ) {}

  get id(): string {
    return this.path.split("/").pop() as string;
  }

  get parent(): FakeCollection {
    return new FakeCollection(
      this.db,
      this.path.split("/").slice(0, -1).join("/")
    );
  }

  collection(sub: string): FakeCollection {
    return new FakeCollection(this.db, `${this.path}/${sub}`);
  }

  async get(): Promise<FakeSnap> {
    this.db.failIfListed(this.path);
    return new FakeSnap(this, this.db.docs.get(this.path));
  }

  async set(data: Data): Promise<void> {
    this.db.writes.push({ path: this.path, data });
    this.db.docs.set(this.path, { ...(this.db.docs.get(this.path) ?? {}), ...data });
  }

  async update(data: Data): Promise<void> {
    await this.set(data);
  }
}

export class FakeSnap {
  constructor(
    readonly ref: FakeDoc,
    private readonly value: Data | undefined
  ) {}

  get id(): string {
    return this.ref.id;
  }

  get exists(): boolean {
    return this.value !== undefined;
  }

  data(): Data | undefined {
    return this.value;
  }
}

export class FakeCollection {
  constructor(
    private readonly db: FakeFirestore,
    readonly path: string
  ) {}

  get id(): string {
    return this.path.split("/").pop() as string;
  }

  get parent(): FakeDoc | null {
    const parts = this.path.split("/");
    return parts.length < 2
      ? null
      : new FakeDoc(this.db, parts.slice(0, -1).join("/"));
  }

  private static autoId = 0;

  doc(id?: string): FakeDoc {
    return new FakeDoc(
      this.db,
      `${this.path}/${id ?? `auto${++FakeCollection.autoId}`}`
    );
  }

  where(field: string, op: string, value: unknown): FakeCollectionQuery {
    return new FakeCollectionQuery(this, [[field, op, value]]);
  }

  async add(data: Data): Promise<FakeDoc> {
    const ref = this.doc();
    await ref.set(data);
    return ref;
  }

  async get(): Promise<{ docs: FakeSnap[]; size: number; empty: boolean }> {
    this.db.failIfListed(this.path);
    const depth = this.path.split("/").length + 1;
    const docs = [...this.db.docs.entries()]
      .filter(
        ([p]) => p.startsWith(`${this.path}/`) && p.split("/").length === depth
      )
      .map(([p, d]) => new FakeSnap(new FakeDoc(this.db, p), d));
    return { docs, size: docs.length, empty: docs.length === 0 };
  }
}

type Filter = [string, string, unknown];

const comparable = (v: unknown): unknown =>
  v && typeof (v as { toDate?: unknown }).toDate === "function"
    ? (v as { toDate: () => Date }).toDate().getTime()
    : v instanceof Date
      ? v.getTime()
      : v;

function matches(d: Data, filters: Filter[]): boolean {
  return filters.every(([f, op, v]) => {
    const a = comparable(d[f]) as number;
    const b = comparable(v) as number;
    switch (op) {
      case "==":
        return a === b;
      case "<=":
        return a !== undefined && a <= b;
      case "<":
        return a !== undefined && a < b;
      case ">=":
        return a !== undefined && a >= b;
      case ">":
        return a !== undefined && a > b;
      default:
        throw new Error(`FakeFirestore: unsupported op ${op}`);
    }
  });
}

export class FakeCollectionQuery {
  constructor(
    private readonly col: FakeCollection,
    private readonly filters: Filter[]
  ) {}

  where(field: string, op: string, value: unknown): FakeCollectionQuery {
    return new FakeCollectionQuery(this.col, [
      ...this.filters,
      [field, op, value],
    ]);
  }

  async get(): Promise<{ docs: FakeSnap[]; size: number; empty: boolean }> {
    const all = await this.col.get();
    const docs = all.docs.filter((d) => matches(d.data() ?? {}, this.filters));
    return { docs, size: docs.length, empty: docs.length === 0 };
  }
}

export class FakeGroupQuery {
  constructor(
    private readonly db: FakeFirestore,
    private readonly id: string,
    private readonly filters: Filter[]
  ) {}

  where(field: string, op: string, value: unknown): FakeGroupQuery {
    return new FakeGroupQuery(this.db, this.id, [
      ...this.filters,
      [field, op, value],
    ]);
  }

  async get(): Promise<{ docs: FakeSnap[]; size: number; empty: boolean }> {
    this.db.failIfListed(`group:${this.id}`);
    const docs = [...this.db.docs.entries()]
      .filter(([p, d]) => {
        const parts = p.split("/");
        return (
          parts.length % 2 === 0 &&
          parts[parts.length - 2] === this.id &&
          matches(d, this.filters)
        );
      })
      .map(([p, d]) => new FakeSnap(new FakeDoc(this.db, p), d));
    return { docs, size: docs.length, empty: docs.length === 0 };
  }
}

export class FakeBatch {
  private readonly ops: Array<() => Promise<void>> = [];

  set(ref: FakeDoc, data: Data): FakeBatch {
    this.ops.push(() => ref.set(data));
    return this;
  }

  update(ref: FakeDoc, data: Data): FakeBatch {
    this.ops.push(() => ref.update(data));
    return this;
  }

  async commit(): Promise<void> {
    for (const op of this.ops) await op();
  }
}

/** A Firestore-Timestamp-like value for seeded data. */
export const ts = (date: Date) => ({ toDate: () => date });
