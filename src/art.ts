import type { ArtSpec, Species } from './types';

const INK = '#1d1d1f';

/** Illustrated pet portrait as an SVG string (rendered with react-native-svg's SvgXml). v=1 gives a second "photo". */
export function petArt(a: ArtSpec, v = 0): string {
  const bg = v ? a.bg2 : a.bg;
  const tilt = v ? -6 : 0;
  let s = '';
  const eyes = (y: number, c = INK) =>
    `<circle cx="160" cy="${y}" r="13" fill="${c}"/><circle cx="240" cy="${y}" r="13" fill="${c}"/><circle cx="164" cy="${y - 4}" r="4.5" fill="#fff"/><circle cx="244" cy="${y - 4}" r="4.5" fill="#fff"/>`;
  if (a.t === 'dog') {
    s += `<ellipse cx="200" cy="500" rx="150" ry="110" fill="${a.coat}"/><rect x="138" y="352" width="124" height="20" rx="10" fill="${a.acc}"/><circle cx="200" cy="380" r="13" fill="#F4C542"/>`;
    s += a.ear === 'up'
      ? `<path d="M112 230 L132 88 L196 172Z" fill="${a.dark}"/><path d="M288 230 L268 88 L204 172Z" fill="${a.dark}"/><path d="M128 200 L138 120 L174 170Z" fill="#F2B8B5" opacity=".7"/><path d="M272 200 L262 120 L226 170Z" fill="#F2B8B5" opacity=".7"/>`
      : `<ellipse cx="112" cy="232" rx="40" ry="88" transform="rotate(16 112 232)" fill="${a.dark}"/><ellipse cx="288" cy="232" rx="40" ry="88" transform="rotate(-16 288 232)" fill="${a.dark}"/>`;
    s += `<ellipse cx="200" cy="250" rx="104" ry="112" fill="${a.coat}"/>`;
    if (a.patch) s += `<ellipse cx="242" cy="224" rx="38" ry="34" fill="${a.dark}"/>`;
    s += `<ellipse cx="200" cy="296" rx="64" ry="52" fill="${a.muz}"/>` + eyes(228) +
      `<ellipse cx="200" cy="276" rx="23" ry="16" fill="${INK}"/><ellipse cx="193" cy="271" rx="6" ry="3.5" fill="#fff" opacity=".5"/>` +
      `<path d="M200 292v12M200 304q-14 13-27 3M200 304q14 13 27 3" stroke="${INK}" stroke-width="4.5" fill="none" stroke-linecap="round"/>` +
      (a.tongue ? `<path d="M189 311q11 30 22 0z" fill="#FF7A8A"/>` : '');
  } else if (a.t === 'cat') {
    s += `<ellipse cx="200" cy="500" rx="140" ry="110" fill="${a.coat}"/><path d="M110 225 L122 95 L190 160Z" fill="${a.coat}"/><path d="M290 225 L278 95 L210 160Z" fill="${a.coat}"/><path d="M126 200 L132 125 L170 165Z" fill="#F2B8B5"/><path d="M274 200 L268 125 L230 165Z" fill="#F2B8B5"/>` +
      `<ellipse cx="200" cy="255" rx="104" ry="94" fill="${a.coat}"/>` +
      (a.patch ? `<path d="M150 175q50-30 100 0l-20 40q-30-14-60 0z" fill="${a.dark}"/>` : '') +
      `<ellipse cx="160" cy="240" rx="14" ry="17" fill="${a.eye || '#E8A33D'}"/><ellipse cx="240" cy="240" rx="14" ry="17" fill="${a.eye || '#E8A33D'}"/><ellipse cx="160" cy="241" rx="4.5" ry="13" fill="${INK}"/><ellipse cx="240" cy="241" rx="4.5" ry="13" fill="${INK}"/><circle cx="164" cy="234" r="3.5" fill="#fff"/><circle cx="244" cy="234" r="3.5" fill="#fff"/>` +
      `<circle cx="183" cy="292" r="21" fill="${a.muz}"/><circle cx="217" cy="292" r="21" fill="${a.muz}"/><path d="M191 276h18l-9 10z" fill="#F08A9A"/>` +
      `<path d="M120 285l50 4M118 302l52-4M280 285l-50 4M282 302l-52-4" stroke="${a.dark}" stroke-width="3" stroke-linecap="round"/><rect x="146" y="342" width="108" height="16" rx="8" fill="${a.acc}"/>`;
  } else if (a.t === 'rabbit') {
    s += `<ellipse cx="200" cy="500" rx="140" ry="110" fill="${a.coat}"/><ellipse cx="160" cy="120" rx="27" ry="95" transform="rotate(-10 160 120)" fill="${a.coat}"/><ellipse cx="240" cy="120" rx="27" ry="95" transform="rotate(10 240 120)" fill="${a.coat}"/><ellipse cx="160" cy="125" rx="13" ry="72" transform="rotate(-10 160 125)" fill="#F2B8B5"/><ellipse cx="240" cy="125" rx="13" ry="72" transform="rotate(10 240 125)" fill="#F2B8B5"/>` +
      `<ellipse cx="200" cy="270" rx="98" ry="92" fill="${a.coat}"/>` + eyes(250) +
      `<ellipse cx="200" cy="300" rx="44" ry="34" fill="${a.muz}"/><path d="M190 286h20l-10 10z" fill="#F08A9A"/><rect x="192" y="306" width="16" height="14" rx="3" fill="#fff" stroke="${a.dark}" stroke-width="2"/>`;
  } else if (a.t === 'paw') {
    s += `<g transform="translate(200 270) scale(15) translate(-12 -12)" fill="${a.coat}"><ellipse cx="12" cy="15.5" rx="5" ry="4.2"/><circle cx="6" cy="10" r="2.2"/><circle cx="9.6" cy="6.5" r="2.2"/><circle cx="14.4" cy="6.5" r="2.2"/><circle cx="18" cy="10" r="2.2"/></g>`;
  } else {
    s += `<path d="M175 130q25-60 50 0" fill="${a.dark}"/><circle cx="200" cy="270" r="128" fill="${a.coat}"/><ellipse cx="200" cy="330" rx="80" ry="70" fill="${a.muz}"/>` + eyes(232) +
      `<path d="M182 262h36l-18 34z" fill="#F6A623"/><ellipse cx="120" cy="300" rx="30" ry="60" transform="rotate(20 120 300)" fill="${a.dark}"/><ellipse cx="280" cy="300" rx="30" ry="60" transform="rotate(-20 280 300)" fill="${a.dark}"/>`;
  }
  const toy = v ? `<circle cx="330" cy="420" r="34" fill="${a.acc}"/><path d="M298 410q32 14 64 0" stroke="#fff" stroke-width="5" fill="none"/>` : '';
  return `<svg viewBox="0 0 400 500" preserveAspectRatio="xMidYMid slice" xmlns="http://www.w3.org/2000/svg"><rect width="400" height="500" fill="${bg}"/><circle cx="${v ? 90 : 310}" cy="${v ? 110 : 90}" r="${v ? 150 : 120}" fill="#fff" opacity=".22"/><g transform="rotate(${tilt} 200 260)">${s}</g>${toy}</svg>`;
}

