import 'package:flutter/material.dart';

import '../models/attendance_models.dart';
import '../services/attendance_store.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.store,
    required this.onTakeAttendance,
    required this.onOpenCourse,
  });

  final AttendanceStore store;
  final VoidCallback onTakeAttendance;
  final ValueChanged<String> onOpenCourse;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = DateTime.now();
    final todayKey = formatDateKey(today);

    final todayRecords = store.records.where((r) => r.dateKey == todayKey).toList();
    final presentToday = todayRecords
        .where((r) => r.status == AttendanceStatus.present || r.status == AttendanceStatus.late)
        .length;
    final todayRate = todayRecords.isEmpty ? 0.0 : (presentToday / todayRecords.length) * 100;

    final lowAttendanceStudents = store.students
        .where((s) => store.getStudentOverallPercentage(s.id) < 75.0)
        .toList();

    return CustomScrollView(
      slivers: [
        SliverAppBar.large(
          title: const Text('Attendance'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.icon(
                onPressed: onTakeAttendance,
                icon: const Icon(Icons.fact_check_outlined, size: 18),
                label: const Text('Take Roll'),
              ),
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _TodayBanner(
                todayKey: todayKey,
                totalStudents: store.students.length,
                totalCourses: store.courses.length,
                todayRate: todayRate,
                markedCount: todayRecords.length,
              ),
              const SizedBox(height: 20),
              Text(
                'Today\'s Courses',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              ...store.courses.map((course) {
                final summary = store.getCourseSummary(course.id, today);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => onOpenCourse(course.id),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    course.code,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: theme.colorScheme.onPrimaryContainer,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${summary.marked}/${summary.totalStudents} marked',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              course.title,
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${course.instructor} • ${course.schedule}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (summary.marked > 0) ...[
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: summary.attendanceRate / 100,
                                  minHeight: 6,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 12,
                                children: [
                                  _MiniStat(label: 'Present', count: summary.present, color: AttendanceStatus.present.color),
                                  _MiniStat(label: 'Absent', count: summary.absent, color: AttendanceStatus.absent.color),
                                  _MiniStat(label: 'Late', count: summary.late, color: AttendanceStatus.late.color),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
              Text(
                'Low Attendance Alerts (< 75%)',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              if (lowAttendanceStudents.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.verified_outlined, color: AttendanceStatus.present.color),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text('All students are currently above 75% attendance.'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...lowAttendanceStudents.map((student) {
                  final pct = store.getStudentOverallPercentage(student.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AttendanceStatus.absent.color.withValues(alpha: 0.14),
                          child: Text(
                            student.name.substring(0, 1),
                            style: TextStyle(
                              color: AttendanceStatus.absent.color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        title: Text(student.name),
                        subtitle: Text('${student.rollNumber} • ${student.department}'),
                        trailing: Text(
                          '${pct.toStringAsFixed(0)}%',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AttendanceStatus.absent.color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
            ]),
          ),
        ),
      ],
    );
  }
}

class _TodayBanner extends StatelessWidget {
  const _TodayBanner({
    required this.todayKey,
    required this.totalStudents,
    required this.totalCourses,
    required this.todayRate,
    required this.markedCount,
  });

  final String todayKey;
  final int totalStudents;
  final int totalCourses;
  final double todayRate;
  final int markedCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Today • $todayKey',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              markedCount == 0
                  ? 'No roll marked yet today'
                  : '${todayRate.toStringAsFixed(0)}% Present Today',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _BannerChip(icon: Icons.people_outline, label: '$totalStudents Students'),
                const SizedBox(width: 10),
                _BannerChip(icon: Icons.menu_book_outlined, label: '$totalCourses Courses'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerChip extends StatelessWidget {
  const _BannerChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.onSurface),
          const SizedBox(width: 6),
          Text(label, style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.count, required this.color});

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text('$label: $count', style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
