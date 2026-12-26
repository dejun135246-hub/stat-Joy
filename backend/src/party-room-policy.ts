export type RoomMemberCandidate = { user_id: string; seat_no: number; role: string };

/** Select the lowest-numbered ordinary member when the host exits.
 * Deputy/admin roles are deliberately excluded; only role="member" is eligible.
 */
export function selectNextRoomOwner<T extends RoomMemberCandidate>(members: T[]): T | null {
  return members
    .filter((member) => member.role === 'member')
    .sort((a, b) => a.seat_no - b.seat_no)[0] ?? null;
}

/** Public rooms are readable by authenticated players; private rooms only by members. */
export function canReadRoomDetails(isPublic: boolean, isMember: boolean): boolean {
  return isPublic || isMember;
}
