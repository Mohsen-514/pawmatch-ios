import { lang } from './i18n';

const loc = () => (lang() === 'ar' ? 'ar-EG' : 'en-GB');
export function shortTime(ms: number) {
  const d = new Date(ms), now = new Date();
  if (d.toDateString() === now.toDateString()) return d.toLocaleTimeString(loc(), { hour: 'numeric', minute: '2-digit' });
  const days = Math.floor((now.getTime() - ms) / 864e5);
  if (days < 7) return d.toLocaleDateString(loc(), { weekday: 'short' });
  return d.toLocaleDateString(loc(), { month: 'short', day: 'numeric' });
}
export const clock = (ms: number) => new Date(ms).toLocaleTimeString(loc(), { hour: 'numeric', minute: '2-digit' });
export const dateText = (ms: number) => new Date(ms).toLocaleDateString(loc());
