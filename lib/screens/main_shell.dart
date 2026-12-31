import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/prayer.dart';
import '../providers/log_provider.dart';
import '../providers/timings_provider.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'qaza_screen.dart';
import 'settings_screen.dart';

/// The frame after login: four pages with a bottom bar, or a side bar when
/// the screen is wide. It also keeps the prayer record up to date.
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.email});

  final String email;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  static const _pages = [
    (label: 'Home', icon: Icons.schedule),
    (label: 'History', icon: Icons.calendar_month),
    (label: 'Qaza', icon: Icons.restore),
    (label: 'Settings', icon: Icons.settings),
  ];

  late final TimingsProvider _timings = context.read();
  late final LogProvider _log = context.read();
  late final Timer _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timings.addListener(_syncMissed);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _onTick());
    // Start after the first frame, because loading changes the providers.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _log.load();
      _timings.load();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _timings.removeListener(_syncMissed);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // For example the user comes back from the phone settings.
    if (state == AppLifecycleState.resumed) {
      _timings.refreshIfNeeded();
      _syncMissed();
    }
  }

  void _onTick() {
    final loadedDay = _timings.today?.date;
    if (loadedDay != null && loadedDay != dayOnly(DateTime.now())) {
      _timings.refreshIfNeeded(); // A new day has started.
    } else {
      _syncMissed();
    }
  }

  void _syncMissed() {
    final today = _timings.today;
    if (today == null || _timings.isLoading) return;
    _log.syncMissed(
      today,
      _timings.tomorrow,
      timesAreExact: _timings.savedOn == null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 600;
    // IndexedStack keeps the scroll position of each page.
    final body = IndexedStack(
      index: _index,
      children: [
        const HomeScreen(),
        const HistoryScreen(),
        const QazaScreen(),
        SettingsScreen(email: widget.email),
      ],
    );

    if (!wide) {
      return Scaffold(
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: [
            for (final page in _pages)
              NavigationDestination(icon: Icon(page.icon), label: page.label),
          ],
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          SafeArea(
            right: false,
            child: LayoutBuilder(
              // The side bar scrolls when the phone is very low in landscape.
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: IntrinsicHeight(
                    child: NavigationRail(
                      selectedIndex: _index,
                      onDestinationSelected: (i) => setState(() => _index = i),
                      labelType: NavigationRailLabelType.all,
                      destinations: [
                        for (final page in _pages)
                          NavigationRailDestination(
                            icon: Icon(page.icon),
                            label: Text(page.label),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}
