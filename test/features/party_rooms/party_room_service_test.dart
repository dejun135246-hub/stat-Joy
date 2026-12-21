import 'package:flutter_test/flutter_test.dart';
import 'package:starjoy/core/network/api_client.dart';
import 'package:starjoy/features/party_rooms/models/party_room.dart';
import 'package:starjoy/features/party_rooms/services/party_room_service.dart';

void main() {
  group('PartyRoom model', () {
    test('parses the documented public room response', () {
      final room = PartyRoom.fromJson({
        'id': 'room-1',
        'name': '週末聊天',
        'owner': {'id': 'player-1', 'display_name': '星星'},
        'member_count': 3,
        'capacity': 8,
        'is_public': true,
        'status': 'open',
      });

      expect(room.id, 'room-1');
      expect(room.name, '週末聊天');
      expect(room.ownerDisplayName, '星星');
      expect(room.memberCount, 3);
      expect(room.capacity, 8);
      expect(room.isPublic, isTrue);
    });

    test('rejects malformed room data instead of inventing defaults', () {
      expect(
        () => PartyRoom.fromJson({'id': 'room-1'}),
        throwsFormatException,
      );
    });

    test('parses the current player membership', () {
      final membership = PartyRoomMembership.fromJson({
        'room_id': 'room-1',
        'seat_no': 2,
        'role': 'member',
      });

      expect(membership.roomId, 'room-1');
      expect(membership.seatNumber, 2);
      expect(membership.role, 'member');
    });
  });

  group('PartyRoomService validation', () {
    late ApiClient apiClient;

    setUp(() {
      apiClient = ApiClient(baseUrl: 'http://127.0.0.1:1');
    });

    tearDown(() {
      apiClient.close();
    });

    test('requires a signed-in player before listing rooms', () async {
      final service = PartyRoomService(
        apiClient: apiClient,
        accessTokenProvider: () async => null,
      );

      await expectLater(
        service.listRooms(),
        throwsA(
          isA<PartyRoomFailure>()
              .having((error) => error.statusCode, 'statusCode', 401),
        ),
      );
    });

    test('rejects private rooms without a sufficiently long password',
        () async {
      final service = PartyRoomService(
        apiClient: apiClient,
        accessTokenProvider: () async => 'server-issued-token',
      );

      await expectLater(
        service.createRoom(
          name: '私人房',
          capacity: 8,
          isPublic: false,
          password: '123',
        ),
        throwsA(isA<PartyRoomFailure>()),
      );
    });

    test('rejects room capacity above the database maximum', () async {
      final service = PartyRoomService(
        apiClient: apiClient,
        accessTokenProvider: () async => 'server-issued-token',
      );

      await expectLater(
        service.createRoom(
          name: '超大型房',
          capacity: 13,
          isPublic: true,
        ),
        throwsA(isA<PartyRoomFailure>()),
      );
    });

    test('rejects room names longer than the database maximum', () async {
      final service = PartyRoomService(
        apiClient: apiClient,
        accessTokenProvider: () async => 'server-issued-token',
      );

      await expectLater(
        service.createRoom(
          name: List<String>.filled(41, '星').join(),
          capacity: 8,
          isPublic: true,
        ),
        throwsA(isA<PartyRoomFailure>()),
      );
    });

    test('rejects invalid room list limits', () async {
      final service = PartyRoomService(
        apiClient: apiClient,
        accessTokenProvider: () async => 'server-issued-token',
      );

      await expectLater(
        service.listRooms(limit: 51),
        throwsA(isA<PartyRoomFailure>()),
      );
    });
  });
}
