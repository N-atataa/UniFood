import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'screens/welcome_screen.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'theme/unifood_theme.dart';
import 'models/user_model.dart';
import 'services/auth_service.dart';
import 'services/user_service.dart';
import 'screens/auth/customer_login_screen.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/customer/home_discovery_screen.dart';
import 'screens/vendor/vendor_home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  var showWelcome = false;
  try {
    final preferences = await SharedPreferences.getInstance();
    showWelcome = preferences.getBool(welcomePreference) != true;
  } catch (_) {
    // Local preference storage must not block authentication.
  }
  runApp(MyApp(showWelcome: showWelcome));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.showWelcome = false});
  final bool showWelcome;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final AuthService _authService = AuthService();

  late final Stream<User?> _authStream;

  late bool _welcome = widget.showWelcome;
  bool _registrationInProgress = false;

  @override
  void initState() {
    super.initState();
    _authStream = _authService.authStateChanges;
  }

  void _setRegistrationBusy(bool value) {
    if (!mounted) return;

    setState(() => _registrationInProgress = value);
  }

  Widget _buildLoginApp() {
    return _buildApp(
      appKey: 'signed-out',
      home: CustomerLoginScreen(
        onRegistrationBusyChanged: _setRegistrationBusy,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_welcome) {
      return _buildApp(
        appKey: 'welcome',
        home: WelcomeScreen(onContinue: () => setState(() => _welcome = false)),
      );
    }
    return StreamBuilder<User?>(
      stream: _authStream,
      builder: (context, snapshot) {
        // Keep the registration screen mounted until
        // Firebase Authentication and profile creation finish.
        if (_registrationInProgress) {
          return _buildLoginApp();
        }

        if (snapshot.hasError) {
          return _buildApp(
            appKey: 'auth-error',
            home: const AccessStatusScreen(
              message: 'Unable to verify authentication.',
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildApp(appKey: 'auth-loading', home: const LoadingScreen());
        }

        final user = snapshot.data;

        if (user == null) {
          return _buildLoginApp();
        }

        return UserProfileGate(key: ValueKey(user.uid), uid: user.uid);
      },
    );
  }
}

class UserProfileGate extends StatefulWidget {
  const UserProfileGate({super.key, required this.uid});

  final String uid;

  @override
  State<UserProfileGate> createState() => _UserProfileGateState();
}

class _UserProfileGateState extends State<UserProfileGate> {
  final UserService _userService = UserService();

  late final Stream<UserModel?> _profileStream;

  @override
  void initState() {
    super.initState();
    _profileStream = _observeProfile();
  }

  Stream<UserModel?> _observeProfile() async* {
    // Retrieve the profile from the server first.
    yield await _userService.getUserById(widget.uid);

    // Monitor subsequent profile and permission changes.
    yield* _userService.watchUserById(widget.uid);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: _profileStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildApp(
            appKey: '${widget.uid}:profile-error',
            home: const AccessStatusScreen(
              message: 'Unable to retrieve your account profile.',
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildApp(
            appKey: '${widget.uid}:profile-loading',
            home: const LoadingScreen(),
          );
        }

        final profile = snapshot.data;

        if (profile == null) {
          return _buildApp(
            appKey: '${widget.uid}:missing-profile',
            home: const AccessStatusScreen(
              message:
                  'Your account profile is missing. '
                  'Registration recovery is required.',
            ),
          );
        }

        if (profile.canAccessAdminFeatures) {
          return _buildApp(
            appKey: '${widget.uid}:admin',
            home: AdminShell(tutorialUid: widget.uid),
          );
        }

        if (profile.canAccessCustomerFeatures) {
          return _buildApp(
            appKey: '${widget.uid}:customer',
            home: HomeDiscoveryScreen(tutorialUid: widget.uid),
            scaffoldBackground: UfColors.pageBackground,
          );
        }

        if (profile.canAccessVendorFeatures) {
          return _buildApp(
            appKey: '${widget.uid}:vendor',
            home: VendorHomeScreen(tutorialUid: widget.uid),
            scaffoldBackground: UfColors.pageBackground,
          );
        }

        String message = 'Your account does not have access.';

        if (profile.isSuspended) {
          message = 'Your account has been suspended.';
        } else if (profile.isVendor && profile.isPending) {
          message = 'Your vendor account is awaiting approval.';
        } else if (profile.isVendor && profile.isRejected) {
          message = 'Your vendor registration has been rejected.';
        }

        return _buildApp(
          appKey: '${widget.uid}:restricted',
          home: AccessStatusScreen(message: message),
        );
      },
    );
  }
}

MaterialApp _buildApp({
  required String appKey,
  required Widget home,
  Color scaffoldBackground = UfColors.background,
}) {
  return MaterialApp(
    key: ValueKey(appKey),
    title: 'UniFood',
    debugShowCheckedModeBanner: false,
    theme: buildUniFoodTheme(scaffoldBackground: scaffoldBackground),
    home: home,
  );
}

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class AccessStatusScreen extends StatefulWidget {
  const AccessStatusScreen({super.key, required this.message});

  final String message;

  @override
  State<AccessStatusScreen> createState() => _AccessStatusScreenState();
}

class _AccessStatusScreenState extends State<AccessStatusScreen> {
  final AuthService _authService = AuthService();

  bool _isLoggingOut = false;

  Future<void> _logout() async {
    if (_isLoggingOut) return;

    setState(() => _isLoggingOut = true);

    try {
      await _authService.logout();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to log out. Please try again.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('UniFood')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.message, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _isLoggingOut ? null : _logout,
                child: Text(_isLoggingOut ? 'Logging out...' : 'Log Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
