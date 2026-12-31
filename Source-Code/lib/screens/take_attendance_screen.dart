import 'package:flutter/material.dart';

import '../models/attendance_models.dart';
import '../services/attendance_store.dart';

class TakeAttendanceScreen extends StatefulWidget {
  const TakeAttendanceScreen({
    super.key,
    required this.store,
    this.initialCourseId,
  });

  final AttendanceStore store;
  final String? initialCourseId;

  @override
  State<TakeAttendanceScreen> createState() => _TakeAttendanceScreenState();
}

class _TakeAttendanceScreenState extends State<TakeAttendanceScreen> {
  late String _selectedCourseId;
  DateTime _selectedDate = DateTime.now();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedCourseId = widget.initialCourseId ??
        (widget.store.courses.isNotEmpty ? widget.store.courses.first.id : '');
  }

  @override
  void didUpdateWidget(covariant TakeAttendanceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCourseId != null &&
        widget.initialCourseId != oldWidget.initialCourseId) {
      _selectedCourseId = widget.initialCourseId!;
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final courses = widget.store.courses;
    if (courses.isEmpty) {
      return const Center(child: Text('No courses available.'));
    }

    if (!courses.any((c) => c.id == _selectedCourseId)) {
      _selectedCourseId = courses.first.id;
    }

    final summary = widget.store.getCourseSummary(_selectedCourseId, _selectedDate);
    final filteredStudents = widget.store.students.where((s) {
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return s.name.toLowerCase().contains(q) || s.rollNumber.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Take Attendance'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await widget.store.markAllPresent(_selectedCourseId, _selectedDate);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Marked all students present')),
                );
              }
            },
            icon: const Icon(Icons.done_all, size: 18),
            label: const Text('All Present'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCourseId,
                    decoration: const InputDecoration(
                      labelText: 'Course',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: courses
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text('${c.code} • ${c.title}', overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _selectedCourseId = value);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text(formatDateKey(_selectedDate)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by name or roll number...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _SummaryPill(label: 'P: ${summary.present}', color: AttendanceStatus.present.color),
                _SummaryPill(label: 'A: ${summary.absent}', color: AttendanceStatus.absent.color),
                _SummaryPill(label: 'L: ${summary.late}', color: AttendanceStatus.late.color),
                _SummaryPill(label: 'E: ${summary.excused}', color: AttendanceStatus.excused.color),
                Text(
                  '${summary.unmarked} left',
                  style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              itemCount: filteredStudents.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final student = filteredStudents[index];
                final record = widget.store.getRecord(_selectedCourseId, student.id, _selectedDate);

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                student.name,
                                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${student.rollNumber} • ${student.department}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Wrap(
                          spacing: 6,
                          children: AttendanceStatus.values.map((status) {
                            final selected = record?.status == status;
                            return ChoiceChip(
                              label: Text(status.shortCode),
                              selected: selected,
                              selectedColor: status.color.withValues(alpha: 0.2),
                              labelStyle: TextStyle(
                                color: selected ? status.color : theme.colorScheme.onSurfaceVariant,
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                              ),
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) => widget.store.markAttendance(
                                courseId: _selectedCourseId,
                                studentId: student.id,
                                date: _selectedDate,
                                status: status,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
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

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}
