# Yuztoo Sales CRM — Feature Delivery Bible

**Mandatory gate for every feature task.**  
Do not call a feature “done” until every applicable section below is ticked.  
This bible **orders the work** so UI never ships ahead of domain, database, security, or performance.

| Document role | Path |
|---------------|------|
| **This file** — how to ship any feature end-to-end | `FEATURE-DELIVERY-BIBLE.md` |
| Quick reminders while coding | [CRM-HOLLY-BOOK.md](./CRM-HOLLY-BOOK.md) |
| DDD / services-only Supabase | [DDD_COMPLIANCE_PROMPT.md](./DDD_COMPLIANCE_PROMPT.md) |
| Security checklist | [SECURITY_GUIDELINES.md](./SECURITY_GUIDELINES.md) |
| Supabase architecture / RLS / Edge | [supabase/SUPABASE-HOLLY-BOOK.md](./supabase/SUPABASE-HOLLY-BOOK.md) |
| Domain → tables map | [supabase/09-feature-playbook.md](./supabase/09-feature-playbook.md) |
| Folders & design tokens | [PROJECT_STRUCTURE.md](./PROJECT_STRUCTURE.md) |

**Stack reminder:** Sales CRM = Supabase + Vite/React/TS under `sales-crm/`.  
**No Firebase** in these features. **No `supabase.from` / `.rpc` outside `src/features/**/services/**`.**

---

## 0 — Before writing code (scope)

Copy this block into the task notes and fill it. If any answer is “unknown”, stop and clarify with the human.

```
Feature name:
User story (one sentence):
Workspace scope: [ ] tenant (workspace_id)  [ ] global/admin  [ ] public token
Actors / roles: owner | admin | seller | viewer | public
Happy path:
Failure paths:
Out of scope:
Depends on (other features / tables):
Acceptance checks (3–7 bullets a human can verify in the UI):
```

Rules:

- Prefer **one bounded context** (`src/features/<name>/`). Do not reach into another feature’s internals; call its **service** or share a documented contract.
- If the change would invent a new cross-cutting pattern (auth, realtime, storage, bridge), **ask the human** before coding.
- Search first: existing service, migration, hook, component — extend before inventing.

---

## 1 — Ordered delivery (never skip ahead)

Work **in this order**. Later steps may refine earlier ones, but do not ship UI that talks to mock data when the task is “wire to database”.

| Step | Layer | Done means |
|------|--------|------------|
| **1** | **Business / domain** | Types, enums, labels, pure rules in `domain/` (no React, no Supabase) |
| **2** | **Database** | Migration: tables, FKs, indexes, `workspace_id`, CHECKs, `updated_at` if needed |
| **3** | **Security (RLS)** | RLS on; policies for select/insert/update/delete; two-workspace smoke |
| **4** | **Services** | `*Service.ts` (+ mapper); `{ data, error }`; explicit `.select(...)` |
| **5** | **Hooks** | Orchestration only; call services; loading / error state |
| **6** | **UI / UX** | Screens use design tokens; loading / empty / error; pagination |
| **7** | **Optimisation** | Indexes match filters; no unbounded lists; advisors clean for new objects |
| **8** | **Verify + docs** | Manual acceptance; advisors; CHANGELOG if pattern/schema changed |

Detail for steps 2–4 + Edge: [09-feature-playbook.md](./supabase/09-feature-playbook.md).

Dependency direction (do not reverse):

```
billing → quotes
contracts → quotes
inbox → leads
marketing / whatsapp / calendar / pipeline / dashboard → leads (or shared refs)
```

---

## 2 — Business logic (domain)

- [ ] Ubiquitous language matches product vocabulary (lead, stage, quote, contrat…).
- [ ] Invariants live in **domain** or **service** (not only in the form).
- [ ] Illegal transitions are rejected server-side when they matter (CHECK, RPC, or Edge) — client validation is UX only.
- [ ] Money / dates / statuses use shared formatters; no ad-hoc `toLocaleString` scatter.
- [ ] Soft deletes vs hard deletes decided explicitly; cascade behaviour documented in the migration comment.
- [ ] Cross-feature side effects (e.g. inbox → create lead) go through the **owning** feature’s service.

---

## 3 — Database

### Schema

