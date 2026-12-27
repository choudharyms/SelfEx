// main.dart — SelfEx app entry point
// REQUIREMENTS.md §5: Technical Stack Requirements (Supabase, Riverpod)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/upload/domain/models/chunk_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait for MVP — landscape will be enabled post-MVP
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // System UI overlay style — full-screen immersive feel
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  try {
    // Initialize Hive for local chunk queue persistence
    await Hive.initFlutter();
    Hive.registerAdapter(ChunkModelAdapter());
    Hive.registerAdapter(UploadStateAdapter());

    // Initialize Supabase from compile-time environment (--dart-define-from-file=env.json)
    if (!AppConfig.hasSupabaseConfig) {
      debugPrint(
        'Missing SUPABASE_URL or SUPABASE_PUBLISHABLE_KEY. '
        'Pass --dart-define-from-file=env.json when running or building.',
      );
    } else {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabasePublishableKey,
      );
    }
  } catch (e, stack) {
    debugPrint('Initialization error: $e\n$stack');
  }

  // Fire-and-forget manual cleanup for previously soft-deleted/orphaned storage
  _runOrphanCleanup();

  runApp(
    const ProviderScope(
      child: SelfexApp(),
    ),
  );
}

class SelfexApp extends ConsumerWidget {
  const SelfexApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'SelfEx',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}

/// Background cleanup to wipe left-over data from previous soft-deletes
Future<void> _runOrphanCleanup() async {
  try {
    // Wait a brief moment for session restore
    await Future.delayed(const Duration(seconds: 3));
    if (!AppConfig.hasSupabaseConfig) return;
    final supabase = Supabase.instance.client;
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;

    debugPrint('[Cleanup] Starting manual orphaned data cleanup...');

    // 1. Hard delete all softly-deleted memories for this user
    await supabase.from('memories').delete().eq('is_deleted', true).eq('uid', uid);

    // 2. Clean up orphaned storage folders
    final bucket = supabase.storage.from('vault');
    final folderPath = 'users/$uid/chunks';
    final items = await bucket.list(path: folderPath);

    for (final folder in items) {
      if (folder.name.isEmpty || folder.name.contains('.')) continue; // ignore files
      final memoryId = folder.name;

      // Check if memory still exists in DB
      final response = await supabase.from('memories').select('id').eq('id', memoryId).maybeSingle();

      if (response == null) {
        // It's orphaned! Wipe its contents
        final files = await bucket.list(path: '$folderPath/$memoryId');
        if (files.isNotEmpty) {
          final pathsToRemove = files.map((f) => '$folderPath/$memoryId/${f.name}').toList();
          await bucket.remove(pathsToRemove);
          debugPrint('[Cleanup] Wiped orphaned folder: $memoryId');
        }
      }
    }
    debugPrint('[Cleanup] Manual cleanup completed successfully!');
  } catch (e) {
    debugPrint('[Cleanup] Error during manual cleanup: $e');
  }
}
