import test from 'node:test';
import assert from 'node:assert/strict';
import { selectNextRoomOwner } from '../dist/party-room-policy.js';

test('selects the lowest-numbered ordinary member, not an admin/deputy', () => {
  const members = [
    { user_id: 'later', seat_no: 8, role: 'member' },
    { user_id: 'deputy', seat_no: 2, role: 'admin' },
    { user_id: 'first', seat_no: 3, role: 'member' },
  ];
  assert.equal(selectNextRoomOwner(members)?.user_id, 'first');
});

test('returns null when no ordinary members remain', () => {
  assert.equal(selectNextRoomOwner([{ user_id: 'admin', seat_no: 2, role: 'admin' }]), null);
});

test('allows authenticated users to read public room details', async () => {
  const { canReadRoomDetails } = await import('../dist/party-room-policy.js');
  assert.equal(canReadRoomDetails(true, false), true);
});

test('hides private room details from non-members', async () => {
  const { canReadRoomDetails } = await import('../dist/party-room-policy.js');
  assert.equal(canReadRoomDetails(false, false), false);
  assert.equal(canReadRoomDetails(false, true), true);
});
