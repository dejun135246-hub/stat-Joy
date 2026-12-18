// Flutter 3.50 deprecates the legacy umbrella import; keep the stable Material API.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/party_room.dart';
import '../services/party_room_service.dart';

class PartyRoomListPage extends StatefulWidget {
  const PartyRoomListPage({required this.service, super.key});

  final PartyRoomService? service;

  @override
  State<PartyRoomListPage> createState() => _PartyRoomListPageState();
}

class _PartyRoomListPageState extends State<PartyRoomListPage> {
  List<PartyRoom> _rooms = const [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.service != null) {
      _loadRooms();
    }
  }

  Future<void> _loadRooms() async {
    final service = widget.service;
    if (service == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rooms = await service.listRooms();
      if (mounted) setState(() => _rooms = rooms);
    } on PartyRoomFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = '目前無法載入房間，請稍後重試。');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    return Scaffold(
      appBar: AppBar(
        title: const Text('語音房大廳'),
        actions: [
          IconButton(
            tooltip: '重新整理',
            onPressed: service == null || _loading ? null : _loadRooms,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: service == null
          ? const _UnavailableState(
              icon: Icons.cloud_off_rounded,
              title: '尚未連接正式伺服器',
              message:
                  '目前這個版本沒有設定 StarJoy API 網址，因此不會顯示假房間。後端部署並設定 HTTPS 網址後，這裡就能載入真實房間。',
            )
          : RefreshIndicator(
              onRefresh: _loadRooms,
              child: _buildRoomContent(),
            ),
    );
  }

  Widget _buildRoomContent() {
    if (_loading && _rooms.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _rooms.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 100),
          const Icon(Icons.error_outline_rounded, size: 42),
          const SizedBox(height: 12),
          Center(child: Text(_error!, textAlign: TextAlign.center)),
          const SizedBox(height: 12),
          Center(
            child: OutlinedButton.icon(
              onPressed: _loadRooms,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('重試'),
            ),
          ),
        ],
      );
    }
    if (_rooms.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: const [
          SizedBox(height: 100),
          Icon(Icons.meeting_room_outlined, size: 48),
          SizedBox(height: 12),
          Center(child: Text('目前沒有開放中的房間')),
          SizedBox(height: 6),
          Center(child: Text('下拉即可重新整理')),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: _rooms.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final room = _rooms[index];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Icon(
                room.isPublic ? Icons.groups_rounded : Icons.lock_rounded,
              ),
            ),
            title: Text(
              room.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${room.ownerDisplayName ?? '房主'} · '
              '${room.memberCount}/${room.capacity} 人',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
          ),
        );
      },
    );
  }
}

class _UnavailableState extends StatelessWidget {
  const _UnavailableState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
