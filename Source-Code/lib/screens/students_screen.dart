import 'package:flutter/material.dart';

import '../models/attendance_models.dart';
import '../services/attendance_store.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key, required this.store});

  final AttendanceStore store;

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  String _searchQuery = '';
  String _departmentFilter = 'ALL';

  Future<void> _showAddStudentDialog() async {
    final nameCtrl = TextEditingController();
    final rollCtrl = TextEditingController();
    final deptCtrl = TextEditingController(text: 'CS');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Student'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name'),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: rollCtrl,
              decoration: const InputDecoration(labelText: 'Roll Number (e.g. 22CS042)'),
              textCapitalization: TextCapitalization.characters,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: deptCtrl,
              decoration: const InputDecoration(labelText: 'Department (e.g. CS, IT, ECE)'),
              textCapitalization: TextCapitalization.characters,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add')),
        ],
      ),
    );

    if (confirmed == true && nameCtrl.text.trim().isNotEmpty && rollCtrl.text.trim().isNotEmpty) {
      await widget.store.addStudent(
        name: nameCtrl.text,
        rollNumber: rollCtrl.text,
        department: deptCtrl.text.isEmpty ? 'CS' : deptCtrl.text,
      );
    }
  }

  void _showStudentHistory(Student student) {
    final records = widget.store.getStudentRecords(student.id);
    final pct = widget.store.getStudentOverallPercentage(student.id);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(student.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              '${student.rollNumber} • ${student.department} • Overall ${pct.toStringAsFixed(0)}%',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 14),
            if (records.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text('No attendance records yet.'),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: records.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final record = records[index];
                    final course = widget.store.getCourseById(record.courseId);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(record.status.icon, color: record.status.color),
                      title: Text(course != null ? '${course.code} • ${course.title}' : record.courseId),
                      subtitle: Text(record.dateKey),
                      trailing: Text(
                        record.status.label,
                        style: TextStyle(color: record.status.color, fontWeight: FontWeight.w600),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final departments = {'ALL', ...widget.store.students.map((s) => s.department)}.toList();

    final filtered = widget.store.students.where((s) {
      final matchesDept = _departmentFilter == 'ALL' || s.department == _departmentFilter;
      if (!matchesDept) return false;
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return s.name.toLowerCase().contains(q) || s.rollNumber.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Students')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddStudentDialog,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Student'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search students...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: departments.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final dept = departments[index];
                return ChoiceChip(
                  label: Text(dept),
                  selected: _departmentFilter == dept,
                  onSelected: (_) => setState(() => _departmentFilter = dept),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final student = filtered[index];
                final pct = widget.store.getStudentOverallPercentage(student.id);
                final color = pct >= 75
                    ? AttendanceStatus.present.color
                    : pct >= 60
                        ? AttendanceStatus.late.color
                        : AttendanceStatus.absent.color;

                return Card(
                  child: ListTile(
                    onTap: () => _showStudentHistory(student),
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.secondaryContainer,
                      child: Text(student.name.substring(0, 1)),
                    ),
                    title: Text(student.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${student.rollNumber} • ${student.department}'),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${pct.toStringAsFixed(0)}%',
                        style: TextStyle(color: color, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