const BG = ['#7FC8F8', '#FFD36B', '#F7B7A3', '#B9E3C6', '#CDB4F5', '#A8D8EA', '#FFB5C8'];
const COATS: Record<Species, [string, string, string][]> = {
  Dog: [['#E9B65C', '#C98A34', '#F6D9A2'], ['#3A2E2A', '#241B18', '#5A4741'], ['#E6E9EE', '#4B5563', '#FFFFFF'], ['#C98A4B', '#2E2522', '#E8C08E'], ['#F3EEE6', '#B8A48C', '#FFFFFF']],
  Cat: [['#F3EEE6', '#C9BDAE', '#FFFFFF'], ['#C8B79C', '#6B5A45', '#EFE6D6'], ['#9AA3AE', '#5B6470', '#E8ECF0'], ['#E8A15B', '#B86B2B', '#F8E1C8'], ['#2B2B2B', '#141414', '#4A4A4A']],
  Rabbit: [['#D9A878', '#A97A4F', '#F5E3CC'], ['#EDE6DD', '#B9AA98', '#FFFFFF'], ['#8C8C8C', '#5E5E5E', '#D9D9D9']],
  Bird: [['#8BD46E', '#4FA84A', '#F4F08A'], ['#7FC8F8', '#3F8FC7', '#F4F08A'], ['#F6D365', '#D9A21B', '#FFFFFF']],
  Hamster: [['#C98B4E', '#8A5A2B', '#F5E3CC']], Turtle: [['#3E9B5B', '#24603A', '#BFE6C9']], Fish: [['#2F8CFF', '#1C5BB0', '#BCDDF7']],
  Horse: [['#8A5A2B', '#5A3A1B', '#EAD3B5']], Other: [['#6E6E73', '#48484C', '#E6E3DD']],
};

/** A random but pleasant portrait for a new pet without a photo. */
export function randomArt(species: Species): ArtSpec {
  const pick = <X,>(a: X[]) => a[Math.floor(Math.random() * a.length)];
  const [coat, dark, muz] = pick(COATS[species]);
  const bg = pick(BG);
  const bg2 = pick(BG.filter((b) => b !== bg));
  const t = (['Dog', 'Cat', 'Rabbit', 'Bird'].includes(species) ? species.toLowerCase() : 'paw') as ArtSpec['t'];
  return {
    t, coat, dark, muz, bg, bg2, acc: pick(['#E5484D', '#2F8CFF', '#1FA971', '#FFC82C']),
    ear: Math.random() < 0.5 ? 'up' : 'down', tongue: Math.random() < 0.5 ? 1 : 0, patch: Math.random() < 0.3 ? 1 : 0,
    eye: pick(['#E8A33D', '#7BC86C', '#5AA9E6']),
  };
}
