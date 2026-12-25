// PawMatch design tokens: clean white, ink black, honey-yellow accent (matches the web demo)
export const C = {
  bg: '#FFFFFF',
  soft: '#F5F5F3',
  card: '#FFFFFF',
  ink: '#141414',
  mut: '#6E6E73',
  line: '#ECECEA',
  hy: '#FFC82C',     // honey yellow
  hyD: '#E8AE00',
  hyS: '#FFF6D6',
  ok: '#1FA971',
  no: '#E5484D',
  noS: '#FDECEA',
  blue: '#2F8CFF',
  white: '#FFFFFF',
};

export const T = {
  h1: { fontSize: 30, fontWeight: '800' as const, color: C.ink, letterSpacing: -0.5 },
  h2: { fontSize: 22, fontWeight: '800' as const, color: C.ink, letterSpacing: -0.3 },
  h3: { fontSize: 16, fontWeight: '700' as const, color: C.ink },
  body: { fontSize: 16, color: C.ink, lineHeight: 23 },
  mut: { fontSize: 14, color: C.mut },
  sec: { fontSize: 13, fontWeight: '700' as const, color: C.mut, marginTop: 22, marginBottom: 10 },
};

export const shadow = {
  shadowColor: '#000', shadowOpacity: 0.1, shadowRadius: 16, shadowOffset: { width: 0, height: 8 }, elevation: 6,
};
