import '../../../core/network/api_client.dart';
import '../models/party_room.dart';

typedef AccessTokenProvider = Future<String?> Function();

/// Calls the documented StarJoy room API using a server-issued access token.
///
/// This service does not provide voice transport. WebRTC/SFU connection
/// credentials must be issued by a separate trusted backend endpoint.
class PartyRoomService {
  PartyRoomService({
    required ApiClient apiClient,
    required AccessTokenProvider accessTokenProvider,
  })  : _apiClient = apiClient,
        _accessTokenProvider = accessTokenProvider;

  final ApiClient _apiClient;
  final AccessTokenProvider _accessTokenProvider;

  Future<List<PartyRoom>> listRooms({int limit = 20}) async {
    if (limit < 1 || limit > 50) {
      throw const PartyRoomFailure('房間列表筆數必須介於 1 到 50。');
    }
    final token = await _requireToken();
    final data = await _request(
      () => _apiClient.get('/v1/party-rooms?limit=$limit', accessToken: token),
    );
    final rooms = data['rooms'];
    if (rooms is! List) {
      throw const PartyRoomFailure('房間列表回應格式不正確。');
    }
    try {
      return rooms.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('房間項目格式不正確');
        }
        return PartyRoom.fromJson(item);
      }).toList(growable: false);
    } on FormatException {
      throw const PartyRoomFailure('房間資料格式不正確，請稍後再試。');
    }
  }

  Future<PartyRoomDetails> getRoom(String roomId) async {
    if (roomId.trim().isEmpty) {
      throw const PartyRoomFailure('找不到指定的房間。');
    }
    final token = await _requireToken();
    final data = await _request(
      () => _apiClient.get(
        '/v1/party-rooms/${Uri.encodeComponent(roomId)}',
        accessToken: token,
      ),
    );
    try {
      return PartyRoomDetails.fromJson(data);
    } on FormatException {
      throw const PartyRoomFailure('房間詳細資料格式不正確。');
    } on TypeError {
      throw const PartyRoomFailure('房間詳細資料格式不正確。');
    }
  }

  Future<PartyRoomMembership> createRoom({
    required String name,
    required int capacity,
    required bool isPublic,
    String? password,
  }) async {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty || normalizedName.length > 40) {
      throw const PartyRoomFailure('房間名稱必須介於 1 到 40 個字元。');
    }
    if (capacity < 2 || capacity > 12) {
      throw const PartyRoomFailure('房間席位必須介於 2 到 12 人。');
    }
    if (!isPublic && (password == null || password.length < 4)) {
      throw const PartyRoomFailure('私人房密碼至少需要 4 個字元。');
    }

    final token = await _requireToken();
    final data = await _request(
      () => _apiClient.post(
        '/v1/party-rooms',
        accessToken: token,
        body: {
          'name': normalizedName,
          'capacity': capacity,
          'is_public': isPublic,
          'password': isPublic ? null : password,
        },
      ),
    );
    final room = data['room'];
    final seatNumber = data['my_seat'];
    final role = data['my_role'];
    if (room is! Map<String, dynamic> ||
        room['id'] is! String ||
        seatNumber is! int ||
        role is! String) {
      throw const PartyRoomFailure('建立房間回應格式不正確。');
    }
    return PartyRoomMembership(
      roomId: room['id'] as String,
      seatNumber: seatNumber,
      role: role,
    );
  }

  Future<PartyRoomMembership> joinRoom({
    required String roomId,
    String? password,
  }) async {
    if (roomId.trim().isEmpty) {
      throw const PartyRoomFailure('找不到指定的房間。');
    }
    final token = await _requireToken();
    final data = await _request(
      () => _apiClient.post(
        '/v1/party-rooms/${Uri.encodeComponent(roomId)}/join',
        accessToken: token,
        body: {'password': password},
      ),
    );
    try {
      return PartyRoomMembership.fromJson(data);
    } on FormatException {
      throw const PartyRoomFailure('加入房間回應格式不正確。');
    }
  }

  Future<void> leaveRoom(String roomId) async {
    if (roomId.trim().isEmpty) {
      throw const PartyRoomFailure('找不到指定的房間。');
    }
    final token = await _requireToken();
    final data = await _request(
      () => _apiClient.post(
        '/v1/party-rooms/${Uri.encodeComponent(roomId)}/leave',
        accessToken: token,
      ),
    );
    if (data['ok'] != true) {
      throw const PartyRoomFailure('離開房間未獲伺服器確認。');
    }
  }

  Future<String> _requireToken() async {
    final token = await _accessTokenProvider();
    if (token == null || token.isEmpty) {
      throw const PartyRoomFailure('請先登入 StarJoy。', statusCode: 401);
    }
    return token;
  }

  Future<Map<String, dynamic>> _request(
    Future<Map<String, dynamic>> Function() operation,
  ) async {
    try {
      return await operation();
    } on ApiException catch (error) {
      throw PartyRoomFailure(error.message, statusCode: error.statusCode);
    }
  }
}

class PartyRoomFailure implements Exception {
  const PartyRoomFailure(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
