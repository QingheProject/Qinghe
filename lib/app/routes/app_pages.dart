import 'package:get/get.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/theme/app_motion.dart';
import 'package:qinghe_app/data/models/todo_item.dart';
import 'package:qinghe_app/data/sources/school_source.dart';
import 'package:qinghe_app/features/course_edit/views/add_lesson_page.dart';
import 'package:qinghe_app/features/exams/views/exam_list_page.dart';
import 'package:qinghe_app/features/profile/views/about_page.dart';
import 'package:qinghe_app/features/profile/views/reminder_settings_page.dart';
import 'package:qinghe_app/features/onboarding/bindings/onboarding_binding.dart';
import 'package:qinghe_app/features/onboarding/views/onboarding_page.dart';
import 'package:qinghe_app/features/timetable_import/views/jwxt_import_page.dart';
import 'package:qinghe_app/features/timetable_setup/views/school_picker_page.dart';
import 'package:qinghe_app/features/timetable_setup/views/json_import_page.dart';
import 'package:qinghe_app/features/timetable_setup/views/semester_config_page.dart';
import 'package:qinghe_app/features/timetable_setup/views/student_profile_page.dart';
import 'package:qinghe_app/features/timetable_setup/views/timetable_import_page.dart';
import 'package:qinghe_app/features/timetable_setup/views/timetable_manager_page.dart';
import 'package:qinghe_app/features/todo/views/todo_edit_page.dart';
import 'package:qinghe_app/features/profile/views/appearance_page.dart';
import 'package:qinghe_app/features/profile/views/profile_edit_page.dart';
import 'package:qinghe_app/features/profile/views/profile_major_picker_page.dart';
import 'package:qinghe_app/features/profile/views/schedule_appearance_page.dart';
import 'package:qinghe_app/features/schedule/views/schedule_settings_page.dart';
import 'package:qinghe_app/features/qr_transfer/views/qr_scan_page.dart';
import 'package:qinghe_app/features/qr_transfer/views/timetable_qr_page.dart';
import 'package:qinghe_app/features/shell/bindings/shell_binding.dart';
import 'package:qinghe_app/features/shell/views/app_shell_page.dart';
import 'package:qinghe_app/features/splash/bindings/splash_binding.dart';
import 'package:qinghe_app/features/splash/views/splash_page.dart';

abstract final class AppPages {
  static GetPage<void> _secondaryPage({
    required String name,
    required GetPageBuilder page,
  }) => GetPage<void>(
    name: name,
    page: page,
    transition: Transition.rightToLeft,
    curve: Get.defaultTransitionCurve,
  );

  static final routes = <GetPage<void>>[
    GetPage<void>(
      name: AppRoutes.splash,
      page: SplashPage.new,
      binding: SplashBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.onboarding,
      page: OnboardingPage.new,
      binding: OnboardingBinding(),
      transition: Transition.fadeIn,
      transitionDuration: AppMotion.medium,
    ),
    GetPage<void>(
      name: AppRoutes.shell,
      page: AppShellPage.new,
      binding: ShellBinding(),
      transition: Transition.fadeIn,
      transitionDuration: AppMotion.medium,
    ),
    _secondaryPage(name: AppRoutes.appearance, page: AppearancePage.new),
    _secondaryPage(
      name: AppRoutes.scheduleAppearance,
      page: ScheduleAppearancePage.new,
    ),
    _secondaryPage(
      name: AppRoutes.scheduleSettings,
      page: ScheduleSettingsPage.new,
    ),
    _secondaryPage(
      name: AppRoutes.studentProfile,
      page: () => StudentProfilePage(firstRun: Get.arguments == true),
    ),
    _secondaryPage(name: AppRoutes.profileEdit, page: ProfileEditPage.new),
    _secondaryPage(
      name: AppRoutes.profileMajorPicker,
      page: () => ProfileMajorPickerPage(selected: '${Get.arguments ?? ''}'),
    ),
    _secondaryPage(
      name: AppRoutes.schoolPicker,
      page: () => SchoolPickerPage(selected: '${Get.arguments ?? ''}'),
    ),
    _secondaryPage(
      name: AppRoutes.timetableImport,
      page: () => TimetableImportPage(firstRun: Get.arguments == true),
    ),
    _secondaryPage(name: AppRoutes.jsonImport, page: JsonImportPage.new),
    _secondaryPage(name: AppRoutes.reminders, page: ReminderSettingsPage.new),
    _secondaryPage(name: AppRoutes.about, page: AboutPage.new),
    _secondaryPage(
      name: AppRoutes.addLesson,
      page: () {
        final args = Get.arguments;
        if (args is AddLessonArgs) {
          return AddLessonPage(
            weekday: args.weekday,
            period: args.period,
            rule: args.rule,
          );
        }
        return const AddLessonPage(weekday: 1, period: 1);
      },
    ),
    _secondaryPage(
      name: AppRoutes.semesterConfig,
      page: () {
        final args = Get.arguments;
        return SemesterConfigPage(
          firstRun: args is SemesterConfigArgs && args.firstRun,
          draft: args is SemesterConfigArgs ? args.draft : null,
          sourceLabel: args is SemesterConfigArgs ? args.label : null,
          exams: args is SemesterConfigArgs ? args.exams : const [],
          examIssue: args is SemesterConfigArgs ? args.examIssue : '',
          createNew: args is SemesterConfigArgs && args.createNew,
        );
      },
    ),
    _secondaryPage(name: AppRoutes.timetables, page: TimetableManagerPage.new),
    _secondaryPage(name: AppRoutes.exams, page: ExamListPage.new),
    _secondaryPage(
      name: AppRoutes.todoEdit,
      page: () {
        final args = Get.arguments;
        return TodoEditPage(initial: args is TodoItem ? args : null);
      },
    ),
    _secondaryPage(name: AppRoutes.qrShare, page: TimetableQrPage.new),
    _secondaryPage(name: AppRoutes.qrScan, page: QrScanPage.new),
    _secondaryPage(
      name: AppRoutes.jwxtImport,
      page: () => JwxtImportPage(source: Get.arguments as SchoolSource),
    ),
  ];
}
