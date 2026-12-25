// Input checks shared by sign-up and the pet profile. They stop empty, fake or spam answers
// ("aaaa", "123", "asdf", links, phone numbers). The database checks the most important ones again.
import { t } from './i18n';
import type { Species } from './types';

export interface PwRule { key: string; label: string; ok: boolean }
/** Password rules shown under the box; each turns green when met. */
export function passwordRules(pw: string): PwRule[] {
  return [
    { key: 'len', label: 'At least 8 characters', ok: pw.length >= 8 },
    { key: 'num', label: 'At least one number', ok: /\d/.test(pw) },
    { key: 'cap', label: 'At least one capital letter (A–Z)', ok: /[A-Z]/.test(pw) },
    { key: 'space', label: 'No spaces', ok: pw.length > 0 && !/\s/.test(pw) },
  ];
}
export const passwordOk = (pw: string) => passwordRules(pw).every((r) => r.ok);

const LETTER = /\p{L}/u;
const MASH = ['asdf', 'qwer', 'zxcv', 'hjkl', 'test', 'xxx', 'lorem', 'aaa', 'abc', 'abcd', 'qwerty', 'asdfgh', 'none', 'nothing'];

/**
 * Returns null when the text looks like a real answer, otherwise a short reason.
 * min: minimum letters. Arabic, French and English letters all count.
 */
export function realText(v: string | undefined | null, min = 2, max = 300): string | null {
  const txt = (v ?? '').trim();
  if (!txt) return t('Required');
  const letters = [...txt].filter((c) => LETTER.test(c)).length;
  if (letters < min) return min <= 2 ? t('Use letters, not only numbers or symbols') : t('Write at least {n} letters', { n: min });
  if (txt.length > max) return t('Keep it under {n} characters', { n: max });
  if (/(.)\1{3,}/u.test(txt)) return t('That looks like a typo');
  if (/https?:|www\.|\.com\b/i.test(txt)) return t('Links are not allowed here');
  if (/\d{7,}/.test(txt.replace(/[\s-]/g, ''))) return t('Phone numbers are not allowed here');
  const low = txt.toLowerCase().replace(/\s/g, '');
  // only answers that are nothing but keyboard mash ("asdf", "qwerqwer", "test"), not real words that contain them ("Tester")
  if (MASH.some((m) => low === m || (low.length >= m.length * 2 && low === m.repeat(low.length / m.length)))) return t('Please write a real answer');
  if (letters >= 4 && new Set([...low].filter((c) => LETTER.test(c))).size <= 2) return t('Please write a real answer');
  return null;
}

/** Names: letters (any language), spaces, - and ' only. */
export function realName(v: string | undefined | null, max = 30): string | null {
  const txt = (v ?? '').trim();
  const r = realText(txt, 2, max);
  if (r) return r;
  if (!/^[\p{L}\p{M}][\p{L}\p{M}\s'’.-]*$/u.test(txt)) return t('Use letters only');
  return null;
}

/** Sensible weight ranges in kg. Outside them the number is almost certainly a mistake. */
export const WEIGHT_RANGE: Record<Species, [number, number]> = {
  Dog: [0.5, 100], Cat: [0.5, 15], Rabbit: [0.3, 10], Bird: [0.01, 3], Hamster: [0.02, 0.3],
  Turtle: [0.01, 300], Fish: [0.001, 30], Horse: [50, 1200], Other: [0.01, 1500],
};
export function parseWeight(v: string): number | null {
  const n = Number(v.replace(',', '.').replace(/[^\d.]/g, ''));
  return Number.isFinite(n) && n > 0 ? n : null;
}
export function weightError(species: Species | undefined, v: string): string | null {
  const n = parseWeight(v);
  if (n == null) return t('Enter the weight in kg, for example 4.5');
  if (!species) return null;
  const [lo, hi] = WEIGHT_RANGE[species];
  if (n < lo || n > hi) return t('This weight looks wrong. A {animal} usually weighs {lo}–{hi} kg.', { animal: t(species === 'Other' ? 'pet' : species.toLowerCase()), lo, hi });
  return null;
}
/** Size label kept for older app versions and the card. */
export function sizeFromWeight(species: Species, kg: number): 'Small' | 'Medium' | 'Large' {
  if (species === 'Dog') return kg < 10 ? 'Small' : kg < 25 ? 'Medium' : 'Large';
  if (species === 'Horse') return kg < 300 ? 'Small' : kg < 550 ? 'Medium' : 'Large';
  const [lo, hi] = WEIGHT_RANGE[species];
  const third = (hi - lo) / 3;
  return kg < lo + third ? 'Small' : kg < lo + 2 * third ? 'Medium' : 'Large';
}
export const weightText = (kg: number | null) => (kg == null ? '' : kg < 1 ? `${Math.round(kg * 1000)} g` : `${Math.round(kg * 10) / 10} kg`);
