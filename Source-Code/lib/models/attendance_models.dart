import 'package:flutter/material.dart';

enum AttendanceStatus {
  present('Present', 'P', Color(0xFF1B8A5A), Icons.check_circle_outline),
  absent('Absent', 'A', Color(0xFFD32F2F), Icons.cancel_outlined),
  late('Late', 'L', Color(0xFFED6C02), Icons.schedule_outlined),
  excused('Excused', 'E', Color(0xFF0288D1), Icons.verified_outlined);

  const AttendanceStatus(this.label, this.shortCode, this.color, this.icon);

  final String label;
  final String shortCode;
  final Color color;
  final IconData icon;
}

class Student {
  const Student({
    required this.id,
    required this.name,
    required this.rollNumber,
    required this.department,
  });

  final String id;
  final String name;
  final String rollNumber;
  final String department;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'rollNumber': rollNumber,
        'department': department,
      };

  factory Student.fromJson(Map<String, dynamic> json) => Student(
        id: json['id'] as String,
        name: json['name'] as String,
        rollNumber: json['rollNumber'] as String,
        department: json['department'] as String,
      );
}

class Course {
  const Course({
    required this.id,
    required this.code,
    required this.title,
    required this.instructor,
    required this.schedule,
  });

  final String id;
  final String code;
  final String title;
  final String instructor;
  final String schedule;

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'title': title,
        'instructor': instructor,
        'schedule': schedule,
      };

  factory Course.fromJson(Map<String, dynamic> json) => Course(
        id: json['id'] as String,
        code: json['code'] as String,
        title: json['title'] as String,
        instructor: json['instructor'] as String,
        schedule: json['schedule'] as String,
      );
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.courseId,
    required this.studentId,
    required this.dateKey,
    required this.status,
    this.note = '',
  });

  final String id;
  final String courseId;
  final String studentId;
  final String dateKey; // YYYY-MM-DD
  final AttendanceStatus status;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'studentId': studentId,
        'dateKey': dateKey,
        'status': status.name,
        'note': note,
      };

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) => AttendanceRecord(
        id: json['id'] as String,
        courseId: json['courseId'] as String,
        studentId: json['studentId'] as String,
        dateKey: json['dateKey'] as String,
        status: AttendanceStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => AttendanceStatus.present,
        ),
        note: (json['note'] as String?) ?? '',
      );
}

class AttendanceSummary {
  const AttendanceSummary({
    this.present = 0,
    this.absent = 0,
    this.late = 0,
    this.excused = 0,
    this.totalStudents = 0,
  });

  final int present;
  final int absent;
  final int late;
  final int excused;
  final int totalStudents;

  int get marked => present + absent + late + excused;
  int get unmarked => (totalStudents - marked).clamp(0, totalStudents);

  double get attendanceRate {
    if (marked == 0) return 0;
    return ((present + late) / marked) * 100;
  }
}

String formatDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}
