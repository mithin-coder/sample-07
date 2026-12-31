import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/attendance_models.dart';

class AttendanceStore extends ChangeNotifier {
  static const _studentsKey = 'ams_students_v1';
  static const _coursesKey = 'ams_courses_v1';
  static const _recordsKey = 'ams_records_v1';

  final List<Student> _students = [];
  final List<Course> _courses = [];
  final List<AttendanceRecord> _records = [];
  bool _loaded = false;

  List<Student> get students => List.unmodifiable(_students);
  List<Course> get courses => List.unmodifiable(_courses);
  List<AttendanceRecord> get records => List.unmodifiable(_records);
  bool get isLoaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();

    final studentsJson = prefs.getString(_studentsKey);
    final coursesJson = prefs.getString(_coursesKey);
    final recordsJson = prefs.getString(_recordsKey);

    if (studentsJson == null || coursesJson == null) {
      _seedDemoData();
      await _saveAll(prefs);
    } else {
      _students
        ..clear()
        ..addAll(
          (jsonDecode(studentsJson) as List<dynamic>)
              .map((e) => Student.fromJson(e as Map<String, dynamic>)),
        );
      _courses
        ..clear()
        ..addAll(
          (jsonDecode(coursesJson) as List<dynamic>)
              .map((e) => Course.fromJson(e as Map<String, dynamic>)),
        );
      if (recordsJson != null) {
        _records
          ..clear()
          ..addAll(
            (jsonDecode(recordsJson) as List<dynamic>)
                .map((e) => AttendanceRecord.fromJson(e as Map<String, dynamic>)),
          );
      }
    }

