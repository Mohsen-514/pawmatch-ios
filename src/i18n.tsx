import AsyncStorage from '@react-native-async-storage/async-storage';
import React, { createContext, useContext, useEffect, useState } from 'react';
import { I18nManager, View } from 'react-native';
import { AR } from './ar';

// App language: English or Arabic. Every text on screen goes through t('English text').
// Arabic comes from src/ar.ts; a text missing there is shown in English (never blank).
export type Lang = 'en' | 'ar';
const KEY = 'pawmatch.lang';
let current: Lang = 'en';

/** Translate. Placeholders like {name} are filled from vars. */
export function t(en: string, vars?: Record<string, string | number | null | undefined>): string {
  let out = current === 'ar' ? AR[en] ?? en : en;
  if (vars) for (const [k, v] of Object.entries(vars)) out = out.split(`{${k}}`).join(v == null ? '' : String(v));
  return out;
}
export const lang = () => current;
export const isAr = () => current === 'ar';
/** Right-to-left layout is on for Arabic. Used for arrows and the side of send buttons. */
export const isRtl = () => current === 'ar';
/** Wrap a screen (or a pop-up sheet) so it lays out right to left in Arabic. */
export const dirStyle = () => ({ direction: (current === 'ar' ? 'rtl' : 'ltr') as 'rtl' | 'ltr' });

/** Species, tags and other fixed values are stored in English; show them translated. */
export const tv = (value: string | null | undefined) => (value ? t(value) : '');

const Ctx = createContext<{ lang: Lang; setLang: (l: Lang) => Promise<void>; ready: boolean }>({
  lang: 'en', setLang: async () => {}, ready: false,
});
export const useLang = () => useContext(Ctx);

export function LangProvider({ children }: { children: React.ReactNode }) {
  const [state, setState] = useState<Lang>('en');
  const [ready, setReady] = useState(false);
  useEffect(() => {
    // 1.5.2: no app restart needed. The phone's own right-to-left switch (forceRTL) only works after
    // closing the app, so it stays OFF and the app flips its own layout with the "direction" style.
    if (I18nManager.isRTL) { I18nManager.allowRTL(false); I18nManager.forceRTL(false); }
    AsyncStorage.getItem(KEY).then((v) => {
      const l: Lang = v === 'ar' ? 'ar' : 'en';
      current = l; setState(l);
    }).finally(() => setReady(true));
  }, []);
  async function setLang(l: Lang) {
    if (l === current && l === state) return;
    current = l; setState(l); // every screen draws again at once, in the new language and direction
    await AsyncStorage.setItem(KEY, l).catch(() => {});
  }
  if (!ready) return null; // a few milliseconds while the saved language is read
  // key={state}: every screen draws again in the new language; direction flips the layout for Arabic.
  return (
    <Ctx.Provider value={{ lang: state, setLang, ready }}>
      <View key={state} style={[{ flex: 1 }, dirStyle()]}>{children}</View>
    </Ctx.Provider>
  );
}
