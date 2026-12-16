// Flutter 3.50 deprecates the legacy umbrella import; keep the stable Material API.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'core/models/player_profile.dart';
import 'core/network/auth_service_factory.dart';
import 'core/network/party_room_service_factory.dart';
import 'core/services/auth_service.dart';
import 'features/auth/auth_page.dart';
import 'features/characters/chibi_mascot.dart';
import 'features/party_rooms/pages/party_room_list_page.dart';
import 'features/party_rooms/services/party_room_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StarJoyApp());
}

class StarJoyApp extends StatelessWidget {
  const StarJoyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF7657D5);
    return MaterialApp(
      title: 'StarJoy 星樂派對',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        scaffoldBackgroundColor: const Color(0xFFF8F6FC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF8F6FC),
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
      home: StarJoyShell(
        authService: createAuthService(),
        partyRoomService: createPartyRoomService(),
      ),
    );
  }
}

class StarJoyShell extends StatefulWidget {
  const StarJoyShell({
    required this.authService,
    required this.partyRoomService,
    super.key,
  });

  final AuthService? authService;
  final PartyRoomService? partyRoomService;

  @override
  State<StarJoyShell> createState() => _StarJoyShellState();
}

class _StarJoyShellState extends State<StarJoyShell> {
  int _selectedIndex = 0;

  void _goTo(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomePage(onNavigate: _goTo),
      PartyPage(onNavigate: _goTo, service: widget.partyRoomService),
      const GamesPage(),
      const SocialPage(),
      ProfilePage(authService: widget.authService),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Color(0xFF7657D5)),
            SizedBox(width: 8),
            Text(
              'StarJoy 星樂派對',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: '通知',
            onPressed: () => _showNotice(context),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _goTo,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: '首頁',
          ),
          NavigationDestination(
            icon: Icon(Icons.mic_none_rounded),
            selectedIcon: Icon(Icons.mic_rounded),
            label: '派對',
          ),
          NavigationDestination(
            icon: Icon(Icons.sports_esports_outlined),
            selectedIcon: Icon(Icons.sports_esports_rounded),
            label: '遊戲',
          ),
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum_rounded),
            label: '社交',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: '我的',
          ),
        ],
      ),
    );
  }

  void _showNotice(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('通知中心'),
        content: const Text('目前沒有新通知。正式通知服務將在後續階段接入。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({required this.onNavigate, super.key});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF7657D5), Color(0xFFB17BE8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '把歡樂，連結在一起',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '走進派對、認識朋友，發現每天的新樂趣。',
                      style: TextStyle(color: Colors.white, height: 1.5),
                    ),
                    SizedBox(height: 18),
                    Row(
                      children: [
                        Icon(Icons.stars_rounded, color: Colors.white),
                        SizedBox(width: 6),
                        Text(
                          'StarJoy 星樂派對',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: 6),
              ChibiMascot(kind: ChibiKind.girl, size: 92),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const _SectionTitle(title: '快速進入', subtitle: '想玩什麼，現在就出發'),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.2,
          children: [
            _QuickAction(
              icon: Icons.mic_rounded,
              title: '語音派對',
              color: const Color(0xFF7657D5),
              onTap: () => onNavigate(1),
            ),
            _QuickAction(
              icon: Icons.sports_esports_rounded,
              title: '一起遊戲',
              color: const Color(0xFFEA8B53),
              onTap: () => onNavigate(2),
            ),
            _QuickAction(
              icon: Icons.chat_bubble_rounded,
              title: '聊天交友',
              color: const Color(0xFFDB6D9C),
              onTap: () => onNavigate(3),
            ),
            _QuickAction(
              icon: Icons.account_circle_rounded,
              title: '個人中心',
              color: const Color(0xFF4F9C91),
              onTap: () => onNavigate(4),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const _SectionTitle(title: '今日探索', subtitle: '派對與社交功能互相串聯'),
        const SizedBox(height: 10),
        _InfoCard(
          icon: Icons.favorite_rounded,
          color: const Color(0xFFE16D9C),
          title: '認識新朋友',
          description: '從派對互動開始，逐步建立好友關係。',
          onTap: () => onNavigate(3),
        ),
        _InfoCard(
          icon: Icons.card_giftcard_rounded,
          color: const Color(0xFFDA9A42),
          title: '禮物與心意',
          description: '送禮、親密關係與活動獎勵將整合在同一套系統。',
          onTap: () => onNavigate(4),
        ),
      ],
    );
  }
}

class PartyPage extends StatelessWidget {
  const PartyPage({
    required this.onNavigate,
    required this.service,
    super.key,
  });

  final ValueChanged<int> onNavigate;
  final PartyRoomService? service;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _SectionTitle(
          title: '語音派對',
          subtitle: '尋找同好，加入一場歡樂聚會',
        ),
        const SizedBox(height: 12),
        _InfoCard(
          icon: Icons.headphones_rounded,
          color: const Color(0xFF7657D5),
          title: '熱門語音房',
          description: '房間列表、席位、主持與即時語音服務將在後續接入。',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PartyRoomListPage(service: service),
            ),
          ),
        ),
        _InfoCard(
          icon: Icons.group_add_rounded,
          color: const Color(0xFF4F9C91),
          title: '好友一起玩',
          description: '從好友與聊天頁面邀請朋友參加派對。',
          onTap: () => onNavigate(3),
        ),
        _InfoCard(
          icon: Icons.card_giftcard_rounded,
          color: const Color(0xFFDA9A42),
          title: '派對送禮',
          description: '送禮入口會與房間、公屏玩家及錢包紀錄連動。',
          onTap: () => onNavigate(4),
        ),
      ],
    );
  }
}

