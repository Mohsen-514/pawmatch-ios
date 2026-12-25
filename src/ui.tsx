import { Ionicons } from '@expo/vector-icons';
import React from 'react';
import {
  ActivityIndicator, Image, KeyboardAvoidingView, Modal, Platform, Pressable, ScrollView, StyleSheet, Text, TextInput,
  TextInputProps, View, ViewStyle, StyleProp,
} from 'react-native';
import { SvgXml } from 'react-native-svg';
import { petArt } from './art';
import { dirStyle, isRtl } from './i18n';
import { C, T } from './theme';
import type { ArtSpec } from './types';

export type IconName = keyof typeof Ionicons.glyphMap;

// ---------- Button ----------
export function Btn({ title, onPress, kind = 'ink', loading, disabled, style, icon, testID }: {
  title: string; onPress?: () => void; kind?: 'ink' | 'yellow' | 'outline' | 'ghost'; loading?: boolean;
  disabled?: boolean; style?: StyleProp<ViewStyle>; icon?: IconName; testID?: string;
}) {
  const bg = { ink: C.ink, yellow: C.hy, outline: 'transparent', ghost: 'transparent' }[kind];
  const fg = kind === 'ink' ? C.white : C.ink;
  return (
    <Pressable
      onPress={onPress} disabled={disabled || loading} testID={testID} accessibilityRole="button"
      style={({ pressed }) => [s.btn, { backgroundColor: bg, opacity: disabled ? 0.35 : 1, transform: [{ scale: pressed ? 0.97 : 1 }] },
        kind === 'outline' && { borderWidth: 1.5, borderColor: C.line }, style]}
    >
      {loading ? <ActivityIndicator color={fg} /> : (
        <View style={s.row}>
          {icon && <Ionicons name={icon} size={18} color={fg} style={{ marginRight: 8 }} />}
          <Text style={[s.btnText, { color: fg }]}>{title}</Text>
        </View>
      )}
    </Pressable>
  );
}

// ---------- Chip ----------
export function Chip({ label, on, onPress, icon, soft, style, testID }: {
  label: string; on?: boolean; onPress?: () => void; icon?: IconName; soft?: boolean; style?: StyleProp<ViewStyle>; testID?: string;
}) {
  return (
    <Pressable onPress={onPress} disabled={!onPress} testID={testID}
      style={[s.chip, soft && { backgroundColor: C.soft, borderColor: C.soft }, on && { backgroundColor: C.ink, borderColor: C.ink }, style]}>
      {icon && <Ionicons name={icon} size={15} color={on ? C.white : C.ink} style={{ marginRight: 6 }} />}
      <Text style={[s.chipText, on && { color: C.white }]}>{label}</Text>
    </Pressable>
  );
}

// ---------- Pet picture: real photo or illustrated portrait ----------
export function PetPic({ photo, art, v = 0, style }: { photo?: string | null; art?: ArtSpec; v?: number; style?: StyleProp<ViewStyle> }) {
  return (
    <View style={[{ overflow: 'hidden', backgroundColor: C.soft }, style]}>
      {photo ? <Image source={{ uri: photo }} style={StyleSheet.absoluteFill} resizeMode="cover" />
        : art ? <SvgXml xml={petArt(art, v)} width="100%" height="100%" /> : null}
    </View>
  );
}
export function Avatar({ photo, art, size = 48, ring }: { photo?: string | null; art?: ArtSpec; size?: number; ring?: boolean }) {
  return (
    <View style={ring ? { padding: 3, borderRadius: size, borderWidth: 3, borderColor: C.hy } : undefined}>
      <PetPic photo={photo} art={art} style={{ width: size, height: size, borderRadius: size / 2 }} />
    </View>
  );
}

// ---------- Text input ----------
export function Field({ big, style, ...p }: TextInputProps & { big?: boolean }) {
  return <TextInput placeholderTextColor={C.mut} {...p} style={[big ? s.bigInput : s.input, style]} />;
}

