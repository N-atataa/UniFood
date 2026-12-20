import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'models/user_model.dart';
import 'services/auth_service.dart';
import 'services/user_service.dart';
import 'screens/admin/admin_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  debugPrint('Firebase initialized for administrator testing');

  runApp(const AdminTestApp());
}

class AdminTestApp extends StatelessWidget {
  const AdminTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UniFood Admin Test',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const AdminTestAuthGate(),
    );
  }
}

// Monitor Firebase authentication state.

class AdminTestAuthGate extends StatefulWidget {
  const AdminTestAuthGate({super.key});

  @override
  State<AdminTestAuthGate> createState() => _AdminTestAuthGateState();
}

class _AdminTestAuthGateState extends State<AdminTestAuthGate> {
  final AuthService _authService = AuthService();

  late final Stream<User?> _authStream;

  @override
  void initState() {
    super.initState();
    _authStream = _authService.authStateChanges;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AdminTestAccessScreen(
            message: 'Authentication error: ${snapshot.error}',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          return const AdminTestLoginScreen();
        }

        return AdminTestProfileGate(key: ValueKey(user.uid), uid: user.uid);
      },
    );
  }
}

// Monitor the authenticated user's Firestore profile.

class AdminTestProfileGate extends StatefulWidget {
  const AdminTestProfileGate({super.key, required this.uid});

  final String uid;

  @override
  State<AdminTestProfileGate> createState() => _AdminTestProfileGateState();
}

class _AdminTestProfileGateState extends State<AdminTestProfileGate> {
  final UserService _userService = UserService();

  late final Stream<UserModel?> _profileStream;

  @override
  void initState() {
    super.initState();
    _profileStream = _userService.watchUserById(widget.uid);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: _profileStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AdminTestAccessScreen(
            message: 'Profile error: ${snapshot.error}',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final profile = snapshot.data;

        if (profile == null) {
          return const AdminTestAccessScreen(
            message: 'No Firestore user profile found.',
          );
        }

        if (!profile.canAccessAdminFeatures) {
          return const AdminTestAccessScreen(
            message: 'This account does not have administrator access.',
          );
        }

        return const AdminShell();
      },
    );
  }
}

// Temporary login screen for administrator testing only.

class AdminTestLoginScreen extends StatefulWidget {
  const AdminTestLoginScreen({super.key});

  @override
  State<AdminTestLoginScreen> createState() => _AdminTestLoginScreenState();
}

class _AdminTestLoginScreenState extends State<AdminTestLoginScreen> {
  final AuthService _authService = AuthService();

  final TextEditingController _emailController = TextEditingController();

  final TextEditingController _passwordController = TextEditingController();

  bool _isBusy = false;
  bool _obscurePassword = true;

  String? _errorMessage;

  Future<void> _login() async {
    if (_isBusy) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your email and password.';
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    try {
      await _authService.login(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.message ?? 'Authentication failed.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Login failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('UniFood Admin Test')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.admin_panel_settings, size: 64),
                const SizedBox(height: 16),
                Text(
                  'Administrator Login',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Temporary testing entry point',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  enabled: !_isBusy,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  enabled: !_isBusy,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (_errorMessage != null) ...[
                  Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                FilledButton(
                  onPressed: _isBusy ? null : _login,
                  child: Text(_isBusy ? 'Signing in...' : 'Sign In'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Display authentication or profile access failures.

class AdminTestAccessScreen extends StatefulWidget {
  const AdminTestAccessScreen({super.key, required this.message});

  final String message;

  @override
  State<AdminTestAccessScreen> createState() => _AdminTestAccessScreenState();
}

class _AdminTestAccessScreenState extends State<AdminTestAccessScreen> {
  final AuthService _authService = AuthService();

  bool _isBusy = false;

  Future<void> _logout() async {
    if (_isBusy) return;

    setState(() => _isBusy = true);

    try {
      await _authService.logout();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Logout failed: $e')));
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Administrator Access')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 64),
              const SizedBox(height: 16),
              Text(widget.message, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _isBusy ? null : _logout,
                child: Text(_isBusy ? 'Logging out...' : 'Log Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
