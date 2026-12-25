export type Species = 'Dog' | 'Cat' | 'Rabbit' | 'Bird' | 'Hamster' | 'Turtle' | 'Fish' | 'Horse' | 'Other';
export const SPECIES: Species[] = ['Dog', 'Cat', 'Rabbit', 'Bird', 'Hamster', 'Turtle', 'Fish', 'Horse', 'Other'];
export type LookingFor = 'Playdates' | 'Friends';

export interface ArtSpec {
  t: 'dog' | 'cat' | 'rabbit' | 'bird' | 'paw';
  coat: string; dark: string; muz: string; bg: string; bg2: string; acc: string;
  ear?: 'up' | 'down'; tongue?: number; patch?: number; eye?: string;
}

export interface Prompt { q: string; a: string }

export interface Pet {
  id: string;
  ownerId: string;
  ownerName: string;
  name: string;
  species: Species;
  /** What the animal is when species is 'Other', for example "Guinea pig". */
  kind?: string;
  breed: string;
  age: number;
  gender: 'Female' | 'Male';
  size: 'Small' | 'Medium' | 'Large' | null;
  /** Weight in kilograms (1.5.0+). */
  weightKg: number | null;
  favActivity: string | null;
  favFood: string | null;
  /** Approximate place (about 1 km), only if the owner allowed location. */
  lat: number | null;
  lng: number | null;
  lookingFor: LookingFor;
  tags: string[];
  vaccinated: boolean;
  about: string;
  prompts: Prompt[];
  photo: string | null; // main photo (PawMatch's Cloudinary)
  photos?: string[];     // up to 5 extra photos (1.5.3)
  art: ArtSpec;         // illustrated portrait used when there is no photo
  city: string;
  createdAt: number;
}

export type Tier = 'silver' | 'gold' | 'premium';
export interface UserDoc { name: string; city: string; createdAt: number; tier: Tier; tierUntil: number | null }
export interface Payment { id: string; title: string; method: string; total: number; status: string; at: number }

export interface Swipe {
  swiperPetId: string; targetPetId: string; swiperOwner: string; targetOwner: string; liked: boolean; at: number;
}

export interface Match {
  id: string;
  petIds: [string, string];
  ownerIds: [string, string];
  createdAt: number;
  lastText: string | null;
  lastAt: number;
  lastSender: string | null;
  readAt: Record<string, number>;
  status?: 'closed';
  expiresAt: number | null; // no first message by then -> the match expires (24 hours)
  extended: boolean;
}

export interface Message { id: string; senderId: string; text: string | null; image: string | null; at: number }

export interface Booking {
  id: string; ownerId: string; providerId: string; providerName: string; category: string;
  petId: string; petName: string; day: string; time: string; location: string; price: number; at: number;
  startsAt: number | null; status: 'booked' | 'cancelled';
}

export interface Post {
  id: string; ownerId: string; ownerName: string; petId: string; petName: string;
  text: string; photo: string | null; likes: string[]; at: number; commentCount: number;
  kind?: PostKind; details?: string; edited?: boolean; resolved?: boolean; petSpecies?: string;
  lat?: number | null; lng?: number | null; contestWeek?: number | null;
}
export type PostKind = 'moment' | 'question' | 'contest' | 'sitter' | 'adoption' | 'lost';

export interface Comment {
  id: string; postId: string; ownerId: string; ownerName: string; text: string; at: number;
  parentId?: string | null; likes?: string[]; edited?: boolean; isVet?: boolean;
}