- [ ] Every tenant table has **`workspace_id uuid not null`** → `workspaces(id)` `on delete cascade` (unless proven global).
- [ ] Primary keys are **uuid** (`gen_random_uuid()`), not business codes like `LD-*`.
- [ ] Enums as Postgres enums or constrained text — same values as domain types.
- [ ] Numeric amounts: `numeric` with check `>= 0` when applicable.
- [ ] `created_at` / `updated_at timestamptz`; trigger for `updated_at` when rows are edited.
- [ ] Foreign keys for real relations; no orphan ids without a reason.

### Migrations

- [ ] File under `sales-crm/supabase/migrations/` with timestamp prefix.
- [ ] Idempotent where practical (`if not exists`, drop policy before recreate).
- [ ] Applied via migration tooling / MCP `apply_migration` — not one-off Dashboard edits without a file.
- [ ] Seed data (if any) is **workspace-scoped**; never pollute Meta Review / reviewer tenants unless asked.

### Indexes (minimum)

- [ ] Index on `workspace_id`.
- [ ] Composite indexes matching real queries (`workspace_id, updated_at desc`, `workspace_id, stage`, etc.).
- [ ] FK columns used in joins/filters are indexed.

Deep dive: [supabase/03-database-and-rls.md](./supabase/03-database-and-rls.md) · [supabase/06-performance.md](./supabase/06-performance.md).

---

## 4 — Security

### Always

- [ ] **RLS enabled** on every new table.
- [ ] Policies use membership helper (`private.is_workspace_member` or equivalent) — not “authenticated can do anything”.
- [ ] Write roles match product (`owner` / `admin` / `seller` …); delete often narrower than update.
- [ ] **Service role never** in the browser or committed env that ships to Vite.
- [ ] Client `VITE_*` = anon / publishable only.
- [ ] Secrets (Meta, bridge, cron) in Vault / Edge secrets / server env only.
- [ ] Errors to the UI: safe message only — no stack, SQL, or internal paths.
- [ ] Logs: no passwords, tokens, full PII dumps.

### When privileged / external

- [ ] Webhooks / OAuth / signing / payments → **Edge Function** (or RPC with tight grants), not browser Admin.
- [ ] Public share links → opaque token + expiry (+ single-use if signing); never broad `select` by id.
- [ ] CORS whitelist; never `*` with credentials.
- [ ] Tick [07-security-traps.md](./supabase/07-security-traps.md) for the topic you touched.

### Prove it

- [ ] User A in workspace A **cannot** read/write workspace B rows (SQL or API smoke).
- [ ] Viewer (if exists) cannot mutate seller-only fields.
- [ ] Run **security advisors** after schema / policy changes.

Full list: [SECURITY_GUIDELINES.md](./SECURITY_GUIDELINES.md).

---

## 5 — Services & DDD (application boundary)

- [ ] All Supabase I/O in `src/features/<domain>/services/**`.
- [ ] Hooks / components / pages **import services only** — never `supabase`.
- [ ] Return shape: `{ data: T | null; error: Error | null }`.
- [ ] Explicit column lists (`.select('id, name, …')`) — no `select('*')` on growing tables.
- [ ] Always filter by `workspace_id` (from auth session), even though RLS also enforces it.
- [ ] Mapper (`*Mapper.ts`) isolates DB snake_case from domain camelCase.
- [ ] Realtime: `*Realtime.ts` under services; hooks only subscribe / cleanup.
- [ ] Prefer RPC for multi-table writes or aggregates that would race in the client.
- [ ] File length: prefer **&lt; ~300 lines**; split hooks (`useXFormState`, loaders, submit) instead of monoliths.

---

## 6 — UI / UX

### Shell & tokens

- [ ] Use design tokens from `src/index.css` / Tailwind theme (`bg-card`, `text-muted-foreground`, `border-border`, `bg-primary`…).
- [ ] **No hardcoded hex** in feature UI (`bg-[#…]`, raw `text-white` for theming).
- [ ] Matches existing Sales CRM density (tables, panels, badges) — no one-off visual language.
- [ ] New nav entry goes in `src/app/navigation.ts`, not hardwired inside the shell.

### States (mandatory on every data screen)

- [ ] **Loading** — skeleton or spinner; no empty flash that looks like “no data”.
- [ ] **Empty** — short explanation + next action when useful.
- [ ] **Error** — human message + retry when safe.
- [ ] Disabled / busy buttons during mutations; prevent double-submit.

### Lists & forms

- [ ] Paginate growing lists (**default 25**, max 100) — same pattern as leads.
- [ ] Search / filters reset page to 1.
- [ ] Forms validate for UX; service still enforces required fields / ranges.
- [ ] Destructive actions need confirm.
- [ ] Optimistic UI only when rollback / reload on failure is implemented (see pipeline).

