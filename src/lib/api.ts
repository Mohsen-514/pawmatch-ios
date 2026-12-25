import AsyncStorage from '@react-native-async-storage/async-storage';
import Constants from 'expo-constants';
import { Platform } from 'react-native';
import { supabase } from './supabase';
import type { Booking, Comment, Match, Message, Payment, Pet, Post, PostKind, Tier, UserDoc } from '../types';

// Supabase version of the data layer. Same exports and signatures as the Firebase version,
// so the screens did not change. The database itself (tables, security rules, match creation,
// chat summary) is in supabase/schema.sql.

const now = () => Date.now();
type Row = Record<string, any>;

/** Supabase answers { data, error }; turn an error into a thrown Error like Firebase did. */
function ok<T>(r: { data: T; error: { message: string; code?: string } | null }): T {
  if (r.error) { const e: any = new Error(r.error.message); e.code = r.error.code; throw e; }
  return r.data;
}
const logErr = (where: string) => (e: unknown) => console.warn(`[supabase] ${where}:`, e);

// ---------- users ----------
export async function getUser(uid: string): Promise<UserDoc | null> {
  const r = ok(await supabase.from('profiles').select('*').eq('id', uid).maybeSingle());
  if (!r) return null;
  const until = r.tier_until == null ? null : Number(r.tier_until);
  const tier: Tier = r.tier !== 'silver' && until && until > now() ? r.tier : 'silver';
  return { name: r.name, city: r.city, createdAt: Number(r.created_at), tier, tierUntil: tier === 'silver' ? null : until };
}
export async function saveUser(uid: string, data: Partial<UserDoc>) {
  const row: Row = { id: uid };
  if (data.name !== undefined) row.name = data.name;
  if (data.city !== undefined) row.city = data.city;
  ok(await supabase.from('profiles').upsert(row, { onConflict: 'id' }));
}

/** 1.6.0: remember which phone type (iPhone / Android) and app version this person uses. Never blocks the app. */
export async function reportDevice() {
  const v = String(Constants.expoConfig?.version ?? '').replace(/[^0-9.]/g, '').slice(0, 20);
  const p = Platform.OS === 'ios' || Platform.OS === 'android' ? Platform.OS : 'web';
  if (!v) return;
  ok(await supabase.rpc('report_device', { p, v }));
}

