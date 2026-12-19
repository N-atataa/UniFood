import 'package:material_ui/material_ui.dart';

import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';

class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  final UserService _userService = UserService();
  final AuthService _authService = AuthService();

  late final Stream<UserModel?> _userStream;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _userStream = _userService.watchCurrentUser();
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;

    setState(() => _isLoggingOut = true);

    try {
      await _authService.logout();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to log out: $e')));
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Profile')),
      body: StreamBuilder<UserModel?>(
        stream: _userStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final admin = snapshot.data;

          if (admin == null) {
            return const Center(child: Text('No signed-in admin profile.'));
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.admin_panel_settings, size: 36),
                    title: Text(admin.name),
                    subtitle: Text(
                      '${admin.email}\nPhone: ${admin.phoneNo}\nRole: ${admin.role} \u2022 Status: ${admin.accountStatus}',
                    ),
                    isThreeLine: true,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isLoggingOut ? null : _logout,
                    icon: const Icon(Icons.logout),
                    label: Text(_isLoggingOut ? 'Logging out...' : 'Log Out'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