### Copy & a11y

- [ ] French product copy consistent with neighbouring screens (or l10n if the surface already uses it).
- [ ] Controls have labels; icon-only buttons have `aria-label` / `title`.
- [ ] Contrast readable in light and dark.

### CMS App (`?cms=1`) extras

- [ ] Still **no Firebase SDK** in the browser.
- [ ] Publish gates (preview / test account) respected — see [CMS-APP.md](./CMS-APP.md).

---

## 7 — Database & client optimisation

- [ ] No unbounded `.select` of a whole catalogue for tables that can grow.
- [ ] Lists use `.range` + `count: 'exact'` (or equivalent) when paging.
- [ ] Dashboard / KPI: prefer one RPC or a narrow aggregate query over N chatty round-trips.
- [ ] Realtime: filter by `workspace_id` (and user when needed); unsubscribe on unmount.
- [ ] Cache stable reference data in memory when appropriate; do not refetch on every click.
- [ ] After schema work: run **performance advisors**; fix or consciously defer with a note.
- [ ] Avoid `auth.uid()` re-eval pitfalls in policies — prefer `(select auth.uid())` pattern where advisors warn.

Egress habits: [SUPABASE_BEST_PRACTICES.md](./SUPABASE_BEST_PRACTICES.md) · [supabase/06-performance.md](./supabase/06-performance.md).

---

## 8 — Definition of Done (DoD)

A feature task is **done** only when:

1. Steps **1 → 7** applicable boxes are ticked.  
2. Acceptance checks from §0 pass on localhost (or staging).  
3. `npx tsc --noEmit` (or project typecheck) passes for touched code.  
4. New/changed tables: **security + performance advisors** reviewed.  
5. No secrets in the diff; no service role in client bundles.  
6. If schema or a reusable pattern changed: update [supabase/CHANGELOG.md](./supabase/CHANGELOG.md) (and this bible / holly book if rules changed).  
7. PR / handoff notes state **what**, **why**, and **how to test** (see [CODE_REVIEW_CHECKLIST.md](./architecture/CODE_REVIEW_CHECKLIST.md)).

**Partial delivery** (e.g. UI-only mock) is allowed only if the task explicitly says so — then mark remaining steps as **deferred** with a follow-up task id, never as “done”.

---

## 9 — Per-task checklist (paste into the PR / chat)

```markdown
### Feature Delivery Bible — gate
- [ ] §0 Scope filled
- [ ] §1 Order respected (domain → DB → RLS → service → hooks → UI → perf)
- [ ] §2 Business rules in domain/service
- [ ] §3 Migration + indexes + workspace_id
- [ ] §4 RLS + no service role in browser + cross-tenant smoke
- [ ] §5 Services-only Supabase + { data, error } + explicit select
- [ ] §6 Loading / empty / error + tokens + pagination
- [ ] §7 No unbounded lists + advisors
- [ ] §8 DoD (typecheck, docs/CHANGELOG if needed)
```

---

## 10 — Anti-patterns (instant fail)

| Anti-pattern | Do instead |
|--------------|------------|
| `supabase` in a component/hook | Call `features/.../services` |
| UI-only “security” | RLS (+ Edge for secrets) |
| `select('*')` on tenant lists | Explicit columns + pagination |
| Shipping without `workspace_id` | Add column + policies first |
| Firebase in Sales CRM feature | Edge bridge contract only |
| Hardcoded colors / one-off layout language | Design tokens + existing components |
| Giant hook / 800-line service | Split by concern |
| Dashboard SQL edits with no migration file | Commit a migration |
| Calling “done” with empty advisors ignored | Run + note findings |

---

## 11 — How agents must use this bible

1. **Read this file** at the start of every Sales CRM feature task.  
2. Fill **§0** before edits.  
3. Implement in **§1 order**.  
4. Paste **§9** and tick boxes before claiming done.  
5. For Supabase topics, also tick [SUPABASE-HOLLY-BOOK.md](./supabase/SUPABASE-HOLLY-BOOK.md) and verify with official `search_docs` when unsure.  
6. Conflict between this bible and a one-off request → **ask the human**; do not invent a new house style.

---

**Status:** Active — 2026-11-28.  
Update this file when a new reusable rule appears; log schema/pattern changes in [supabase/CHANGELOG.md](./supabase/CHANGELOG.md).
