import 'package:flutter_test/flutter_test.dart';
import 'package:starjoy/features/party_rooms/models/party_room.dart';

void main() {
  group('PartyRoomDetails.fromJson', () {
    test('parses room, member seats and the current player membership', () {
      final details = PartyRoomDetails.fromJson({
        'room': {
          'id': 'room-1',
          'name': '星光派對',
          'member_count': 2,
          'capacity': 8,
          'is_public': true,
          'status': 'open',
          'owner': {'id': 'user-1', 'display_name': '房主小星'},
        },
        'members': [
          {
            'user_id': 'user-1',
            'display_name': '房主小星',
            'avatar_url': null,
            'seat_no': 1,
            'role': 'host',
          },
          {
            'user_id': 'user-2',
            'display_name': '派對玩家',
            'avatar_url': 'https://example.com/avatar.png',
            'seat_no': 2,
            'role': 'member',
          },
        ],
        'my_membership': {
          'user_id': 'user-2',
          'seat_no': 2,
          'role': 'member',
        },
      });

      expect(details.room.name, '星光派對');
      expect(details.room.ownerDisplayName, '房主小星');
      expect(details.members, hasLength(2));
      expect(details.members.last.seatNumber, 2);
      expect(details.members.last.avatarUrl, 'https://example.com/avatar.png');
      expect(details.myMembership?.roomId, 'room-1');
      expect(details.myMembership?.seatNumber, 2);
      expect(details.myMembership?.role, 'member');
    });

    test('allows a public room snapshot without current membership', () {
      final details = PartyRoomDetails.fromJson({
        'room': {
          'id': 'room-2',
          'name': '公開房',
          'member_count': 1,
          'capacity': 4,
          'is_public': true,
          'status': 'open',
        },
        'members': <Map<String, dynamic>>[],
        'my_membership': null,
      });

      expect(details.members, isEmpty);
      expect(details.myMembership, isNull);
    });

    test('rejects malformed member records', () {
      expect(
        () => PartyRoomDetails.fromJson({
          'room': {
            'id': 'room-3',
            'name': '測試房',
            'member_count': 1,
            'capacity': 4,
            'is_public': true,
            'status': 'open',
          },
          'members': [
            {'user_id': 'user-1', 'seat_no': 'one'},
          ],
          'my_membership': null,
        }),
        throwsFormatException,
      );
    });
  });
}
