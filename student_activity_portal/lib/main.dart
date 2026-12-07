import 'package:flutter/material.dart';

import 'presentation/pages/activities/activity_list_page.dart';
import 'presentation/pages/notifications/notification_list_page.dart';
import 'presentation/pages/students/student_list_page.dart';

void main() {
  runApp(const StudentActivityPortalApp());
}

class StudentActivityPortalApp extends StatelessWidget {
  const StudentActivityPortalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Student Activity Portal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const MainNavigationPage(),
    );
  }
}

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _currentIndex = 0;

  late final List<Widget> _pages = [
    ActivityListPage(onOpenDrawer: _openDrawer),
    StudentListPage(onOpenDrawer: _openDrawer),
    NotificationListPage(onOpenDrawer: _openDrawer),
  ];

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      body: IndexedStack(index: _currentIndex, children: _pages),
      drawer: Drawer(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Student Activity Portal',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => _selectTab(0),
                  icon: const Icon(Icons.event_note),
                  label: const Text('Hoạt động'),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () => _selectTab(1),
                  icon: const Icon(Icons.people),
                  label: const Text('Sinh viên'),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () => _selectTab(2),
                  icon: const Icon(Icons.notifications),
                  label: const Text('Thông báo'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