    _loaded = true;
    notifyListeners();
  }

  void _seedDemoData() {
    _courses.addAll(const [
      Course(
        id: 'c1',
        code: 'CS301',
        title: 'Mobile App Development',
        instructor: 'Dr. Priya Nair',
        schedule: 'Mon / Wed / Fri • 09:30 AM',
      ),
      Course(
        id: 'c2',
        code: 'CS304',
        title: 'Database Management Systems',
        instructor: 'Prof. Arjun Mehta',
        schedule: 'Tue / Thu • 11:00 AM',
      ),
      Course(
        id: 'c3',
        code: 'IT208',
        title: 'Software Engineering',
        instructor: 'Dr. Kavita Rao',
        schedule: 'Mon / Thu • 02:00 PM',
      ),
    ]);

    _students.addAll(const [
      Student(id: 's1', name: 'Aarav Sharma', rollNumber: '22CS001', department: 'CS'),
      Student(id: 's2', name: 'Diya Patel', rollNumber: '22CS002', department: 'CS'),
      Student(id: 's3', name: 'Rohan Verma', rollNumber: '22CS003', department: 'CS'),
      Student(id: 's4', name: 'Sneha Iyer', rollNumber: '22IT014', department: 'IT'),
      Student(id: 's5', name: 'Karthik Reddy', rollNumber: '22IT019', department: 'IT'),
      Student(id: 's6', name: 'Meera Krishnan', rollNumber: '22CS024', department: 'CS'),
      Student(id: 's7', name: 'Vikram Singh', rollNumber: '22EC008', department: 'ECE'),
      Student(id: 's8', name: 'Ananya Das', rollNumber: '22CS031', department: 'CS'),
    ]);

    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    final todayKey = formatDateKey(today);
    final yesterdayKey = formatDateKey(yesterday);

    final demoStatuses = [
      AttendanceStatus.present,
      AttendanceStatus.present,
      AttendanceStatus.late,
      AttendanceStatus.present,
      AttendanceStatus.absent,
      AttendanceStatus.present,
      AttendanceStatus.excused,
      AttendanceStatus.present,
    ];

    for (var i = 0; i < _students.length; i++) {
      final student = _students[i];
      _records.add(
        AttendanceRecord(
          id: 'c1_${student.id}_$yesterdayKey',
          courseId: 'c1',
          studentId: student.id,
          dateKey: yesterdayKey,
          status: demoStatuses[i],
        ),
      );
      if (i < 5) {
        _records.add(
          AttendanceRecord(
            id: 'c2_${student.id}_$todayKey',
            courseId: 'c2',
            studentId: student.id,
            dateKey: todayKey,
            status: i == 4 ? AttendanceStatus.absent : AttendanceStatus.present,
          ),
        );
      }
    }
  }

  Future<void> _saveAll([SharedPreferences? prefs]) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    await p.setString(_studentsKey, jsonEncode(_students.map((s) => s.toJson()).toList()));
    await p.setString(_coursesKey, jsonEncode(_courses.map((c) => c.toJson()).toList()));
    await p.setString(_recordsKey, jsonEncode(_records.map((r) => r.toJson()).toList()));
  }

  Future<void> markAttendance({
    required String courseId,
    required String studentId,
    required DateTime date,
    required AttendanceStatus status,
    String note = '',
  }) async {
    final dateKey = formatDateKey(date);
    final id = '${courseId}_${studentId}_$dateKey';
    final index = _records.indexWhere((r) => r.id == id);

    final record = AttendanceRecord(
      id: id,
      courseId: courseId,
      studentId: studentId,
      dateKey: dateKey,
      status: status,
      note: note,
    );

    if (index >= 0) {
      _records[index] = record;
    } else {
      _records.add(record);
    }

    notifyListeners();
    await _saveAll();
  }

  Future<void> markAllPresent(String courseId, DateTime date) async {
    final dateKey = formatDateKey(date);
    for (final student in _students) {
      final id = '${courseId}_${student.id}_$dateKey';
      final index = _records.indexWhere((r) => r.id == id);
      final record = AttendanceRecord(
        id: id,
        courseId: courseId,
        studentId: student.id,
        dateKey: dateKey,
        status: AttendanceStatus.present,
      );
      if (index >= 0) {
        _records[index] = record;
      } else {
        _records.add(record);
      }
    }
    notifyListeners();
    await _saveAll();
  }

  Future<void> addStudent({
    required String name,
    required String rollNumber,
    required String department,
  }) async {
    final student = Student(
      id: 's_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      rollNumber: rollNumber.trim().toUpperCase(),
      department: department.trim().toUpperCase(),
    );
    _students.add(student);
    notifyListeners();
    await _saveAll();
  }

  Future<void> addCourse({
    required String code,
    required String title,
    required String instructor,
    required String schedule,
  }) async {
    final course = Course(
      id: 'c_${DateTime.now().millisecondsSinceEpoch}',
      code: code.trim().toUpperCase(),
      title: title.trim(),
      instructor: instructor.trim(),
      schedule: schedule.trim(),
    );
    _courses.add(course);
    notifyListeners();
    await _saveAll();
  }

  AttendanceRecord? getRecord(String courseId, String studentId, DateTime date) {
    final dateKey = formatDateKey(date);
    final id = '${courseId}_${studentId}_$dateKey';
    for (final record in _records) {
      if (record.id == id) return record;
    }
    return null;
  }

  AttendanceSummary getCourseSummary(String courseId, DateTime date) {
    final dateKey = formatDateKey(date);
    var present = 0;
    var absent = 0;
    var late = 0;
    var excused = 0;

    for (final record in _records) {
      if (record.courseId == courseId && record.dateKey == dateKey) {
        switch (record.status) {
          case AttendanceStatus.present:
            present++;
          case AttendanceStatus.absent:
            absent++;
          case AttendanceStatus.late:
            late++;
          case AttendanceStatus.excused:
            excused++;
        }
      }
    }

    return AttendanceSummary(
      present: present,
      absent: absent,
      late: late,
      excused: excused,
      totalStudents: _students.length,
    );
  }

  double getStudentOverallPercentage(String studentId) {
    final studentRecords = _records.where((r) => r.studentId == studentId).toList();
    if (studentRecords.isEmpty) return 100.0;
    final attended = studentRecords
        .where((r) => r.status == AttendanceStatus.present || r.status == AttendanceStatus.late)
        .length;
    return (attended / studentRecords.length) * 100;
  }

  List<AttendanceRecord> getStudentRecords(String studentId) {
    return _records.where((r) => r.studentId == studentId).toList()
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
  }

  Course? getCourseById(String courseId) {
    for (final course in _courses) {
      if (course.id == courseId) return course;
    }
    return null;
  }
}
