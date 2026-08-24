// ============================================================================
// FILE: main.dart
// KAAM: App ko entry point yehi ho. Hive (offline storage) ra Firebase
//       dubai initialize garcha, ani sabai screen lai AppState access
//       dincha Provider package marfat. MaterialApp setup ra theme apply
//       garera SplashScreen bata app start huncha.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_colors.dart';
import 'core/utils/app_state.dart';
import 'core/utils/responsive.dart';
import 'core/utils/hive_service.dart';
import 'core/services/push_notification_service.dart';
import 'core/services/local_notification_service.dart';
import 'screens/splash/splash_screen.dart';

// App-wide key so a push notification banner can be shown from ANYWHERE
// (PushNotificationService's foreground stream) without needing to thread
// a BuildContext all the way down to whichever screen happens to be open.
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

void main() async {
  // Flutter engine ready vaisakepachi matra Hive/Firebase initialize
  // garna milcha, tesaile main() async banayeko ani await garera order
  // maintain gareko: Hive pahile (offline cache ko lagi), Firebase pachi.
  WidgetsFlutterBinding.ensureInitialized();

  // Hive offline database start garne - yo nagarda local cache use
  // garna milne thiyena, internet nabhayeko bela app kaam garne thiyena.
  await HiveService.init();

  // Firebase connect garne - login, register, ra Firestore database ko
  // lagi yo chahincha.
  // FIX: `options:` pass nagarda Firebase ले kun project ho bhanne kura
  // android/ios ko native config bata matra try garcha - yo le Auth/
  // Firestore call haru silently fail/hang garauna sakcha ani UI ma
  // "freeze" jasto dekhincha. firebase_options.dart (FlutterFire CLI
  // le generate gareko) bata explicit options dine le guarantee garcha
  // ki sahi Firebase project (childvaccine-tracker) sanga connect huncha.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Sets up the notification channel used to show a real system popup for
  // foreground pushes (see local_notification_service.dart).
  await LocalNotificationService.initialize();

  // Registers the background/terminated-app message handler for push
  // notifications. MUST be called before runApp() and MUST point at a
  // top-level function (see push_notification_service.dart) - this is a
  // hard FCM requirement, not a style choice.
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // FIX (session should stay logged in until explicit logout): on the web,
  // Firebase Auth can default to SESSION persistence (cleared when the
  // browser tab closes) depending on the SDK/browser. Explicitly setting
  // LOCAL persistence guarantees the admin/officer stays logged in across
  // browser restarts, matching what already happens automatically on
  // Android/iOS. This is a web-only API - calling it on mobile is a no-op
  // there, so it's guarded with kIsWeb to avoid any platform issues.
  if (kIsWeb) {
    await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
  }

  runApp(const ChildVaccineApp());
}

class ChildVaccineApp extends StatelessWidget {
  const ChildVaccineApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      // Pura app ko lagi ek matra AppState instance - jaha pani access
      // garna milcha context.watch<AppState>() ya context.read<AppState>().
      create: (_) => AppState()..loadLanguagePreference(),
      // _ResponsiveBootstrap MaterialApp ko UPAR rakheko kina ki yo le
      // MediaQuery (screen size/orientation) read garna sakcha MaterialApp
      // le aafno theme banaunu bhanda PAHILE. MaterialApp ko `builder`
      // callback yo kaam ko lagi late huncha - tyo `theme:` already
      // first frame ko lagi calculate vaisake pachi run huncha, jasle
      // AppBar title, button text scale nahuna dincha.
      child: const _ResponsiveBootstrap(),
    );
  }
}

class _ResponsiveBootstrap extends StatefulWidget {
  const _ResponsiveBootstrap();

  @override
  State<_ResponsiveBootstrap> createState() => _ResponsiveBootstrapState();
}

class _ResponsiveBootstrapState extends State<_ResponsiveBootstrap> {
  @override
  void initState() {
    super.initState();
    // Foreground push notifications don't show a system tray banner on
    // Android by default - this listens for them and shows an in-app
    // SnackBar instead, from anywhere in the app, via the global key.
    PushNotificationService.onForegroundMessage.listen((message) {
      final title = message.notification?.title;
      final body = message.notification?.body;
      if (title == null && body == null) return;

      // Real OS-level popup (status bar), same category as any other app's
      // notification - this is what makes it feel "real" instead of just
      // an in-app banner that disappears when you leave the screen.
      LocalNotificationService.show(title: title, body: body);

      rootScaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          backgroundColor: AppColors.primaryBlue,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null) Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              if (body != null) Text(body, style: const TextStyle(color: Colors.white)),
            ],
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    // MediaQuery yaha available cha kina ki yo OS/window binding bata
    // aaucha, MaterialApp bata hoina - tesaile yo sabse pahilo safe
    // point ho screen size read garna ra Responsive helper initialize
    // garna.
    Responsive.init(context);

    return MaterialApp(
      title: 'बाल खोप ट्र्याकर',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      theme: AppTheme.build(),
      // builder le OS ko text-scale setting clamp garcha ani har
      // MediaQuery change (rotation, split screen, foldable unfold) ma
      // Responsive.init() re-run garcha - first frame matra hoina, sabai
      // time sync ma rakhna.
      builder: (context, child) {
        Responsive.init(context);

        final clampedTextScale = MediaQuery.of(context).textScaler.clamp(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.25,
            );

        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: clampedTextScale),
          child: child!,
        );
      },
      home: const SplashScreen(),
    );
  }
}
