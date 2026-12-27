export type RoomMemberCandidate = { user_id: string; seat_no: number; role: string };

const OWNER_SUCCESSION_SEATS = new Set([3, 7, 8]);

/** Select the lowest-numbered eligible ordinary mic seat when the host exits.
 * Only seats 3, 7 and 8 participate; privileged roles never qualify.
 */
export function selectNextRoomOwner<T extends RoomMemberCandidate>(members: T[]): T | null {
  return members
    .filter((member) => member.role === 'member' && OWNER_SUCCESSION_SEATS.has(member.seat_no))
    .sort((a, b) => a.seat_no - b.seat_no)[0] ?? null;
}

/** Public rooms are readable by authenticated players; private rooms only by members. */
export function canReadRoomDetails(isPublic: boolean, isMember: boolean): boolean {
  return isPublic || isMember;
}
