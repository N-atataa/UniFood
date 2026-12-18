import 'package:material_ui/material_ui.dart';

import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';

class AdminProfileScreen extends StatelessWidget {
  AdminProfileScreen({super.key});

  final UserService _userService = UserService();
  final AuthService _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Profile')),
      body: StreamBuilder<UserModel?>(
        stream: _userService.watchCurrentUser(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('No signed-in admin profile.'));
          }

          final admin = snapshot.data!;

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
                      '${admin.email}\nPhone: ${admin.phoneNo}\nRole: ${admin.role} • Status: ${admin.accountStatus}',
                    ),
                    isThreeLine: true,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await _authService.logout();
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Log Out'),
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