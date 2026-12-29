import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'config/env.dart';
import 'config/theme.dart';
import 'providers/cart_provider.dart';
import 'screens/admin/admin_screen.dart';
import 'screens/customer/home_screen.dart';
import 'services/supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!AppEnv.supabaseUrl.startsWith('YOUR_') &&
      !AppEnv.supabaseAnonKey.startsWith('YOUR_')) {
    await SupabaseService.initialize();
  }

  runApp(const FlutterStoreApp());
}

class FlutterStoreApp extends StatelessWidget {
  const FlutterStoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CartProvider(),
      child: MaterialApp(
        title: AppEnv.storeName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const _RootNavigation(),
      ),
    );
  }
}

class _RootNavigation extends StatelessWidget {
  const _RootNavigation();

  @override
  Widget build(BuildContext context) {
    return HomeScreen(
      onOpenAdmin: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AdminScreen()),
        );
      },
    );
  }
}