// ---------- Top bar ----------
export function TopBar({ title, left, right }: { title?: string; left?: React.ReactNode; right?: React.ReactNode }) {
  return (
    <View style={s.bar}>
      <View style={{ width: 44 }}>{left}</View>
      {title ? <Text style={T.h2}>{title}</Text> : <Logo />}
      <View style={{ width: 44, alignItems: 'flex-end' }}>{right}</View>
    </View>
  );
}
export function Logo({ dark }: { dark?: boolean }) {
  return (
    <View style={s.row}>
      <View style={[s.mark, dark && { backgroundColor: C.ink }]}><Ionicons name="paw" size={17} color={dark ? C.hy : C.ink} /></View>
      <Text style={{ fontSize: 21, fontWeight: '800', color: C.ink, letterSpacing: -0.4 }}>PawMatch</Text>
    </View>
  );
}
export function IconBtn({ name, onPress, dot, size = 24, bg }: { name: IconName; onPress?: () => void; dot?: boolean; size?: number; bg?: string }) {
  return (
    <Pressable onPress={onPress} hitSlop={8} style={[s.iconBtn, bg ? { backgroundColor: bg } : null]}>
      {/* In right-to-left screens, arrows point the other way (back arrow points right). */}
      <Ionicons name={name} size={size} color={C.ink} style={isRtl() && /^(chevron-back|chevron-forward|arrow-back|arrow-forward|send)/.test(name) ? { transform: [{ scaleX: -1 }] } : undefined} />
      {dot && <View style={s.dot} />}
    </Pressable>
  );
}

// ---------- Empty state ----------
export function Empty({ icon, title, text, children }: { icon: IconName; title: string; text?: string; children?: React.ReactNode }) {
  return (
    <View style={s.empty}>
      <View style={s.emptyIll}><Ionicons name={icon} size={52} color={C.ink} /></View>
      <Text style={[T.h2, { textAlign: 'center' }]}>{title}</Text>
      {text && <Text style={[T.mut, { textAlign: 'center', marginTop: 8, fontSize: 15 }]}>{text}</Text>}
      {children && <View style={{ marginTop: 18, alignSelf: 'stretch', alignItems: 'center' }}>{children}</View>}
    </View>
  );
}

// ---------- Bottom sheet ----------
export function Sheet({ visible, onClose, children, tall }: { visible: boolean; onClose: () => void; children: React.ReactNode; tall?: boolean }) {
  return (
    // FIX (Android): the sheet only moved up for the keyboard on iPhone, so on Android the keyboard
    // covered the fields (e.g. Profile → My details). Now it lifts on both, and the content scrolls.
    <Modal visible={visible} transparent animationType="slide" onRequestClose={onClose} statusBarTranslucent>
      <KeyboardAvoidingView behavior="padding" style={[{ flex: 1 }, dirStyle()]}>
        <Pressable style={s.backdrop} onPress={onClose} />
        <View style={[s.sheet, tall && { height: '92%' }]}>
          <View style={s.grab} />
          <ScrollView keyboardShouldPersistTaps="handled" keyboardDismissMode="on-drag" contentContainerStyle={{ paddingBottom: 30 }}>{children}</ScrollView>
        </View>
      </KeyboardAvoidingView>
    </Modal>
  );
}

export const s = StyleSheet.create({
  row: { flexDirection: 'row', alignItems: 'center' },
  wrap: { flexDirection: 'row', flexWrap: 'wrap' },
  btn: { height: 54, borderRadius: 999, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 24 },
  btnText: { fontSize: 16, fontWeight: '700' },
  chip: {
    flexDirection: 'row', alignItems: 'center', borderWidth: 1.5, borderColor: C.line, backgroundColor: C.card,
    borderRadius: 999, paddingHorizontal: 15, paddingVertical: 9, marginRight: 8, marginBottom: 8,
  },
  chipText: { fontSize: 14, fontWeight: '600', color: C.ink },
  input: { borderWidth: 1.5, borderColor: C.line, borderRadius: 16, paddingHorizontal: 15, paddingVertical: 13, fontSize: 16, color: C.ink },
  bigInput: { borderBottomWidth: 2, borderColor: C.line, paddingVertical: 12, fontSize: 22, fontWeight: '700', color: C.ink },
  bar: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', height: 52, paddingHorizontal: 8 },
  mark: { width: 30, height: 30, borderRadius: 15, backgroundColor: C.hy, alignItems: 'center', justifyContent: 'center', marginRight: 7 },
  iconBtn: { width: 44, height: 44, borderRadius: 22, alignItems: 'center', justifyContent: 'center' },
  dot: { position: 'absolute', top: 8, right: 8, width: 10, height: 10, borderRadius: 5, backgroundColor: C.hy, borderWidth: 2, borderColor: C.bg },
  empty: { flex: 1, alignItems: 'center', justifyContent: 'center', padding: 30 },
  emptyIll: { width: 120, height: 120, borderRadius: 60, backgroundColor: C.hyS, alignItems: 'center', justifyContent: 'center', marginBottom: 18 },
  backdrop: { flex: 1, backgroundColor: 'rgba(0,0,0,0.45)' },
  sheet: { backgroundColor: C.bg, borderTopLeftRadius: 28, borderTopRightRadius: 28, paddingHorizontal: 20, paddingTop: 12, maxHeight: '92%' },
  grab: { width: 40, height: 5, borderRadius: 3, backgroundColor: C.line, alignSelf: 'center', marginBottom: 16 },
});