// ---------- pets ----------
// SECURITY: the drawing data comes from other users and is put into an SVG picture, so only
// known keys, hex colours and small numbers are kept (anything else falls back to a safe value).
const HEX = /^#[0-9a-fA-F]{3,8}$/;
/** SECURITY: only show photos from our Cloudinary account or small built-in images (no tracking links). */
export const safePhoto = (u: any): string | null =>
  typeof u === 'string' && (/^https:\/\/res\.cloudinary\.com\/xdzhbz0f\//.test(u) || /^data:image\/(jpeg|png|webp);base64,/.test(u)) ? u : null;
function safeArt(a: any): Pet['art'] {
  const c = (v: any, d: string) => (typeof v === 'string' && HEX.test(v) ? v : d);
  const n = (v: any) => (v === 1 ? 1 : 0);
  return {
    t: ['dog', 'cat', 'rabbit', 'bird', 'paw'].includes(a?.t) ? a.t : 'paw',
    coat: c(a?.coat, '#E9B65C'), dark: c(a?.dark, '#C98A34'), muz: c(a?.muz, '#F6D9A2'),
    bg: c(a?.bg, '#FFE8A3'), bg2: c(a?.bg2, '#FFD1DC'), acc: c(a?.acc, '#E5484D'),
    ear: a?.ear === 'up' ? 'up' : 'down', tongue: n(a?.tongue), patch: n(a?.patch), eye: c(a?.eye, '#E8A33D'),
  };
}
const petCache = new Map<string, Pet>();
const toPet = (r: Row): Pet => {
  const p: Pet = {
    id: r.id, ownerId: r.owner_id, ownerName: r.owner_name, name: r.name, species: r.species,
    kind: r.kind ?? undefined, breed: r.breed, age: r.age, gender: r.gender, size: r.size ?? null,
    weightKg: r.weight_kg == null ? null : Number(r.weight_kg), favActivity: r.fav_activity ?? null, favFood: r.fav_food ?? null,
    lat: r.lat ?? null, lng: r.lng ?? null,
    lookingFor: r.looking_for, tags: r.tags ?? [], vaccinated: r.vaccinated, about: r.about,
    prompts: Array.isArray(r.prompts) ? r.prompts : [], photo: safePhoto(r.photo), photos: (Array.isArray(r.photos) ? r.photos : []).map(safePhoto).filter(Boolean).slice(0, 5) as string[], art: safeArt(r.art), city: r.city, createdAt: Number(r.created_at),
  };
  petCache.set(p.id, p);
  return p;
};
const fromPet = (p: Partial<Pet>): Row => {
  const map: Record<string, string> = {
    ownerId: 'owner_id', ownerName: 'owner_name', lookingFor: 'looking_for', createdAt: 'created_at',
    weightKg: 'weight_kg', favActivity: 'fav_activity', favFood: 'fav_food',
  };
  const row: Row = {};
  for (const [k, v] of Object.entries(p)) if (v !== undefined && k !== 'id') row[map[k] ?? k] = v;
  if ('kind' in p) row.kind = p.kind || null;
  return row;
};

export async function myPets(uid: string) {
  const rows = ok(await supabase.from('pets').select('*').eq('owner_id', uid).order('created_at'));
  return (rows ?? []).map(toPet);
}

export async function getPet(id: string) {
  if (petCache.has(id)) return petCache.get(id)!;
  const r = ok(await supabase.from('pets').select('*').eq('id', id).maybeSingle());
  return r ? toPet(r) : null;
}

export async function savePet(pet: Omit<Pet, 'id' | 'createdAt'> & { id?: string; createdAt?: number }) {
  const { id, createdAt: _c, ...data } = pet;
  if (id) {
    ok(await supabase.from('pets').update(fromPet(data)).eq('id', id));
    petCache.delete(id);
    return id;
  }
  const r = ok(await supabase.from('pets').insert(fromPet(data)).select('id').single());
  if (!r) throw new Error('Pet not saved');
  return r.id as string;
}

/** My name and area changed: copy them onto my pets (only those two fields). */
export const updateOwnerOnPets = async (uid: string, ownerName: string, city: string) => {
  ok(await supabase.from('pets').update({ owner_name: ownerName, city }).eq('owner_id', uid));
};

export const deletePet = async (id: string) => { ok(await supabase.from('pets').delete().eq('id', id)); };

// ---------- discover ----------
// The database (discover_pets2) skips pets already swiped and orders them: same species first,
// then the nearest (in 5 km steps), then the newest. We send the ids already in the deck so a
// top-up never repeats a card.
export interface DiscoverFilters { species: string; gender: string; look: string; km: number }
export const NO_FILTERS: DiscoverFilters = { species: '', gender: '', look: '', km: 0 };
export function resetDiscover(_myPetId: string) { /* kept for older callers */ }

export async function discoverPets(uid: string, myPetId: string, want = 12, f: DiscoverFilters = NO_FILTERS, exclude: string[] = []) {
  const rows: Row[] = ok(await supabase.rpc('discover_pets2', {
    my_pet: myPetId, exclude, lim: want,
    want_species: f.species || null, want_gender: f.gender || null, want_look: f.look || null, max_km: f.km || null,
  })) ?? [];
  return rows.map(toPet).filter((p) => p.ownerId !== uid);
}

/** Refresh: pets my pet passed on come back (likes and matches stay). Returns how many came back. */
export async function bringBackPassed(myPetId: string): Promise<number> {
  return Number(ok(await supabase.rpc('reset_passes', { my_pet: myPetId })) ?? 0);
}

/** Distance in km between two approximate places, or null if one is missing. */
export function kmBetween(a: { lat: number | null; lng: number | null } | null | undefined, b: { lat: number | null; lng: number | null } | null | undefined) {
  if (!a || !b || a.lat == null || a.lng == null || b.lat == null || b.lng == null) return null;
  const R = (d: number) => (d * Math.PI) / 180;
  const h = Math.sin(R(b.lat - a.lat) / 2) ** 2 + Math.cos(R(a.lat)) * Math.cos(R(b.lat)) * Math.sin(R(b.lng - a.lng) / 2) ** 2;
  return 6371 * 2 * Math.asin(Math.sqrt(h));
}
export const kmText = (km: number | null) => (km == null ? '' : km < 1 ? '< 1 km' : `${Math.round(km)} km`);

// ---------- swipes & matches ----------
const pairId = (a: string, b: string) => (a < b ? `${a}_${b}` : `${b}_${a}`);

/** Records a like/pass. Returns the match id when both pets liked each other (the database makes the match). */
export async function swipe(uid: string, mine: Pet, target: Pet, liked: boolean): Promise<string | null> {
  ok(await supabase.from('swipes').upsert({
    swiper_pet: mine.id, target_pet: target.id, swiper_owner: uid, target_owner: target.ownerId, liked, at: now(),
  }, { onConflict: 'swiper_pet,target_pet' }));
  if (!liked) return null;
  const id = pairId(mine.id, target.id);
  const m = ok(await supabase.from('matches').select('id').eq('id', id).maybeSingle());
  return m ? id : null;
}

/** How many pets liked my pet (everyone can see the number). */
export async function likedYouCount(myPetId: string): Promise<number> {
  return Number(ok(await supabase.rpc('liked_you_count', { my_pet: myPetId })) ?? 0);
}

/** Pets that liked my pet and that my pet hasn't answered yet (Gold and Premium only; others get []). */
export async function likedYou(_uid: string, myPetId: string) {
  const rows: Row[] = ok(await supabase.rpc('liked_you', { my_pet: myPetId })) ?? [];
  return rows.map(toPet);
}

const toMatch = (r: Row): Match => ({
  id: r.id, petIds: r.pet_ids, ownerIds: r.owner_ids, createdAt: Number(r.created_at),
  lastText: r.last_text, lastAt: Number(r.last_at), lastSender: r.last_sender, readAt: r.read_at ?? {},
  status: r.status ?? undefined, expiresAt: r.expires_at == null ? null : Number(r.expires_at), extended: !!r.extended,
});
/** A match nobody wrote in within 24 hours (or the extra 24 hours) has expired. */
export const isExpired = (m: Match) => !m.lastSender && m.expiresAt != null && m.expiresAt <= now();

/** Live list of my open matches, newest chat first. Returns a function that stops listening. */
export function watchMatches(uid: string, cb: (m: Match[]) => void, onError?: (e: unknown) => void) {
  let alive = true;
  const load = async () => {
    try {
      const rows: Row[] = ok(await supabase.from('matches').select('*').contains('owner_ids', [uid])
        .is('status', null).order('last_at', { ascending: false })) ?? [];
      if (alive) cb(rows.map(toMatch).filter((m) => !isExpired(m)));
    } catch (e) { (onError ?? logErr('matches'))(e); }
  };
  load();
  const ch = supabase.channel(`matches-${uid}-${now()}`)
    .on('postgres_changes', { event: '*', schema: 'public', table: 'matches' }, load)
    .subscribe();
  return () => { alive = false; supabase.removeChannel(ch); };
}

export const markRead = async (matchId: string, _uid: string) => {
  ok(await supabase.rpc('mark_read', { match: matchId }));
};

export const isUnread = (m: Match, uid: string) =>
  !!m.lastSender && m.lastSender !== uid && (m.readAt?.[uid] ?? 0) < m.lastAt;

/** Gold/Premium: give a match 24 more hours (once). */
export const extendMatch = async (matchId: string) => { ok(await supabase.rpc('extend_match', { match: matchId })); };

// ---------- plans (DEMO payments: nothing is charged) ----------
export interface Plan { id: 'm1' | 'm3' | 'p1' | 'p3'; tier: 'gold' | 'premium'; label: string; price: number; days: number; save?: string }
export const PLANS: Plan[] = [
  { id: 'm1', tier: 'gold', label: '1 month', price: 129, days: 30 },
  { id: 'm3', tier: 'gold', label: '3 months', price: 299, days: 90, save: 'Save 23%' },
  { id: 'p1', tier: 'premium', label: '1 month', price: 249, days: 30 },
  { id: 'p3', tier: 'premium', label: '3 months', price: 599, days: 90, save: 'Save 20%' },
];
export const PAY_METHODS = ['Card (demo)', 'Mobile wallet (demo)', 'Fawry (demo)'] as const;
const toPayment = (r: Row): Payment => ({ id: r.id, title: r.title, method: r.method, total: Number(r.total), status: r.status, at: Number(r.at) });
export async function demoPurchase(planId: Plan['id'], method: (typeof PAY_METHODS)[number]): Promise<Payment> {
  return toPayment(ok(await supabase.rpc('demo_purchase', { plan: planId, method })));
}
export async function myPayments(): Promise<Payment[]> {
  const rows: Row[] = ok(await supabase.from('payments').select('*').order('at', { ascending: false })) ?? [];
  return rows.map(toPayment);
}
export const isGold = (p: UserDoc | null) => !!p && p.tier !== 'silver';

// ---------- business listings (Egypt only; 2 months free, then Basic / Pro, DEMO payment) ----------
export const BIZ_TYPES = ['Pet shop / market', 'Vet clinic', 'Grooming', 'Training', 'Boarding', 'Walking', 'Pet food and supplies', 'Other'] as const;
export interface Business {
  id: string; ownerId: string; name: string; type: (typeof BIZ_TYPES)[number]; area: string; address: string; phone: string;
  link: string | null; hours: string | null; priceFrom: number | null; about: string; lat: number | null; lng: number | null;
  plan: 'trial' | 'basic' | 'pro'; freeUntil: number; paidUntil: number | null; verified: boolean; createdAt: number;
}
export type BusinessInput = Pick<Business, 'name' | 'type' | 'area' | 'address' | 'phone' | 'link' | 'hours' | 'priceFrom' | 'about' | 'lat' | 'lng'>;
const toBiz = (r: Row): Business => ({
  id: r.id, ownerId: r.owner_id, name: r.name, type: r.type, area: r.area, address: r.address, phone: r.phone, link: r.link,
  hours: r.hours, priceFrom: r.price_from, about: r.about, lat: r.lat, lng: r.lng, plan: r.plan, freeUntil: Number(r.free_until),
  paidUntil: r.paid_until == null ? null : Number(r.paid_until), verified: !!r.verified, createdAt: Number(r.created_at),
});
const fromBiz = (b: BusinessInput): Row => ({
  name: b.name, type: b.type, area: b.area, address: b.address, phone: b.phone, link: b.link || null, hours: b.hours || null,
  price_from: b.priceFrom ?? null, about: b.about, lat: b.lat, lng: b.lng,
});
/** The listing is shown to owners until this time (free period or paid plan). */
export const bizLiveUntil = (b: Business) => Math.max(b.freeUntil, b.paidUntil ?? 0);
export async function myBusiness(uid: string): Promise<Business | null> {
  const r = ok(await supabase.from('businesses').select('*').eq('owner_id', uid).maybeSingle());
  return r ? toBiz(r) : null;
}
export async function saveBusiness(uid: string, b: BusinessInput, id?: string) {
  if (id) ok(await supabase.from('businesses').update(fromBiz(b)).eq('id', id).eq('owner_id', uid));
  else ok(await supabase.from('businesses').insert(fromBiz(b)));
}
export const deleteBusiness = async (id: string) => { ok(await supabase.from('businesses').delete().eq('id', id)); };
/** Live listings (the server hides ones whose free period / plan has ended). */
export async function listBusinesses(): Promise<Business[]> {
  const rows: Row[] = ok(await supabase.from('businesses').select('*').order('verified', { ascending: false }).order('created_at', { ascending: false }).limit(100)) ?? [];
  return rows.map(toBiz).filter((b) => bizLiveUntil(b) > now());
}
export async function getBusiness(id: string): Promise<Business | null> {
  const r = ok(await supabase.from('businesses').select('*').eq('id', id).maybeSingle());
  return r ? toBiz(r) : null;
}
export const BIZ_PLANS = [
  { id: 'basic', label: 'Basic', price: 299, perks: ['Listed in Explore', 'Call, WhatsApp and directions buttons'] },
  { id: 'pro', label: 'Pro', price: 599, perks: ['Everything in Basic', 'Shown first in your area', 'Verified badge after checking papers'] },
] as const;
export async function businessDemoPurchase(plan: 'basic' | 'pro', method: (typeof PAY_METHODS)[number]): Promise<Payment> {
  return toPayment(ok(await supabase.rpc('business_demo_purchase', { plan, method })));
}
/** Google Maps: exact pin if we have one, else search the address. */
export const mapsUrl = (b: Pick<Business, 'lat' | 'lng' | 'address' | 'area'>) =>
  `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(b.lat != null ? `${b.lat},${b.lng}` : `${b.address}, ${b.area}, Egypt`)}`;

// ---------- messages ----------
const toMsg = (r: Row): Message => ({ id: r.id, senderId: r.sender_id, text: r.text, image: safePhoto(r.image), at: Number(r.at) });

/** Live chat: the newest messages, returned oldest → newest. */
export function watchMessages(matchId: string, cb: (m: Message[]) => void, newest = 100) {
  let alive = true;
  let list: Message[] = [];
  const load = async () => {
    try {
      const rows: Row[] = ok(await supabase.from('messages').select('*').eq('match_id', matchId)
        .order('at', { ascending: false }).limit(newest)) ?? [];
      list = rows.map(toMsg).reverse();
      if (alive) cb(list);
    } catch (e) { logErr('messages')(e); }
  };
  load();
  const ch = supabase.channel(`chat-${matchId}-${now()}`)
    .on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'messages', filter: `match_id=eq.${matchId}` },
      (p) => {
        const m = toMsg(p.new as Row);
        if (!list.some((x) => x.id === m.id)) { list = [...list, m].slice(-newest); if (alive) cb(list); }
      })
    .subscribe();
  return () => { alive = false; supabase.removeChannel(ch); };
}

