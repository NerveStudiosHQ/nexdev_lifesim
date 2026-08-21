/**
 * Time and text formatting.
 *
 * The server ships facts (unix seconds, minute of day) and the interface does
 * the presenting. Everything works off a shifted UTC date so the whole server
 * shares one world clock regardless of the viewer's machine timezone.
 */

const DAY_NAMES = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

/**
 * The server speaks in enum constants. The interface speaks English.
 * Anything not listed falls back to sentence case rather than shouting.
 */
const LABELS: Record<string, string> = {
  WORK: 'Work',
  SOCIAL: 'Social',
  PERSONAL: 'Personal',
  CIVIC: 'Civic',
  MONEY: 'Money',
  SCHEDULE: 'Schedule',
  EVENT: 'Event',
  MILESTONE: 'Milestone',
  SYSTEM: 'System',
};

/** Turns a server enum into readable text. */
export function label(value: string): string {
  const known = LABELS[value];
  if (known) return known;

  const spaced = value.replace(/_/g, ' ').toLowerCase();

  return spaced.charAt(0).toUpperCase() + spaced.slice(1);
}

/** Unix seconds -> a Date whose UTC fields read as world local time. */
function worldDate(unix: number, offsetHours: number): Date {
  return new Date((unix + offsetHours * 3600) * 1000);
}

export function formatMinuteOfDay(minute: number, twelveHour: boolean): string {
  const hours = Math.floor(minute / 60) % 24;
  const mins = minute % 60;

  return formatHourMinute(hours, mins, twelveHour);
}

export function formatTime(
  unix: number,
  offsetHours: number,
  twelveHour: boolean,
): string {
  const date = worldDate(unix, offsetHours);

  return formatHourMinute(date.getUTCHours(), date.getUTCMinutes(), twelveHour);
}

function formatHourMinute(hours: number, mins: number, twelveHour: boolean): string {
  const padded = String(mins).padStart(2, '0');

  if (!twelveHour) {
    return `${String(hours).padStart(2, '0')}:${padded}`;
  }

  const suffix = hours < 12 ? 'AM' : 'PM';
  const display = hours % 12 === 0 ? 12 : hours % 12;

  return `${String(display).padStart(2, '0')}:${padded} ${suffix}`;
}

/** Days between two timestamps, measured in world calendar days. */
export function dayDistance(
  unix: number,
  nowUnix: number,
  offsetHours: number,
): number {
  const a = worldDate(unix, offsetHours);
  const b = worldDate(nowUnix, offsetHours);

  const dayA = Date.UTC(a.getUTCFullYear(), a.getUTCMonth(), a.getUTCDate());
  const dayB = Date.UTC(b.getUTCFullYear(), b.getUTCMonth(), b.getUTCDate());

  return Math.round((dayB - dayA) / 86400000);
}

/** TODAY / YESTERDAY / weekday name / calendar date. */
export function dayLabel(
  unix: number,
  nowUnix: number,
  offsetHours: number,
): string {
  const distance = dayDistance(unix, nowUnix, offsetHours);

  if (distance === 0) return 'Today';
  if (distance === 1) return 'Yesterday';

  const date = worldDate(unix, offsetHours);

  if (distance > 1 && distance < 7) {
    return DAY_NAMES[date.getUTCDay()] ?? '';
  }

  const month = String(date.getUTCMonth() + 1).padStart(2, '0');
  const day = String(date.getUTCDate()).padStart(2, '0');

  return `${day}/${month}/${date.getUTCFullYear()}`;
}

export function greeting(minuteOfDay: number): string {
  const hour = Math.floor(minuteOfDay / 60);

  if (hour < 5) return 'Still up';
  if (hour < 12) return 'Good morning';
  if (hour < 18) return 'Good afternoon';

  return 'Good evening';
}

/** Compact relative countdown, e.g. "4h 20m left". */
export function timeUntil(target: number, nowUnix: number): string {
  const seconds = target - nowUnix;

  if (seconds <= 0) return 'expired';

  const hours = Math.floor(seconds / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);

  if (hours >= 24) {
    const days = Math.floor(hours / 24);
    return `${days}d ${hours % 24}h left`;
  }

  if (hours > 0) return `${hours}h ${minutes}m left`;

  return `${minutes}m left`;
}

export function formatMoney(amount: number): string {
  return `$${amount.toLocaleString('en-US')}`;
}
