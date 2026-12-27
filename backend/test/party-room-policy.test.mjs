import test from 'node:test';
import assert from 'node:assert/strict';
import { selectNextRoomOwner } from '../dist/party-room-policy.js';

test('selects seat 3 before seats 7 and 8, excluding privileged roles', () => {
  const members = [
    { user_id: 'seat-8', seat_no: 8, role: 'member' },
    { user_id: 'deputy-3', seat_no: 3, role: 'admin' },
    { user_id: 'seat-7', seat_no: 7, role: 'member' },
    { user_id: 'seat-3', seat_no: 3, role: 'member' },
    { user_id: 'ordinary-2', seat_no: 2, role: 'member' },
  ];
  assert.equal(selectNextRoomOwner(members)?.user_id, 'seat-3');
});

test('uses seat 7 when seat 3 is unavailable', () => {
  const members = [
    { user_id: 'seat-8', seat_no: 8, role: 'member' },
    { user_id: 'seat-7', seat_no: 7, role: 'member' },
  ];
  assert.equal(selectNextRoomOwner(members)?.user_id, 'seat-7');
});

test('uses seat 8 when it is the only eligible ordinary mic seat', () => {
  assert.equal(selectNextRoomOwner([
    { user_id: 'seat-8', seat_no: 8, role: 'member' },
    { user_id: 'ordinary-2', seat_no: 2, role: 'member' },
    { user_id: 'deputy-3', seat_no: 3, role: 'admin' },
  ])?.user_id, 'seat-8');
});

test('returns null when no eligible ordinary mic seat remains', () => {
  assert.equal(selectNextRoomOwner([
    { user_id: 'ordinary-2', seat_no: 2, role: 'member' },
    { user_id: 'admin-7', seat_no: 7, role: 'admin' },
  ]), null);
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
