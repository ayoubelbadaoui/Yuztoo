import { describe, expect, it } from 'vitest'

import { isMetaId, isUuid, safeEqual, safeReturnPath } from '../guards.ts'

describe('isMetaId', () => {
  it('accepts Graph ids and FB comment ids', () => {
    expect(isMetaId('17895695668004550')).toBe(true)
    expect(isMetaId('122101_998877')).toBe(true)
  })

  it('rejects anything that could reach another Graph path', () => {
    for (const bad of ['me/accounts', '123/likes', '123?fields=x', '../123', '', ' 123', null, 42]) {
      expect(isMetaId(bad)).toBe(false)
    }
  })
})

describe('isUuid', () => {
  it('accepts a uuid and rejects the rest', () => {
    expect(isUuid('6f1c2a4e-8b0d-4c7e-9a51-3d2f7b9e0c11')).toBe(true)
    expect(isUuid('6f1c2a4e')).toBe(false)
    expect(isUuid(undefined)).toBe(false)
  })
})

describe('safeReturnPath', () => {
  const fallback = '/?page=channels'

  it('keeps same-site paths', () => {
    expect(safeReturnPath('/?page=channels&reconnect=x', fallback)).toBe(
      '/?page=channels&reconnect=x',
    )
  })

  it('refuses paths a browser reads as another site', () => {
    for (const bad of ['//evil.com', '/\\evil.com', 'https://evil.com', 'evil', '/x\n', 7]) {
      expect(safeReturnPath(bad, fallback)).toBe(fallback)
    }
  })
})

describe('safeEqual', () => {
  it('compares like ===', () => {
    expect(safeEqual('abc', 'abc')).toBe(true)
    expect(safeEqual('abc', 'abd')).toBe(false)
    expect(safeEqual('abc', 'abcd')).toBe(false)
    expect(safeEqual('', '')).toBe(true)
  })
})
