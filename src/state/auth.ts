// The "logged in to Jern" flag for the UI. It does not store the token.
import { create } from 'zustand'
import { hasJernAccount } from '../lib/api'
import { SECRETS_CHANGED_EVENT } from '../lib/secure'

interface AuthState {
  jern: boolean
  sync: () => void
}

export const useAuth = create<AuthState>((set) => ({
  jern: hasJernAccount(),
  sync: () => {
    const jern = hasJernAccount()
    set((s) => (s.jern === jern ? s : { ...s, jern }))
  },
}))

export const syncAuth = () => useAuth.getState().sync()

export const useHasJern = () => useAuth((s) => s.jern)

if (typeof window !== 'undefined') window.addEventListener(SECRETS_CHANGED_EVENT, syncAuth)
