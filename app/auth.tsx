import { Ionicons } from '@expo/vector-icons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import React, { useState } from 'react';
import { Alert, KeyboardAvoidingView, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { t } from '../src/i18n';
import { supabase } from '../src/lib/supabase';
import { C, T } from '../src/theme';
import { Btn, Field, IconBtn, s } from '../src/ui';
import { passwordOk, passwordRules } from '../src/validate';

// Supabase error codes -> plain words
const nice = (e: any) => {
  const code: string = e?.code ?? '';
  const msg: string = String(e?.message ?? '');
  if (code === 'email_address_invalid' || code === 'validation_failed') return t('That email address looks wrong.');
  if (code === 'user_already_exists' || code === 'email_exists') return t('This email already has an account. Try signing in.');
  if (code === 'weak_password') return t('This password is too easy to guess. Add more letters and numbers.');
  if (code === 'invalid_credentials') return t('Email or password is incorrect.');
  if (code === 'email_not_confirmed') return t('Please open the link we emailed you first.');
  if (code.startsWith('over_') || /rate limit/i.test(msg)) return t('Too many tries. Wait a minute and try again.');
  if (/network|fetch/i.test(msg)) return t('No internet connection.');
  return t('Something went wrong. Please try again.');
};
const run = async (p: Promise<{ error: any }>) => { const { error } = await p; if (error) throw error; };
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

export default function AuthScreen() {
  const { mode } = useLocalSearchParams<{ mode?: string }>();
  const up = mode === 'up';
  const router = useRouter();
  const [email, setEmail] = useState('');
  const [pw, setPw] = useState('');
  const [show, setShow] = useState(false);
  const [tried, setTried] = useState(false);
  const [busy, setBusy] = useState(false);
  const rules = passwordRules(pw);
  const emailOk = EMAIL.test(email.trim());
  const canGo = emailOk && (up ? passwordOk(pw) : pw.length >= 6);

  async function go() {
    setTried(true);
    if (!canGo) return;
    setBusy(true);
    try {
      if (up) {
        const { data, error } = await supabase.auth.signUp({ email: email.trim(), password: pw });
        if (error) throw error;
        // If the project asks to confirm emails, there is no session yet.
        if (!data.session) Alert.alert(t('Check your email'), t('Open the link we sent you, then sign in.'));
      } else await run(supabase.auth.signInWithPassword({ email: email.trim(), password: pw }));
      // the gate in _layout moves on automatically
    } catch (e: any) {
      Alert.alert(up ? t('Could not create account') : t('Could not sign in'), nice(e));
    } finally { setBusy(false); }
  }

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }}>
      <KeyboardAvoidingView behavior="padding" style={{ flex: 1 }}>
        <ScrollView contentContainerStyle={{ padding: 22 }} keyboardShouldPersistTaps="handled">
          <IconBtn name="chevron-back" onPress={() => router.back()} />
          <Text style={[T.h1, { marginTop: 10 }]}>{up ? t('Create your account') : t('Welcome back')}</Text>
          <Text style={[T.mut, { marginTop: 6, marginBottom: 26, fontSize: 15 }]}>{up ? t('Free, and takes a minute.') : t('Sign in to see your matches.')}</Text>
          <Text style={T.sec}>{t('Email')}</Text>
          <Field big value={email} onChangeText={setEmail} placeholder="you@email.com" autoCapitalize="none" keyboardType="email-address" autoComplete="email" testID="email" />
          {(tried || email.length > 4) && !emailOk && <Text style={st.err}>{t('Enter a full email, like name@gmail.com')}</Text>}
          <Text style={T.sec}>{t('Password')}</Text>
          <View>
            <Field big value={pw} onChangeText={setPw} placeholder={up ? t('Create a password') : t('Your password')} secureTextEntry={!show}
              autoCapitalize="none" autoCorrect={false} autoComplete={up ? 'new-password' : 'password'} style={{ paddingRight: 52 }} testID="password" />
            <Pressable onPress={() => setShow(!show)} hitSlop={10} style={st.eye} accessibilityRole="button" testID="toggle-password"
              accessibilityLabel={show ? t('Hide password') : t('Show password')}>
              <Ionicons name={show ? 'eye-off-outline' : 'eye-outline'} size={24} color={C.ink} />
            </Pressable>
          </View>
          {up && (
            <View style={{ marginTop: 12 }} testID="password-rules">
              {rules.map((r) => {
                const bad = !r.ok && (tried || pw.length > 0);
                return (
                  <View key={r.key} style={[s.row, { marginTop: 4 }]}>
                    <Ionicons name={r.ok ? 'checkmark-circle' : bad ? 'close-circle' : 'ellipse-outline'} size={18}
                      color={r.ok ? C.ok : bad ? C.no : C.mut} />
                    <Text style={{ marginLeft: 8, fontSize: 14, color: r.ok ? C.ok : bad ? C.no : C.mut, fontWeight: r.ok ? '700' : '500' }}>{t(r.label)}</Text>
                  </View>
                );
              })}
            </View>
          )}
          <Btn title={up ? t('Continue') : t('Sign in')} onPress={go} loading={busy} disabled={tried && !canGo} style={{ marginTop: 30 }} />
          {!up && (
            <Pressable style={{ marginTop: 18, alignItems: 'center' }} onPress={async () => {
              if (!emailOk) return Alert.alert(t('Enter your email first'));
              try { await run(supabase.auth.resetPasswordForEmail(email.trim())); Alert.alert(t('Check your email'), t('We sent a link to reset your password.')); }
              catch (e: any) { Alert.alert(t('Could not send'), nice(e)); }
            }}>
              <Text style={{ fontWeight: '700', color: C.ink }}>{t('Forgot password?')}</Text>
            </Pressable>
          )}
          <Text style={[T.mut, { marginTop: 26, textAlign: 'center', fontSize: 13 }]}>{t('By continuing you agree to be kind to every pet and human you meet.')}</Text>
        </ScrollView>
      </KeyboardAvoidingView>
    </SafeAreaView>
  );
}

const st = {
  eye: { position: 'absolute' as const, end: 6, top: 0, bottom: 0, width: 44, alignItems: 'center' as const, justifyContent: 'center' as const },
  err: { color: C.no, fontSize: 13, marginTop: 6 },
};
