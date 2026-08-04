/**
 * Resolves a user identifier to a UUID.
 * Handles:
 *   - Full UUID strings → returned as-is
 *   - Legacy integer IDs (1,2,3,4) → mapped to demo user UUIDs
 *   - Username strings (arjun, priya, …) → mapped to demo user UUIDs
 */

export const DEMO_ID_MAP: Record<string, string> = {
  // Legacy integer IDs
  '1': '00000000-0000-0000-0000-000000000001',
  '2': '00000000-0000-0000-0000-000000000002',
  '3': '00000000-0000-0000-0000-000000000003',
  '4': '00000000-0000-0000-0000-000000000004',
  // Usernames
  'arjun': '00000000-0000-0000-0000-000000000001',
  'priya': '00000000-0000-0000-0000-000000000002',
  'ramesh': '00000000-0000-0000-0000-000000000003',
  'neha': '00000000-0000-0000-0000-000000000004',
};

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function resolveUserId(id: string): string {
  if (!id) return id;
  // Already a valid UUID
  if (UUID_PATTERN.test(id)) return id;
  // Check the demo map (case-insensitive)
  const mapped = DEMO_ID_MAP[id.toLowerCase()];
  if (mapped) return mapped;
  // Unknown → pass through; Prisma will 404 naturally
  return id;
}
