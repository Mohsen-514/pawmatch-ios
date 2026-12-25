import { useRouter } from 'expo-router';
import React from 'react';
import { Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { t, useLang } from '../src/i18n';
import { LangSwitch } from '../src/LangSwitch';
import { C } from '../src/theme';
import { Btn, Logo, PetPic } from '../src/ui';

const HERO = { t: 'dog' as const, coat: '#E9B65C', dark: '#C98A34', muz: '#F6D9A2', bg: '#7FC8F8', bg2: '#FFD36B', acc: '#E5484D', ear: 'down' as const, tongue: 1 };

export default function Welcome() {
  const router = useRouter();
  const { lang } = useLang(); // re-draw when the language changes
  console.log('[lang] welcome render', lang, t('Create account'));
  return (
    <SafeAreaView key={lang} style={{ flex: 1, backgroundColor: C.hy }}>
      <View style={{ flex: 1, padding: 24 }}>
        <View style={{ marginTop: 12 }}><Logo dark /></View>
        <View style={{ flex: 1, alignItems: 'center', justifyContent: 'center', overflow: 'hidden' }}>
          <PetPic art={HERO} style={{ width: 180, height: 228, borderRadius: 100, borderWidth: 6, borderColor: '#fff' }} />
        </View>
        <Text style={{ fontSize: 40, fontWeight: '800', color: C.ink, letterSpacing: -1, lineHeight: 48 }}>{t("Find your pet's people.")}</Text>
        <Text style={{ fontSize: 17, color: C.ink, marginTop: 10, marginBottom: 24 }}>{t('Playdates, friends and perfect matches, plus trusted care nearby.')}</Text>
        <Btn title={t('Create account')} onPress={() => router.push({ pathname: '/auth', params: { mode: 'up' } })} />
        <Btn title={t('I already have an account')} kind="ghost" style={{ marginTop: 6 }} onPress={() => router.push({ pathname: '/auth', params: { mode: 'in' } })} />
        <View style={{ alignItems: 'center', marginTop: 8 }}><LangSwitch /></View>
      </View>
    </SafeAreaView>
  );
}
