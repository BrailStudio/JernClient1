import { expect, test } from 'bun:test'
import { isOwnMediaUrl } from './ownMedia'

test('вложения чата грузятся только из своего хранилища', () => {
  expect(isOwnMediaUrl('https://cdn.jern-trade.invalid/chat/a.png')).toBe(true)
  expect(isOwnMediaUrl('https://CDN.jern.invalid/chat/a.png')).toBe(true)
  expect(isOwnMediaUrl('blob:tauri://localhost/123')).toBe(true)
  expect(isOwnMediaUrl('http://cdn.jern-trade.invalid/a.png')).toBe(false)
  expect(isOwnMediaUrl('https://cdn.jern-trade.invalid.evil.io/a.png')).toBe(false)
  expect(isOwnMediaUrl('https://evil.io/track.png')).toBe(false)
  expect(isOwnMediaUrl('')).toBe(false)
})
