import AsyncStorage from '@react-native-async-storage/async-storage';
import * as Notifications from 'expo-notifications';
import { Platform } from 'react-native';
import { t } from '../i18n';
import type { Booking } from '../types';

// Appointment reminders are scheduled on the phone itself (free, no server needed):
// one the evening before at 8 pm and one 2 hours before. Cancelling a booking removes them.

Notifications.setNotificationHandler({
  handleNotification: async () => ({ shouldShowBanner: true, shouldShowList: true, shouldPlaySound: true, shouldSetBadge: false }),
});

const KEY = (bookingId: string) => `pawmatch.reminders.${bookingId}`;

async function allowed(): Promise<boolean> {
  if (Platform.OS === 'android') {
    await Notifications.setNotificationChannelAsync('appointments', {
      name: 'Appointments', importance: Notifications.AndroidImportance.HIGH,
    }).catch(() => {});
  }
  const cur = await Notifications.getPermissionsAsync();
  if (cur.granted) return true;
  if (!cur.canAskAgain) return false;
  return (await Notifications.requestPermissionsAsync()).granted;
}

/** Schedules the reminders. Returns how many were set (0 if notifications are off or it is too late). */
export async function scheduleReminders(b: Pick<Booking, 'id' | 'providerName' | 'petName' | 'time' | 'startsAt'>): Promise<number> {
  if (!b.startsAt || b.startsAt < Date.now()) return 0;
  try {
    if (!(await allowed())) return 0;
    const eve = new Date(b.startsAt); eve.setDate(eve.getDate() - 1); eve.setHours(20, 0, 0, 0);
    const times = [
      { at: eve.getTime(), body: t('Tomorrow at {time}: {pet} at {place}.', { time: b.time, pet: b.petName, place: b.providerName }) },
      { at: b.startsAt - 2 * 3600_000, body: t('In 2 hours: {pet} at {place} ({time}).', { time: b.time, pet: b.petName, place: b.providerName }) },
    ].filter((x) => x.at > Date.now() + 60_000);
    const ids: string[] = [];
    for (const x of times) {
      ids.push(await Notifications.scheduleNotificationAsync({
        content: { title: t('Appointment reminder'), body: x.body, data: { booking: b.id } },
        trigger: { type: Notifications.SchedulableTriggerInputTypes.DATE, date: new Date(x.at), channelId: 'appointments' },
      }));
    }
    await AsyncStorage.setItem(KEY(b.id), JSON.stringify(ids));
    return ids.length;
  } catch (e) { console.warn('[reminders]', e); return 0; }
}

export async function cancelReminders(bookingId: string) {
  try {
    const ids: string[] = JSON.parse((await AsyncStorage.getItem(KEY(bookingId))) ?? '[]');
    await Promise.all(ids.map((id) => Notifications.cancelScheduledNotificationAsync(id).catch(() => {})));
    await AsyncStorage.removeItem(KEY(bookingId));
  } catch {}
}

/** After reinstalling or on a new phone: set reminders again for upcoming bookings that have none. */
export async function restoreReminders(bookings: Booking[]) {
  for (const b of bookings) {
    if (b.status !== 'booked' || !b.startsAt || b.startsAt < Date.now()) continue;
    if (await AsyncStorage.getItem(KEY(b.id))) continue;
    await scheduleReminders(b);
  }
}
