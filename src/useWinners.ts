import { useEffect, useState } from 'react';
import * as api from './lib/api';

// Pets that won one of the last 4 weekly photo contests (loaded once, refreshed every 30 minutes).
let cache: { at: number; ids: Set<string> } | null = null;
let loading: Promise<Set<string>> | null = null;
function load() {
  if (cache && Date.now() - cache.at < 30 * 60_000) return Promise.resolve(cache.ids);
  loading ??= api.contestWinners().then((w) => { cache = { at: Date.now(), ids: new Set(w.map((x) => x.petId)) }; return cache.ids; })
    .catch(() => new Set<string>()).finally(() => { loading = null; });
  return loading;
}
export function useWinners() {
  const [ids, setIds] = useState<Set<string>>(cache?.ids ?? new Set());
  useEffect(() => { let alive = true; load().then((s) => alive && setIds(s)); return () => { alive = false; }; }, []);
  return ids;
}
