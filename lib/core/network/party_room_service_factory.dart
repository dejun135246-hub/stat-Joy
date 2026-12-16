import '../storage/secure_session_store.dart';
import 'api_client.dart';
import '../../features/party_rooms/services/party_room_service.dart';

/// Creates the room API only when a real HTTPS backend is configured.
///
/// Configure Android builds with STARJOY_API_BASE_URL. A missing URL keeps
/// room browsing explicitly unavailable instead of showing fabricated rooms.
PartyRoomService? createPartyRoomService() {
  const baseUrl = String.fromEnvironment('STARJOY_API_BASE_URL');
  if (baseUrl.isEmpty) return null;

  final uri = Uri.tryParse(baseUrl);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
    throw StateError('STARJOY_API_BASE_URL 必須是有效的 HTTPS 網址');
  }

  final sessionStore = SecureSessionStore();
  return PartyRoomService(
    apiClient: ApiClient(baseUrl: baseUrl),
    accessTokenProvider: sessionStore.readAccessToken,
  );
}
