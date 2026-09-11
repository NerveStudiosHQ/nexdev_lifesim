/**
 * Payload contracts shared with the Lua server. These mirror what
 * server/net/callbacks.lua builds; changing one side means changing both.
 */

export interface Job {
  name: string;
  label: string;
  grade: number;
  gradeLabel: string;
  onDuty: boolean;
}

export interface Drives {
  work_pressure: number;
  social_pressure: number;
  obligation_debt: number;
  opportunity: number;
}

export interface ProfileState {
  characterId: string;
  name: string;
  /** Unix seconds, UTC. */
  createdAt: number;
  drives: Drives;
  reputation: Record<string, number>;
  job: Job;
}

export interface ClockState {
  /** Unix seconds, UTC. */
  unix: number;
  /** Minutes since world midnight, 0..1439. */
  minuteOfDay: number;
  /** 1 = Sunday .. 7 = Saturday. */
  dayOfWeek: number;
  offsetHours: number;
  twelveHour: boolean;
}

export type OccurrenceStatus =
  | 'SCHEDULED'
  | 'ATTENDED'
  | 'LATE'
  | 'MISSED'
  | 'COMPLETED'
  | 'CANCELLED';

export interface ScheduleOccurrence {
  id: number;
  category: string;
  title: string;
  /** Human readable anchor label, resolved server side. */
  location: string | null;
  startsAt: number;
  endsAt: number;
  status: OccurrenceStatus;
}

export type EventStatus =
  | 'OFFERED'
  | 'ACCEPTED'
  | 'ACTIVE'
  | 'COMPLETED'
  | 'FAILED'
  | 'DECLINED'
  | 'ABANDONED'
  | 'EXPIRED'
  | 'IGNORED';

export interface EventChoice {
  id: string;
  label: string;
  hint: string | null;
  /** False when the server has already determined requirements are unmet. */
  available: boolean;
}

export interface LifeEvent {
  id: number;
  templateId: string;
  category: string;
  title: string;
  body: string;
  status: EventStatus;
  createdAt: number;
  expiresAt: number | null;
  /** Human readable place, resolved server side. */
  location: string | null;
  /** Anchor key, used to ask the client for a waypoint. */
  anchorId: string | null;
  choices: EventChoice[];
}

/**
 * A standing offer on the Available board. Not an event yet: it becomes one the
 * moment it is taken, which is why it is keyed by template id rather than a row
 * id, and why `reward` is advertised rather than promised - the funnel applies
 * diminishing returns and the hourly cap at completion.
 */
export interface Offer {
  /** Template id. The only thing the client sends back to take it. */
  id: string;
  category: string;
  title: string;
  body: string;
  /** Label of the choice "Take it" resolves. */
  label: string;
  hint: string | null;
  location: string | null;
  anchorId: string | null;
  /** Headline payout, 0 when the offer pays nothing. */
  reward: number;
  /** Seconds allowed to reach the anchor, null when untimed. */
  withinSeconds: number | null;
  available: boolean;
  /** Why it cannot be taken, when `available` is false. */
  reason: string | null;
}

export interface FeedEntry {
  id: number;
  kind: string;
  title: string;
  body: string | null;
  occurredAt: number;
}

export interface NotificationEntry {
  id: number;
  kind: string;
  title: string;
  body: string | null;
  createdAt: number;
  read: boolean;
  eventId: number | null;
}

export interface RelationshipEntry {
  id: number;
  targetType: 'character' | 'npc';
  targetId: string;
  name: string;
  /** Derived server side from the four axes; never stored. */
  level: string;
  trust: number;
  familiarity: number;
  affinity: number;
  tension: number;
  lastInteractionAt: number;
}

export interface LifeState {
  profile: ProfileState;
  clock: ClockState;
  schedule: ScheduleOccurrence[];
  events: LifeEvent[];
  feed: FeedEntry[];
  notifications: NotificationEntry[];
  relationships: RelationshipEntry[];
  offers: Offer[];
}

export interface ThemePayload {
  /** Keys mirror Config.Theme; values are "R G B" channel strings. */
  colors: Record<string, string>;
  style: {
    radius: 'sharp' | 'soft' | 'round';
    density: 'compact' | 'comfortable';
    shadowIntensity: number;
    motionScale: number;
  };
}

export interface InitPayload {
  theme: ThemePayload;
  locale: string;
  version: string;
  debug: boolean;
}
