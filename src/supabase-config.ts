// Supabase project (free plan) and Cloudinary (free plan, photos).
// These keys are public by design: they ship inside the app. The data is protected by the
// row level security rules in supabase/schema.sql. NEVER put the service_role key here.
export const supabaseConfig = {
  url: 'https://qhwozjdlsumlfzdscxyr.supabase.co',
  anonKey: 'sb_publishable_YTWJtTLWTv1uxgq-udTd9g_0DzvkDGf', // publishable key (public)
};
export const cloudinaryConfig = {
  cloudName: 'xdzhbz0f',
  uploadPreset: 'pawmatch_unsigned',  // unsigned preset limited to images in the "pawmatch" folder
};