/** The database updates the chat summary (last message, read time) in the same step. */
export async function sendMessage(matchId: string, uid: string, msg: { text?: string; image?: string }) {
  ok(await supabase.from('messages').insert({
    match_id: matchId, sender_id: uid, text: msg.text ?? null, image: msg.image ?? null, at: now(),
  }));
}

export const unmatch = async (matchId: string) => { ok(await supabase.rpc('close_match', { match: matchId })); };

export const report = async (reporterId: string, petId: string, reason: string) => {
  ok(await supabase.from('reports').insert({ reporter_id: reporterId, pet_id: petId, reason }));
};

/** Report from a chat also closes the match, so the reported person can't keep messaging. */
export async function blockMatch(reporterId: string, matchId: string, petId: string, reason: string) {
  ok(await supabase.from('reports').insert({ reporter_id: reporterId, pet_id: petId, match_id: matchId, reason }));
  await unmatch(matchId);
}

// ---------- bookings ----------
export const createBooking = async (b: Omit<Booking, 'id' | 'at' | 'status'>): Promise<string> => {
  const r = ok(await supabase.from('bookings').insert({
    owner_id: b.ownerId, provider_id: b.providerId, provider_name: b.providerName, category: b.category,
    pet_id: b.petId, pet_name: b.petName, day: b.day, time: b.time, location: b.location, price: b.price,
    starts_at: b.startsAt,
  }).select('id').single());
  return (r as Row).id as string;
};
export const cancelBooking = async (id: string) => { ok(await supabase.from('bookings').update({ status: 'cancelled' }).eq('id', id)); };
export async function myBookings(uid: string): Promise<Booking[]> {
  const rows: Row[] = ok(await supabase.from('bookings').select('*').eq('owner_id', uid).order('at', { ascending: false })) ?? [];
  return rows.map((r) => ({
    id: r.id, ownerId: r.owner_id, providerId: r.provider_id, providerName: r.provider_name, category: r.category,
    petId: r.pet_id, petName: r.pet_name, day: r.day, time: r.time, location: r.location, price: Number(r.price), at: Number(r.at),
    startsAt: r.starts_at == null ? null : Number(r.starts_at), status: r.status === 'cancelled' ? 'cancelled' : 'booked',
  }));
}

