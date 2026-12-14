import 'package:qinghe_app/data/models/lesson_occurrence.dart';
import 'package:qinghe_app/data/models/timetable_exam.dart';

abstract interface class TimetableSource {
  int? teachingWeekOn(DateTime date);

  List<LessonOccurrence> lessonsOn(DateTime date);
  List<TimetableExam> examsOn(DateTime date);
}
