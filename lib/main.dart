import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'screens/home_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/account_screen.dart';
import 'screens/add_listing_screen.dart';
import 'screens/auth_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabasePublishableKey);
  runApp(const AqarakApp());
}

class AqarakApp extends StatelessWidget {
  const AqarakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'عقارك',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AqarakColors.petrol,
          primary: AqarakColors.petrol,
          secondary: AqarakColors.gold,
          surface: AqarakColors.ivory,
        ),
        scaffoldBackgroundColor: AqarakColors.ivory,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      // التطبيق كله من اليمين للشمال
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const RootScreen(),
    );
  }
}

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  int tab = 0;

  Future<void> _addListing() async {
    if (supabase.auth.currentUser == null) {
      final ok = await Navigator.push<bool>(
          context, MaterialPageRoute(builder: (_) => const AuthScreen()));
      if (ok != true || !mounted) return;
    }
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const AddListingScreen()));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(key: ValueKey('home$tab')),
      const FavoritesScreen(),
      const AccountScreen(),
    ];
    return Scaffold(
      body: pages[tab],
      floatingActionButton: tab == 0
          ? FloatingActionButton.extended(
              backgroundColor: AqarakColors.gold,
              foregroundColor: Colors.white,
              onPressed: _addListing,
              icon: const Icon(Icons.add_home_work),
              label: const Text('أضف عقارك'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        indicatorColor: AqarakColors.gold.withValues(alpha: 0.35),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), label: 'الرئيسية'),
          NavigationDestination(
              icon: Icon(Icons.favorite_border), label: 'المفضلة'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'حسابي'),
        ],
      ),
    );
  }
}
