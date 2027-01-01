// Flutter 3.50 deprecates the legacy umbrella import; keep the stable Material API.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/party_room.dart';
import '../services/party_room_service.dart';

class PartyRoomPage extends StatefulWidget {
  const PartyRoomPage({
    required this.service,
    required this.roomId,
    super.key,
  });

  final PartyRoomService service;
  final String roomId;

  @override
  State<PartyRoomPage> createState() => _PartyRoomPageState();
}

class _PartyRoomPageState extends State<PartyRoomPage> {
  PartyRoomDetails? _details;
  bool _loading = true;
  bool _leaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRoom();
  }

  Future<void> _loadRoom() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final details = await widget.service.getRoom(widget.roomId);
      if (mounted) setState(() => _details = details);
    } on PartyRoomFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = '目前無法載入房間資料，請稍後重試。');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _leaveRoom() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('離開房間？'),
        content: const Text('離開後需要重新加入才能回到這個房間。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('離開'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _leaving = true);
    try {
      await widget.service.leaveRoom(widget.roomId);
      if (mounted) Navigator.of(context).pop(true);
    } on PartyRoomFailure catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _leaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final details = _details;
    return Scaffold(
      appBar: AppBar(
        title: Text(details?.room.name ?? '語音房'),
        actions: [
          IconButton(
            tooltip: '重新整理房間',
            onPressed: _loading ? null : _loadRoom,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading && details == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && details == null
              ? _ErrorState(message: _error!, onRetry: _loadRoom)
              : details == null
                  ? const Center(child: Text('找不到房間資料'))
                  : _buildRoom(details),
      bottomNavigationBar: details == null
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: _leaving ? null : _leaveRoom,
                icon: _leaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.logout_rounded),
                label: Text(_leaving ? '正在離開…' : '離開房間'),
              ),
            ),
    );
  }

  Widget _buildRoom(PartyRoomDetails details) {
    final room = details.room;
    final myMembership = details.myMembership;
    return RefreshIndicator(
      onRefresh: _loadRoom,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        room.isPublic ? Icons.public_rounded : Icons.lock_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(room.isPublic ? '公開房間' : '私人房間'),
                      const Spacer(),
                      Text(
                        '${room.memberCount}/${room.capacity} 人',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    room.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text('房主：${room.ownerDisplayName ?? '房主'}'),
                  if (myMembership != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      '我的席位：${myMembership.seatNumber} · '
                      '${myMembership.role == 'host' ? '房主' : '成員'}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '房間成員',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          if (details.members.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('目前沒有成員資料'),
              ),
            )
          else
            ...details.members.map(
              (member) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: member.avatarUrl == null
                        ? null
                        : NetworkImage(member.avatarUrl!),
                    child: member.avatarUrl == null
                        ? const Icon(Icons.person_rounded)
                        : null,
                  ),
                  title: Text(member.displayName),
                  subtitle: Text('席位 ${member.seatNumber}'),
                  trailing: member.role == 'host'
                      ? const Chip(label: Text('房主'))
                      : null,
                ),
              ),
            ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '目前已接上房間資料與成員名單；即時語音、公屏聊天及成員即時同步尚未接通。',
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 44),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('重試'),
            ),
          ],
        ),
      ),
    );
  }
}
