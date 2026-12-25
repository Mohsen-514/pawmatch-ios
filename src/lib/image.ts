import * as ImageManipulator from 'expo-image-manipulator';
import * as ImagePicker from 'expo-image-picker';
import { Alert } from 'react-native';
import { cloudinaryConfig } from '../supabase-config';

const cloudOn = !cloudinaryConfig.cloudName.startsWith('PASTE');

/** Sends the photo to Cloudinary (free plan) and returns a small, fast URL. */
async function upload(dataUrl: string): Promise<string> {
  const body = new FormData();
  body.append('file', dataUrl);
  body.append('upload_preset', cloudinaryConfig.uploadPreset);
  const r = await fetch(`https://api.cloudinary.com/v1_1/${cloudinaryConfig.cloudName}/image/upload`, { method: 'POST', body });
  const j = await r.json();
  if (!r.ok || !j.secure_url) throw new Error(j?.error?.message ?? 'Upload failed');
  // f_auto,q_auto: smallest format/quality for each phone; w_720: card size. Saves free bandwidth.
  return String(j.secure_url).replace('/upload/', '/upload/f_auto,q_auto,w_720/');
}

/**
 * Lets the user pick a photo, shrinks it and returns a JPEG data URL (about 60–150 KB).
 * The photo is uploaded to Cloudinary and only its URL is saved in the database (free plans).
 * Before Cloudinary is set up, the small data URL itself is saved (works, but fills the database).
 *
 * FIX 1: no media-library permission request. The system photo picker does not need it, and on
 *        Android 14 "Allow limited access" returned granted=false, so the picker silently did nothing.
 * FIX 2: chat photos (aspect = null) were resized by width only, so a tall screenshot could become a
 *        multi-MB string and fail the Firestore 1 MiB document limit. Now the LONGEST side is limited.
 * FIX 3: if the result is still too big, compress harder, then tell the user instead of failing silently.
 */
const MAX_CHARS = 380_000; // must stay under the limit in firestore.rules (400 000)

export async function pickPhoto(aspect: [number, number] | null = [4, 5]): Promise<string | null> {
  // FIX (crop screen): Android's own crop screen hid its CROP / rotate buttons under the status bar
  // on new Android versions (apps draw edge-to-edge), so people could not finish. We no longer open
  // it: the photo is cropped to the card shape (4:5) from the centre, right here in the app.
  const res = await ImagePicker.launchImageLibraryAsync({ mediaTypes: ['images'], allowsEditing: false, quality: 1 });
  if (res.canceled || !res.assets?.length) return null;
  const a = res.assets[0];
  // FIX (black photos, 1.5.2): on some phones the picker reports width/height before the photo is turned
  // upright (camera rotation), so a square crop was cut partly OUTSIDE the picture and came out black.
  // Now the photo is first turned upright and its real size is measured, then it is cropped.
  let src = a.uri, W = a.width ?? 0, H = a.height ?? 0;
  try {
    const up = await ImageManipulator.manipulateAsync(a.uri, [], { compress: 1, format: ImageManipulator.SaveFormat.JPEG });
    if (up.width && up.height) { src = up.uri; W = up.width; H = up.height; }
  } catch { /* keep the original */ }
  const crop = aspect && W && H ? centreCrop(W, H, aspect[0] / aspect[1]) : null;
  const w = crop ? crop.width : W, h = crop ? crop.height : H;
  const resize = w >= h ? { width: 900 } : { height: 900 };
  for (const [size, compress] of [[resize, 0.6], [scale(resize, 0.75), 0.5], [scale(resize, 0.55), 0.45]] as const) {
    const out = await ImageManipulator.manipulateAsync(src, crop ? [{ crop }, { resize: size }] : [{ resize: size }],
      { compress, format: ImageManipulator.SaveFormat.JPEG, base64: true });
    const url = out.base64 ? `data:image/jpeg;base64,${out.base64}` : null;
    if (url && url.length < MAX_CHARS) {
      if (!cloudOn) return url;
      try { return await upload(url); }
      catch { Alert.alert('Photo not uploaded', 'Check your internet and try again.'); return null; }
    }
  }
  Alert.alert('Photo too large', 'Please choose another photo.');
  return null;
}

/** The biggest centred rectangle with the wanted shape (width / height = ratio). */
function centreCrop(W: number, H: number, ratio: number) {
  if (W / H > ratio) { const width = Math.round(H * ratio); return { originX: Math.round((W - width) / 2), originY: 0, width, height: H }; }
  const height = Math.round(W / ratio); return { originX: 0, originY: Math.round((H - height) / 2), width: W, height };
}

function scale(r: { width: number } | { height: number }, k: number) {
  return 'width' in r ? { width: Math.round(r.width * k) } : { height: Math.round(r.height * k) };
}
