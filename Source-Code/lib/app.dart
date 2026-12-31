import 'package:flutter/material.dart';

import 'screens/dashboard_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/students_screen.dart';
import 'screens/take_attendance_screen.dart';
import 'services/attendance_store.dart';
import 'theme/app_theme.dart';

class AttendanceApp extends StatefulWidget {
  const AttendanceApp({super.key});

  @override
  State<AttendanceApp> createState() => _AttendanceAppState();
}

class _AttendanceAppState extends State<AttendanceApp> {
  final AttendanceStore _store = AttendanceStore();
  int _selectedIndex = 0;
  String? _selectedCourseId;

  @override
  void initState() {
    super.initState();
    _store.load();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Attendance Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: AnimatedBuilder(
        animation: _store,
        builder: (context, _) {
          if (!_store.isLoaded) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final destinations = <Widget>[
            DashboardScreen(
              store: _store,
              onTakeAttendance: () => setState(() => _selectedIndex = 1),
              onOpenCourse: (courseId) => setState(() {
                _selectedCourseId = courseId;
                _selectedIndex = 1;
              }),
            ),
            TakeAttendanceScreen(
              store: _store,
              initialCourseId: _selectedCourseId,
            ),
            StudentsScreen(store: _store),
            ReportsScreen(store: _store),
          ];

          return Scaffold(
            body: IndexedStack(index: _selectedIndex, children: destinations),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) => setState(() => _selectedIndex = index),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.fact_check_outlined),
                  selectedIcon: Icon(Icons.fact_check),
                  label: 'Mark',
                ),
                NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people),
                  label: 'Students',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(Icons.bar_chart),
                  label: 'Reports',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
