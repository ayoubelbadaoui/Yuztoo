/// <reference types="node" />
/**
 * Architecture guard for docs/sales-crm/DDD_COMPLIANCE_PROMPT.md:
 * Supabase only in services, components never call services, domain stays pure.
 */
import { readdirSync, readFileSync, statSync } from 'node:fs'
import { join, relative } from 'node:path'

import { describe, expect, it } from 'vitest'

// Vitest runs from the sales-crm folder (jsdom rewrites import.meta.url).
const SRC = join(process.cwd(), 'src')

function sourceFiles(dir: string): string[] {
  return readdirSync(dir).flatMap((name) => {
    const path = join(dir, name)
    if (statSync(path).isDirectory()) {
      return name === '__tests__' ? [] : sourceFiles(path)
    }
    return /\.(ts|tsx)$/.test(name) && !/\.test\.tsx?$/.test(name) ? [path] : []
  })
}

const files = sourceFiles(SRC).map((path) => ({
  path: relative(SRC, path),
  code: readFileSync(path, 'utf8'),
}))

/** Imports that bring in runtime values (type-only imports are allowed). */
function valueImports(code: string): string[] {
  return [...code.matchAll(/^import\s+(?!type\b)[^;'"]*?from\s+['"]([^'"]+)['"]/gms)].map(
    (match) => match[1],
  )
}

const offenders = (test: (file: (typeof files)[number]) => boolean) =>
  files.filter(test).map((file) => file.path)

describe('DDD architecture', () => {
  it('finds the source files', () => {
    expect(files.length).toBeGreaterThan(100)
  })

  it('imports the Supabase client only in services and lib', () => {
    expect(
      offenders(
        (file) =>
          !file.path.startsWith('lib/') &&
          !file.path.includes('/services/') &&
          valueImports(file.code).some((from) =>
            /lib\/supabaseClient|@supabase\/supabase-js/.test(from),
          ),
      ),
    ).toEqual([])
  })

  it('calls supabase.* only in services and lib', () => {
    expect(
      offenders(
        (file) =>
          !file.path.startsWith('lib/') &&
          !file.path.includes('/services/') &&
          /\bsupabase\.(from|rpc|channel|storage|functions|auth)\b/.test(file.code),
      ),
    ).toEqual([])
  })

  it('never lets a component or page call a service directly', () => {
    expect(
      offenders(
        (file) =>
          (/\/(components|containers)\//.test(file.path) ||
            /^(App|main)\.tsx$/.test(file.path)) &&
          valueImports(file.code).some((from) => from.includes('/services/')),
      ),
    ).toEqual([])
  })

  it('keeps domain code pure: no services, hooks, React or Supabase', () => {
    expect(
      offenders(
        (file) =>
          file.path.includes('/domain/') &&
          valueImports(file.code).some((from) =>
            /\/services\/|\/hooks\/|^react$|supabase/.test(from),
          ),
      ),
    ).toEqual([])
  })
})
