import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:flutter_localizations/flutter_localizations.dart' as l10n;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/ads/ads_init.dart';
import 'core/ads/banner_ad_bar.dart';
import 'core/ads/fullscreen_ads.dart';
import 'core/billing/billing.dart';
import 'core/l10n/strings.dart';
import 'core/state/app_state.dart';
import 'features/home_page.dart';
import 'features/settings_page.dart';
import 'features/ui.dart';

final _router = GoRouter(
  initialLocation: '/home',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _Shell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/home', builder: (_, _) => const HomePage()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
        ]),
      ],
    ),
  ],
);

class ResumeApp extends ConsumerStatefulWidget {
  const ResumeApp({super.key});

  @override
  ConsumerState<ResumeApp> createState() => _ResumeAppState();
}

class _ResumeAppState extends ConsumerState<ResumeApp>
    with WidgetsBindingObserver {
  DateTime? _backgroundAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Consent then ads SDK, awaited inside AdsInit; never blocks launch.
    AdsInit.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _backgroundAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final at = _backgroundAt;
      _backgroundAt = null;
      if (at != null) {
        // App-open only on a warm resume, never on cold start.
        FullscreenAds.maybeShowAppOpen(DateTime.now().difference(at));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(appStateProvider);
    final pro = ref.watch(billingProvider).pro;
    AdsInit.pro = pro;
    final lang = appState.lang;
    return MaterialApp.router(
      title: Strings.of(lang, 'appName'),
      debugShowCheckedModeBanner: false,
      theme: appTheme(lang),
      locale: Locale(lang),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        l10n.GlobalWidgetsLocalizations.delegate,
        cupertino.GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: _router,
      builder: (context, child) {
        if (!appState.onboarded) {
          return Directionality(
            textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            child: const OnboardingPage(),
          );
        }
        return child ?? const SizedBox.shrink();
      },
    );
  }
}

class _Shell extends ConsumerWidget {
  const _Shell({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pro = ref.watch(billingProvider).pro;
    return Scaffold(
      body: SafeArea(bottom: false, child: shell),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Banner fully above the compact bottom bar; collapses to
          // nothing when unfilled or Pro.
          if (!pro) const BannerAdBar(),
          NavigationBar(
            height: 62,
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (i) => shell.goBranch(i),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home, size: 28),
                label: context.tr('home'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.settings, size: 28),
                label: context.tr('settings'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
