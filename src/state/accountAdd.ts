import { create } from 'zustand'
import { openModal } from './ui'

export type AccountAddKind = 'microsoft' | 'offline' | 'jern'

export const useAccountAdd = create<{ kind: AccountAddKind | null }>(() => ({ kind: null }))

/// Without a kind the window offers the choice; with one it opens straight on
/// that sign-in, which is how the purchase and assistant gates reach Jern.
export function openAccountAdd(kind?: AccountAddKind) {
  // Jern Client has no Jern web account (the original's sign-in needed its own servers): nothing to open.
  if (kind === 'jern') return
  useAccountAdd.setState({ kind: kind ?? null })
  openModal('accModal')
}
