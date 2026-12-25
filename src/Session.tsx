import AsyncStorage from '@react-native-async-storage/async-storage';
import React, { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import * as api from './lib/api';
import { supabase } from './lib/supabase';
import type { Match, Pet, UserDoc } from './types';

// FIX (High): before, if the profile could not load at start-up (weak mobile data, offline),
// the error was swallowed and the user looked like a NEW user (no profile, no pets), so the gate
// sent them to onboarding, where they could create a duplicate pet. Now a failed load sets
// `loadError` and the gate shows a "Try again" screen instead.

/** The signed-in person. `uid` keeps the name the screens already use. */
export interface User { uid: string; email: string | null }
const toUser = (u: { id: string; email?: string | null } | null | undefined): User | null =>
  u ? { uid: u.id, email: u.email ?? null } : null;
let current: User | null = null;

interface Ctx {
  user: User | null;
  ready: boolean;
  loadError: boolean;
  profile: UserDoc | null;
  pets: Pet[];
  pet: Pet | null; // the pet you are swiping as
  matches: Match[];
  unread: number;
  setActive: (id: string) => void;
  reload: () => Promise<void>;
  retry: () => Promise<void>;
  signOut: () => Promise<void>;
}
const SessionCtx = createContext<Ctx | null>(null);
const ACTIVE = 'pawmatch.activePet';

export function SessionProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [ready, setReady] = useState(false);
  const [loadError, setLoadError] = useState(false);
  const [profile, setProfile] = useState<UserDoc | null>(null);
  const [pets, setPets] = useState<Pet[]>([]);
  const [activeId, setActiveId] = useState<string | null>(null);
  const [matches, setMatches] = useState<Match[]>([]);

  const reload = useCallback(async () => {
    const u = current;
    if (!u) { setProfile(null); setPets([]); return; }
    const [p, list] = await Promise.all([api.getUser(u.uid), api.myPets(u.uid)]);
    setProfile(p);
    setPets(list);
    api.reportDevice().catch(() => {}); // 1.6.0: iPhone / Android count (never blocks)
  }, []);

  const loadSafely = useCallback(async () => {
    try { await reload(); setLoadError(false); }
    catch (e) { console.warn('[session] load failed', e); setLoadError(!!current); }
  }, [reload]);

  useEffect(() => {
    AsyncStorage.getItem(ACTIVE).then((id) => id && setActiveId(id));
    let lastId: string | null | undefined;
    const apply = async (u: User | null) => {
      if (lastId !== undefined && (u?.uid ?? null) === lastId) return; // token refresh, same person
      lastId = u?.uid ?? null;
      current = u;
      // load the profile first, so screens never see a signed-in user without their data
      await loadSafely();
      setUser(u);
      setReady(true);
    };
    supabase.auth.getSession().then(({ data }) => apply(toUser(data.session?.user)));
    // Supabase warns not to await other Supabase calls inside this callback, so run it next tick.
    const { data: sub } = supabase.auth.onAuthStateChange((_e, session) => {
      setTimeout(() => apply(toUser(session?.user)), 0);
    });
    return () => sub.subscription.unsubscribe();
  }, [loadSafely]);

  useEffect(() => {
    if (!user) { setMatches([]); return; }
    return api.watchMatches(user.uid, setMatches);
  }, [user?.uid]);

  const setActive = useCallback((id: string) => { setActiveId(id); AsyncStorage.setItem(ACTIVE, id); }, []);
  const pet = useMemo(() => pets.find((p) => p.id === activeId) ?? pets[0] ?? null, [pets, activeId]);
  const unread = useMemo(
    () => (user ? matches.filter((m) => api.isUnread(m, user.uid) || !m.lastSender).length : 0),
    [matches, user?.uid],
  );

  const signOut = useCallback(async () => {
    await supabase.auth.signOut({ scope: 'local' });
    await AsyncStorage.removeItem(ACTIVE);
  }, []);

  return (
    <SessionCtx.Provider value={{ user, ready, loadError, profile, pets, pet, matches, unread, setActive, reload, retry: loadSafely, signOut }}>
      {children}
    </SessionCtx.Provider>
  );
}

export function useSession() {
  const c = useContext(SessionCtx);
  if (!c) throw new Error('useSession must be inside SessionProvider');
  return c;
}
