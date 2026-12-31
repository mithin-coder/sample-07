import 'package:flutter/material.dart';

import '../models/attendance_models.dart';
import '../services/attendance_store.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key, required this.store});

  final AttendanceStore store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final records = store.records;

    final total = records.length;
    final present = records.where((r) => r.status == AttendanceStatus.present).length;
    final absent = records.where((r) => r.status == AttendanceStatus.absent).length;
    final late = records.where((r) => r.status == AttendanceStatus.late).length;
    final excused = records.where((r) => r.status == AttendanceStatus.excused).length;
    final overallRate = total == 0 ? 0.0 : ((present + late) / total) * 100;

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Overall Attendance', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    '${overallRate.toStringAsFixed(1)}%',
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Across $total recorded entries',
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  _BreakdownRow(status: AttendanceStatus.present, count: present, total: total),
                  const SizedBox(height: 8),
                  _BreakdownRow(status: AttendanceStatus.late, count: late, total: total),
                  const SizedBox(height: 8),
                  _BreakdownRow(status: AttendanceStatus.absent, count: absent, total: total),
                  const SizedBox(height: 8),
                  _BreakdownRow(status: AttendanceStatus.excused, count: excused, total: total),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Course Breakdown',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          ...store.courses.map((course) {
            final courseRecords = records.where((r) => r.courseId == course.id).toList();
            final attended = courseRecords
                .where((r) => r.status == AttendanceStatus.present || r.status == AttendanceStatus.late)
                .length;
            final rate = courseRecords.isEmpty ? 0.0 : (attended / courseRecords.length) * 100;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  title: Text('${course.code} • ${course.title}'),
                  subtitle: Text('${courseRecords.length} records • ${course.instructor}'),
                  trailing: Text(
                    courseRecords.isEmpty ? '—' : '${rate.toStringAsFixed(0)}%',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.status,
    required this.count,
    required this.total,
  });

  final AttendanceStatus status;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : count / total;
    return Row(
      children: [
        SizedBox(width: 72, child: Text(status.label)),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              color: status.color,
              backgroundColor: status.color.withValues(alpha: 0.14),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 32,
          child: Text('$count', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
