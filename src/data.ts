import type { ArtSpec } from './types';

export const TAGS = ['Playful', 'Calm', 'Energetic', 'Cuddly', 'Curious', 'Shy', 'Friendly', 'Smart', 'Loyal', 'Good with kids', 'Loves water', 'Independent'];

export const ACTIVITIES = [
  'Playing fetch', 'Long walks', 'Running', 'Swimming', 'Chasing toys', 'Napping in the sun', 'Climbing',
  'Hide and seek', 'Cuddles', 'Car rides', 'Singing', 'Digging', 'Exploring outside',
];
export const FOODS = [
  'Chicken', 'Fish', 'Beef', 'Dry food', 'Wet food', 'Cheese', 'Carrots', 'Fruit', 'Seeds', 'Hay and greens', 'Insects', 'Special treats',
];

export const PROMPTS = [
  'My perfect playdate', 'The way to my heart', 'Looking for', 'Dealbreaker', 'Fun fact',
  'My party trick', 'Favourite snack', 'A perfect Sunday', 'Green flag', 'Currently learning',
];

export const OPENERS = ['What is your pet’s favourite park?', 'Playdate this weekend?', 'What treat never fails?', 'Morning or evening walks?'];

export const REPORT_REASONS = ['Fake profile', 'Inappropriate photos', 'Rude or unsafe behaviour', 'Selling animals', 'Something else'];

// Phase 2 will load providers from the database; for now this is a fixed sample catalogue.
export interface Provider {
  id: string; cat: string; name: string; rate: number; rev: number; price: number; unit: string; area: string; desc: string; art: ArtSpec;
  /** sample photo for testing (free Unsplash licence) */ photo?: string;
}
const a = (t: ArtSpec['t'], coat: string, dark: string, muz: string, bg: string, bg2: string, extra: Partial<ArtSpec> = {}): ArtSpec =>
  ({ t, coat, dark, muz, bg, bg2, acc: '#E5484D', ear: 'down', ...extra });

export const PROVIDERS: Provider[] = [
  { id: 's1', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761501/lfhtdsotv8aiqhfoojcc.jpg', cat: 'Grooming', name: 'Fluffy Cuts Studio', rate: 4.9, rev: 212, price: 350, unit: 'session', area: 'Maadi', desc: 'Bath, haircut, nails and ear cleaning by certified groomers. Gentle with nervous pets.', art: a('dog', '#E9B65C', '#C98A34', '#F6D9A2', '#7FC8F8', '#FFD36B', { tongue: 1 }) },
  { id: 's2', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761502/oazzohpk5edkvfqdy5jp.jpg', cat: 'Vet', name: 'Dr. Hala Vet Clinic', rate: 4.8, rev: 530, price: 400, unit: 'visit', area: 'Zamalek', desc: 'Check-ups, vaccinations and small procedures. Late emergency line.', art: a('cat', '#F3EEE6', '#C9BDAE', '#FFFFFF', '#F7B7A3', '#B9E3C6', { acc: '#2F8CFF' }) },
  { id: 's3', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761504/b8c6rgfn0n0qi9sjdyfb.jpg', cat: 'Walking', name: 'Happy Tails Walkers', rate: 4.7, rev: 96, price: 120, unit: 'walk', area: 'New Cairo', desc: '45-minute walks with GPS route and photo updates.', art: a('dog', '#C98A4B', '#2E2522', '#E8C08E', '#FFD36B', '#F7B7A3', { ear: 'up', patch: 1 }) },
  { id: 's4', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761505/ghu9mvgpuddt4rxgv5p5.jpg', cat: 'Training', name: 'Good Boy Academy', rate: 4.9, rev: 148, price: 600, unit: 'session', area: 'Sheikh Zayed', desc: 'Obedience, leash manners and puppy basics with positive training.', art: a('dog', '#E6E9EE', '#4B5563', '#FFFFFF', '#A8D8EA', '#CDB4F5', { ear: 'up', acc: '#1FA971' }) },
  { id: 's5', photo: 'https://res.cloudinary.com/xdzhbz0f/image/upload/f_auto,q_auto,w_720/v1797761506/kgzijcjidy2i2zb7t5ys.jpg', cat: 'Boarding', name: 'Paws Hotel', rate: 4.6, rev: 77, price: 450, unit: 'night', area: '6th of October', desc: 'Air-conditioned suites, garden play time and daily video calls.', art: a('dog', '#3A2E2A', '#241B18', '#5A4741', '#FFB5C8', '#FFE08A', { tongue: 1, acc: '#FFC82C' }) },
];
