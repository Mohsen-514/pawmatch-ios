import React from 'react';
import { View } from 'react-native';
import { useLang } from './i18n';
import { Chip, s } from './ui';

/** English | العربية switch (welcome screen and Profile → Settings). Uses the same Chip buttons as the rest of the app. */
export function LangSwitch() {
  const { lang, setLang } = useLang();
  return (
    <View style={[s.row, { gap: 4 }]} testID="lang-switch">
      <Chip label="English" on={lang === 'en'} testID="lang-en" style={{ marginBottom: 0, marginRight: 0 }}
        onPress={() => { console.log('[lang] tap en'); setLang('en'); }} />
      <Chip label="العربية" on={lang === 'ar'} testID="lang-ar" style={{ marginBottom: 0, marginRight: 0 }}
        onPress={() => { console.log('[lang] tap ar'); setLang('ar'); }} />
    </View>
  );
}
