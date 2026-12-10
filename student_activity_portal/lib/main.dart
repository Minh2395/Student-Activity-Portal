import 'package:flutter/material.dart';

import 'business/providers/auth_provider.dart';
import 'data/datasources/local/db_helper.dart';
import 'presentation/pages/activities/activity_list_page.dart';
import 'presentation/pages/auth/login_page.dart';
import 'presentation/pages/notifications/notification_list_page.dart';
import 'presentation/pages/students/student_list_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  DbHelper.ensureFfiInitialized();
  await AuthProvider.instance.tryAutoLogin();
  runApp(const StudentActivityPortalApp());
}

class StudentActivityPortalApp extends StatelessWidget {
  const StudentActivityPortalApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = AuthProvider.instance.isAuthenticated;

    return MaterialApp(
      title: 'Student Activity Portal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: isLoggedIn ? const MainNavigationPage() : const LoginPage(),
    );
  }
}

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _currentIndex = 0;

  Future<void> _handleLogout() async {
    await AuthProvider.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AuthProvider.instance,
      builder: (context, _) {
        final auth = AuthProvider.instance;
        final isAdmin = auth.isAdmin;

        final pages = <Widget>[
          const ActivityListPage(),
          if (isAdmin) const StudentListPage(),
          const NotificationListPage(),
        ];

        final navItems = <BottomNavigationBarItem>[
          const BottomNavigationBarItem(
            icon: Icon(Icons.event_note),
            label: 'Activities',
          ),
          if (isAdmin)
            const BottomNavigationBarItem(
              icon: Icon(Icons.people),
              label: 'Students',
            ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.notifications),
            label: 'Notifications',
          ),
        ];

        final safeIndex = _currentIndex < pages.length ? _currentIndex : 0;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              auth.currentUser != null
                  ? '${auth.currentUser!.fullName} (${auth.currentUser!.role})'
                  : 'Student Activity Portal',
              style: const TextStyle(fontSize: 16),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                tooltip: 'Logout',
                onPressed: _handleLogout,
              ),
            ],
          ),
          body: IndexedStack(index: safeIndex, children: pages),
          bottomNavigationBar: navItems.length > 1
              ? BottomNavigationBar(
                  currentIndex: safeIndex,
                  onTap: (index) => setState(() => _currentIndex = index),
                  items: navItems,
                )
              : null,
        );
      },
    );
  }
}