// ---------- community ----------
export const toPost = (r: Row): Post => ({
  id: r.id, ownerId: r.owner_id, ownerName: r.owner_name, petId: r.pet_id, petName: r.pet_name,
  text: r.text, photo: safePhoto(r.photo), likes: r.likes ?? [], at: Number(r.at), commentCount: Number(r.comment_count ?? 0),
  kind: (r.kind ?? 'moment') as PostKind, details: r.details ?? '', edited: !!r.edited, resolved: !!r.resolved,
  petSpecies: r.pet_species ?? '', lat: r.lat == null ? null : Number(r.lat), lng: r.lng == null ? null : Number(r.lng),
  contestWeek: r.contest_week == null ? null : Number(r.contest_week),
});
export async function getPost(id: string): Promise<Post | null> {
  const r = ok(await supabase.from('posts').select('*').eq('id', id).maybeSingle());
  return r ? toPost(r) : null;
}
export function watchPosts(cb: (p: Post[]) => void) {
  let alive = true;
  const load = async () => {
    try {
      const rows: Row[] = ok(await supabase.from('posts').select('*').order('at', { ascending: false }).limit(80)) ?? [];
      if (alive) cb(rows.map(toPost));
    } catch (e) { logErr('posts')(e); }
  };
  load();
  const ch = supabase.channel(`posts-${now()}`)
    .on('postgres_changes', { event: '*', schema: 'public', table: 'posts' }, load)
    .subscribe();
  return () => { alive = false; supabase.removeChannel(ch); };
}
export const createPost = async (p: Pick<Post, 'ownerId' | 'ownerName' | 'petId' | 'petName' | 'text' | 'photo'> & { kind?: PostKind; details?: string }) => {
  ok(await supabase.from('posts').insert({
    owner_id: p.ownerId, owner_name: p.ownerName, pet_id: p.petId, pet_name: p.petName, text: p.text, photo: p.photo,
    kind: p.kind ?? 'moment', details: p.details ?? '',
  }));
};
/** Owners can change the words (marked "Edited") or mark a lost pet found / a request done. */
export const editPost = async (id: string, text: string, details?: string) => {
  ok(await supabase.from('posts').update(details == null ? { text } : { text, details }).eq('id', id));
};
export const setPostResolved = async (id: string, resolved: boolean) => { ok(await supabase.from('posts').update({ resolved }).eq('id', id)); };
export async function postLikers(id: string): Promise<string[]> {
  const rows: Row[] = ok(await supabase.rpc('post_likers', { post: id })) ?? [];
  return rows.map((r) => r.name);
}
export async function contestWinners(): Promise<{ week: number; petId: string; postId: string; likes: number }[]> {
  const rows: Row[] = ok(await supabase.rpc('contest_winners')) ?? [];
  return rows.map((r) => ({ week: Number(r.week), petId: r.pet_id, postId: r.post_id, likes: Number(r.likes) }));
}
export const toggleLike = async (postId: string, _uid: string, liked: boolean) => {
  ok(await supabase.rpc('toggle_like', { post: postId, liked }));
};
export const deletePost = async (postId: string) => { ok(await supabase.from('posts').delete().eq('id', postId)); };

