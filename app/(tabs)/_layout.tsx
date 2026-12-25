import { Ionicons } from '@expo/vector-icons';
import { Tabs } from 'expo-router';
import React from 'react';
import { t } from '../../src/i18n';
import { useSession } from '../../src/Session';
import { C } from '../../src/theme';

type N = keyof typeof Ionicons.glyphMap;
const icon = (off: N, on: N) => ({ focused, color }: { focused: boolean; color: string }) =>
  <Ionicons name={focused ? on : off} size={25} color={color} />;

export default function TabsLayout() {
  const { unread } = useSession();
  return (
    <Tabs screenOptions={{
      headerShown: false,
      tabBarActiveTintColor: C.ink,
      tabBarInactiveTintColor: C.mut,
      tabBarLabelStyle: { fontSize: 11, fontWeight: '700' },
      tabBarStyle: { borderTopColor: C.line, backgroundColor: C.bg },
      tabBarBadgeStyle: { backgroundColor: C.hy, color: C.ink, fontWeight: '800' },
    }}>
      <Tabs.Screen name="index" options={{ title: t('Discover'), tabBarIcon: icon('albums-outline', 'albums') }} />
      <Tabs.Screen name="liked" options={{ title: t('Liked you'), tabBarIcon: icon('heart-outline', 'heart') }} />
      <Tabs.Screen name="chats" options={{ title: t('Chats'), tabBarIcon: icon('chatbubble-outline', 'chatbubble'), tabBarBadge: unread || undefined }} />
      <Tabs.Screen name="explore" options={{ title: t('Explore'), tabBarIcon: icon('compass-outline', 'compass') }} />
      <Tabs.Screen name="profile" options={{ title: t('Profile'), tabBarIcon: icon('person-outline', 'person') }} />
    </Tabs>
  );
}
