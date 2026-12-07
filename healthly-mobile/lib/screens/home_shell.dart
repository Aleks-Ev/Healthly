import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../state/notifications_controller.dart';
import 'chat_screen.dart';
import 'documents_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'trends_screen.dart';

/// Каркас после входа: нижнее меню на пять разделов.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late final NotificationsController _notifications;

  @override
  void initState() {
    super.initState();
    // Опрос непрочитанных — только пока пользователь вошёл
    _notifications = context.read<NotificationsController>()..start();
  }

  @override
  void dispose() {
    _notifications.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final pages = <Widget>[
      HomeScreen(onOpenDocuments: () => setState(() => _index = 1)),
      const DocumentsScreen(),
      TrendsScreen(onUpload: () => setState(() => _index = 1)),
      const ChatScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      // IndexedStack сохраняет состояние вкладок (прокрутку, загруженные данные) при переключении
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: s.navHome),
          NavigationDestination(
              icon: const Icon(Icons.description_outlined),
              selectedIcon: const Icon(Icons.description),
              label: s.navDocuments),
          NavigationDestination(icon: const Icon(Icons.show_chart), label: s.navTrends),
          NavigationDestination(
              icon: const Icon(Icons.chat_bubble_outline),
              selectedIcon: const Icon(Icons.chat_bubble),
              label: s.navChat),
          NavigationDestination(
              icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: s.navProfile),
        ],
      ),
    );
  }
}
