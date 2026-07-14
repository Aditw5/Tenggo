import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/local_notification_service.dart';
import '../../../shared/widgets/app_notice.dart';
import '../../ai_assistant/presentation/ai_assistant_page.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../documents/presentation/screens/document_list_page.dart';
import '../../settings/presentation/settings_page.dart';
import '../../settings/data/notification_repository.dart';
import '../../subscriptions/presentation/screens/subscription_list_page.dart';
import 'dashboard_page.dart';

class MainNavigationPage extends ConsumerStatefulWidget {
  const MainNavigationPage({super.key});

  @override
  ConsumerState<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends ConsumerState<MainNavigationPage> {
  int _index = 0;
  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<RemoteMessage>? _foregroundMessageSubscription;

  final _pages = const [
    DashboardPage(),
    DocumentListPage(),
    SubscriptionListPage(),
    AiAssistantPage(),
    SettingsPage(),
  ];

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_registerDevice);
    _tokenRefreshSubscription = FirebaseMessaging.instance.onTokenRefresh
        .listen(_registerRefreshedToken);
    _foregroundMessageSubscription = FirebaseMessaging.onMessage.listen((
      message,
    ) {
      if (!mounted) return;
      unawaited(LocalNotificationService.showRemoteMessage(message));
      final notification = message.notification;
      final text = [
        notification?.title,
        notification?.body,
      ].whereType<String>().where((value) => value.isNotEmpty).join(' - ');
      showSuccessNotice(
        context,
        text.isEmpty ? 'Pengingat Tenggo diterima.' : text,
      );
    });
  }

  @override
  void dispose() {
    _tokenRefreshSubscription?.cancel();
    _foregroundMessageSubscription?.cancel();
    super.dispose();
  }

  Future<void> _registerDevice() async {
    final authToken = ref.read(authControllerProvider).token;
    if (authToken == null) return;
    try {
      await ref
          .read(notificationRepositoryProvider)
          .registerDeviceToken(authToken);
    } catch (_) {
      // The user can retry and inspect permission errors from Profile > Pengingat.
    }
  }

  Future<void> _registerRefreshedToken(String fcmToken) async {
    final authToken = ref.read(authControllerProvider).token;
    if (authToken == null) return;
    try {
      await ref
          .read(notificationRepositoryProvider)
          .registerToken(authToken, fcmToken);
    } catch (_) {
      // A later app launch retries registration.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: _FloatingNavigationBar(
            selectedIndex: _index,
            onSelected: (value) => setState(() => _index = value),
          ),
        ),
      ),
    );
  }
}

class _FloatingNavigationBar extends StatelessWidget {
  const _FloatingNavigationBar({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _items = [
    _NavItem(
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
      label: 'Dashboard',
    ),
    _NavItem(
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2,
      label: 'Dokumen',
    ),
    _NavItem(
      icon: Icons.subscriptions_outlined,
      selectedIcon: Icons.subscriptions,
      label: 'Langganan',
    ),
    _NavItem(
      icon: Icons.smart_toy_outlined,
      selectedIcon: Icons.smart_toy,
      label: 'AI',
    ),
    _NavItem(
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      label: 'Profil',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: 88,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(36),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.18),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Row(
        children: [
          for (var index = 0; index < _items.length; index++)
            Expanded(
              child: _NavigationItemButton(
                item: _items[index],
                selected: selectedIndex == index,
                onTap: () => onSelected(index),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class _NavigationItemButton extends StatelessWidget {
  const _NavigationItemButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final active = colors.primary;
    final inactive = colors.onSurfaceVariant;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: selected ? 60 : 42,
              height: 42,
              decoration: BoxDecoration(
                color: selected
                    ? active.withValues(alpha: 0.11)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(
                selected ? item.selectedIcon : item.icon,
                color: selected ? active : inactive,
                size: 28,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? active : inactive,
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                height: 1,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: selected ? 5 : 0,
              height: 5,
              decoration: BoxDecoration(color: active, shape: BoxShape.circle),
            ),
          ],
        ),
      ),
    );
  }
}