// ---------- comments ----------
const toComment = (r: Row): Comment => ({ id: r.id, postId: r.post_id, ownerId: r.owner_id, ownerName: r.owner_name, text: r.text, at: Number(r.at),
  parentId: r.parent_id ?? null, likes: r.likes ?? [], edited: !!r.edited, isVet: !!r.is_vet });
/** Live comments of one post, oldest first. */
export function watchComments(postId: string, cb: (c: Comment[]) => void) {
  let alive = true;
  const load = async () => {
    try {
      const rows: Row[] = ok(await supabase.from('post_comments').select('*').eq('post_id', postId).order('at').limit(200)) ?? [];
      if (alive) cb(rows.map(toComment));
    } catch (e) { logErr('comments')(e); }
  };
  load();
  const ch = supabase.channel(`comments-${postId}-${now()}`)
    .on('postgres_changes', { event: '*', schema: 'public', table: 'post_comments', filter: `post_id=eq.${postId}` }, load)
    .subscribe();
  return () => { alive = false; supabase.removeChannel(ch); };
}
/** The server fills in my name and the time. */
export const addComment = async (postId: string, text: string, parentId?: string | null) => {
  ok(await supabase.from('post_comments').insert({ post_id: postId, text: text.trim(), parent_id: parentId ?? null }));
};
export const deleteComment = async (id: string) => { ok(await supabase.from('post_comments').delete().eq('id', id)); };
export const editComment = async (id: string, text: string) => { ok(await supabase.from('post_comments').update({ text: text.trim() }).eq('id', id)); };
export const toggleCommentLike = async (id: string, liked: boolean) => { ok(await supabase.rpc('toggle_comment_like', { comment: id, liked })); };

