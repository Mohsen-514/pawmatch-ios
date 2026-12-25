import { useEffect, useState } from 'react';
import * as api from './lib/api';
import type { Pet } from './types';

/** Loads (and caches) the pets with the given ids. */
export function usePets(ids: string[]) {
  const [map, setMap] = useState<Record<string, Pet>>({});
  const key = [...new Set(ids)].sort().join(',');
  useEffect(() => {
    let alive = true;
    const missing = key ? key.split(',').filter((id) => !map[id]) : [];
    if (!missing.length) return;
    Promise.all(missing.map((id) => api.getPet(id).catch(() => null))).then((list) => {
      if (!alive) return;
      setMap((m) => { const n = { ...m }; list.forEach((p) => p && (n[p.id] = p)); return n; });
    });
    return () => { alive = false; };
  }, [key]);
  return map;
}