class GamesPage extends StatelessWidget {
  const GamesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _SectionTitle(title: '派對遊戲', subtitle: '和朋友一起參與互動'),
        const SizedBox(height: 12),
        _InfoCard(
          icon: Icons.casino_rounded,
          color: const Color(0xFFEA8B53),
          title: '多人互動遊戲',
          description: '遊戲大廳、房間邀請與公平的遊戲結果驗證將逐步開發。',
          onTap: () => _comingSoon(context, '多人互動遊戲'),
        ),
        _InfoCard(
          icon: Icons.emoji_events_rounded,
          color: const Color(0xFFB68B39),
          title: '活動與排行榜',
          description: '活動任務、獎勵及排行榜將與玩家帳號整合。',
          onTap: () => _comingSoon(context, '活動與排行榜'),
        ),
      ],
    );
  }
}

class SocialPage extends StatelessWidget {
  const SocialPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _SectionTitle(title: '社交中心', subtitle: '讓每一次相遇都能延續'),
        const SizedBox(height: 12),
        _InfoCard(
          icon: Icons.people_alt_rounded,
          color: const Color(0xFF4F9C91),
          title: '好友',
          description: '好友列表、邀請與在線狀態。',
          onTap: () => _comingSoon(context, '好友'),
        ),
        _InfoCard(
          icon: Icons.chat_rounded,
          color: const Color(0xFFDB6D9C),
          title: '私訊聊天',
          description: '一對一聊天、訊息通知與封鎖管理。',
          onTap: () => _comingSoon(context, '私訊聊天'),
        ),
        _InfoCard(
          icon: Icons.favorite_rounded,
          color: const Color(0xFFE16D9C),
          title: '親密關係',
          description: '密友、戀人、戒指信物與婚禮功能。',
          onTap: () => _comingSoon(context, '親密關係'),
        ),
      ],
    );
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({required this.authService, super.key});

  final AuthService? authService;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  PlayerProfile? _profile;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final service = widget.authService;
    if (service == null) return;
    try {
      final session = await service.restoreSession();
      if (session == null) return;
      final profile = await service.fetchCurrentProfile();
      if (mounted) setState(() => _profile = profile);
    } catch (_) {}
  }

  Future<void> _openAuth() async {
    final profile = await Navigator.of(context).push<PlayerProfile>(
      MaterialPageRoute(builder: (_) => AuthPage(authService: widget.authService)),
    );
    if (profile != null && mounted) setState(() => _profile = profile);
  }

  Future<void> _signOut() async {
    final service = widget.authService;
    if (service == null) return;
    setState(() => _loading = true);
    try {
      await service.signOut();
      if (mounted) setState(() => _profile = null);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('登出遇到連線問題，請稍後再試。')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _SectionTitle(title: '我的 StarJoy', subtitle: '帳號、資產與個人設定'),
        const SizedBox(height: 12),
        Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: profile == null ? _openAuth : null,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    child: const Icon(Icons.person_rounded, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile?.displayName ?? '訪客玩家',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(profile == null ? '登入或建立 StarJoy 帳號' : 'Lv.${profile.level} · StarJoy 玩家'),
                      ],
                    ),
                  ),
                  if (_loading)
                    const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  else
                    Icon(profile == null ? Icons.chevron_right_rounded : Icons.verified_user_outlined),
                ],
              ),
            ),
          ),
        ),
        if (profile == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FilledButton.icon(
              onPressed: widget.authService == null ? null : _openAuth,
              icon: const Icon(Icons.login_rounded),
              label: const Text('登入／註冊'),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton.icon(
              onPressed: _loading ? null : _signOut,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('登出'),
            ),
          ),
        _InfoCard(
          icon: Icons.account_balance_wallet_rounded,
          color: const Color(0xFFDA9A42),
          title: '我的錢包',
          description: '金幣、儲值、消費與收益明細。',
          onTap: () => _comingSoon(context, '我的錢包'),
        ),
        _InfoCard(
          icon: Icons.inventory_2_rounded,
          color: const Color(0xFF7657D5),
          title: '背包與禮物',
          description: '查看收到的禮物、道具與裝扮。',
          onTap: () => _comingSoon(context, '背包與禮物'),
        ),
        _InfoCard(
          icon: Icons.shield_rounded,
          color: const Color(0xFF4F9C91),
          title: '安全與設定',
          description: '隱私、檢舉、封鎖、申訴與帳號安全。',
          onTap: () => _comingSoon(context, '安全與設定'),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
        )),
        const SizedBox(height: 4),
        Text(subtitle, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Colors.black54,
        )),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.13),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: color.withValues(alpha: 0.13),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: const TextStyle(color: Colors.black54, height: 1.4),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.black45),
            ],
          ),
        ),
      ),
    );
  }
}

void _comingSoon(BuildContext context, String feature) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(feature),
      content: const Text(
        '這個功能已列入 StarJoy 開發架構，目前尚未接上正式服務。後續會逐步完成，不會以假資料冒充真實功能。',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('知道了'),
        ),
      ],
    ),
  );
}