// ---------- places: who's going today ----------
export async function placeGoing(placeId: string): Promise<{ slot: string; species: string; n: number }[]> {
  const rows: Row[] = ok(await supabase.rpc('place_going', { place: placeId })) ?? [];
  return rows.map((r) => ({ slot: r.slot, species: r.species, n: Number(r.n) }));
}
export async function myCheckIn(placeId: string): Promise<{ id: string; slot: string } | null> {
  const today = new Date(Date.now() + 2 * 3600_000).toISOString().slice(0, 10);
  const r = ok(await supabase.from('place_checkins').select('id, slot, day').eq('place_id', placeId).eq('day', today).maybeSingle());
  return r ? { id: r.id, slot: r.slot } : null;
}
export const checkIn = async (placeId: string, slot: string, species: string) => {
  ok(await supabase.from('place_checkins').insert({ place_id: placeId, slot, species }));
};
export const cancelCheckIn = async (id: string) => { ok(await supabase.from('place_checkins').delete().eq('id', id)); };

// ---------- reviews with photos ----------
export type Review = { id: string; ownerId: string; ownerName: string; rating: number; text: string; photo: string | null; booked: boolean; at: number };
export async function reviews(targetId: string): Promise<Review[]> {
  const rows: Row[] = ok(await supabase.from('reviews').select('*').eq('target_id', targetId).order('at', { ascending: false }).limit(50)) ?? [];
  return rows.map((r) => ({ id: r.id, ownerId: r.owner_id, ownerName: r.owner_name, rating: Number(r.rating), text: r.text, photo: safePhoto(r.photo), booked: !!r.booked, at: Number(r.at) }));
}
export const addReview = async (targetId: string, rating: number, text: string, photo: string | null) => {
  ok(await supabase.from('reviews').insert({ target_id: targetId, rating, text: text.trim(), photo }));
};
/** Average stars and count per place, from real PawMatch reviews only. */
export async function reviewSummary(ids: string[]): Promise<Record<string, [number, number]>> {
  const rows: Row[] = ok(await supabase.from('reviews').select('target_id, rating').in('target_id', ids).limit(1000)) ?? [];
  const out: Record<string, [number, number]> = {};
  rows.forEach((r) => { const c = out[r.target_id] ?? [0, 0]; out[r.target_id] = [c[0] + Number(r.rating), c[1] + 1]; });
  for (const k in out) out[k] = [out[k][0] / out[k][1], out[k][1]];
  return out;
}
export const deleteReview = async (id: string) => { ok(await supabase.from('reviews').delete().eq('id', id)); };

// ---------- account deletion (required by Google Play) ----------
/**
 * Closes my chats, then deletes my login; my profile, pets, swipes, posts and bookings are
 * deleted with it by the database. Messages already sent inside other people's chats stay
 * (say this in the privacy policy).
 */
export async function deleteMyAccount(_uid: string) {
  ok(await supabase.rpc('delete_my_account'));
  await AsyncStorage.clear();
  petCache.clear();
  await supabase.auth.signOut({ scope: 'local' }).catch(() => {});
}
