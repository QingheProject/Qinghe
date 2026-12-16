import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qinghe_app/app/appearance_controller.dart';
import 'package:qinghe_app/app/routes/app_routes.dart';
import 'package:qinghe_app/app/student_profile_controller.dart';
import 'package:qinghe_app/app/theme/app_colors.dart';
import 'package:qinghe_app/app/theme/app_icons.dart';
import 'package:qinghe_app/app/theme/app_tokens.dart';
import 'package:qinghe_app/app/utils/formatters.dart';
import 'package:qinghe_app/app/widgets/app_academic_summary.dart';
import 'package:qinghe_app/app/widgets/app_page.dart';
import 'package:qinghe_app/app/widgets/app_sections.dart';
import 'package:qinghe_app/app/widgets/app_tag.dart';
import 'package:qinghe_app/app/widgets/pressable.dart';
import 'package:qinghe_app/data/models/lesson_occurrence.dart';
import 'package:qinghe_app/data/repositories/local_academic_repository.dart';
import 'package:qinghe_app/data/sources/school_registry.dart';
import 'package:qinghe_app/features/home/controllers/home_controller.dart';
import 'package:qinghe_app/features/home/widgets/course_activity_heatmap.dart';
import 'package:qinghe_app/features/home/widgets/lesson_sheet.dart';
import 'package:qinghe_app/features/home/widgets/today_lessons.dart';
import 'package:qinghe_app/features/schedule/widgets/exam_sheet.dart';
import 'package:qinghe_app/features/timetable_import/views/jwxt_grades_page.dart';

/// 首页：当前课程、今日安排和本周课程活跃度。
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _controller = Get.find<HomeController>();
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _controller.refreshClock(),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: Obx(() {
        final now = _controller.now.value;
        final lessons = _controller.lessons;
        final minute = _controller.minuteOfDay;
        final teachingWeek = _controller.teachingWeek;
        final courseActivity = _controller.courseActivity;
        final school = Get.find<StudentProfileController>().school;
        final academic = Get.find<LocalAcademicRepository>().latestFor(school);
        final gpaMaximum = SchoolRegistry.forSchool(school)?.gpaMaximum;
        final appearance = Get.isRegistered<AppearanceController>()
            ? Get.find<AppearanceController>()
            : null;
        void openLesson(LessonOccurrence lesson) =>
            showLessonDialog(context, lesson, date: now);
        void openAcademics(AcademicSnapshot snapshot) => openJwxtGradesPage(
          context,
          semester: snapshot.semester,
          grades: snapshot.grades,
          gpaMaximum: gpaMaximum,
        );

        final sections = <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(
                        color: context.colors.line.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          AppIcons.calendar,
                          size: 13,
                          color: context.colors.accent,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${now.month}月${now.day}日 · '
                            '${weekdayLabel(now.weekday)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (teachingWeek != null) AppTag(label: '第 $teachingWeek 周'),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              AppPageHeader(
                title: _controller.greeting,
                trailing: _HomeScanButton(
                  onTap: () => Get.toNamed<void>(AppRoutes.qrScan),
                ),
              ),
            ],
          ),
          _HomeSection(
            icon: AppIcons.table,
            title: '课程节奏',
            subtitle: '最近四周每天的课程密度',
            child: CourseActivityHeatmap(activity: courseActivity, today: now),
          ),
          _HomeSection(
            icon: AppIcons.school,
            title: '学业概览',
            subtitle: '按学分加权的估算绩点与已修学分',
            child: AppAcademicSummary(
              grades: academic?.grades,
              gpaMaximum: gpaMaximum,
              onOpen: academic == null ? null : () => openAcademics(academic),
            ),
          ),
          _HomeSection(
            icon: AppIcons.clock,
            title: '今日安排',
            subtitle: _todaySummary(lessons.length, _controller.exams.length),
            child: TodayLessons(
              lessons: lessons,
              exams: _controller.exams,
              minuteOfDay: minute,
              focusLesson: _controller.focusLesson,
              onOpen: openLesson,
              onOpenExam: (exam) => showExamDialog(context, exam),
              colorScheme:
                  appearance?.courseColorScheme.value ??
                  CourseColorScheme.qinghe,
              saturation: appearance?.scheduleCourseSaturation.value ?? 1,
            ),
          ),
        ];

        return AppPageContent(
          child: ListView(
            key: const ValueKey('home-scroll'),
            padding: AppPageContent.padding.copyWith(
              bottom:
                  MediaQuery.paddingOf(context).bottom +
                  AppSpace.xl +
                  AppSpace.xs,
            ),
            children: [
              for (final (index, section) in sections.indexed) ...[
                if (index > 0) const SizedBox(height: AppSpace.xl),
                section,
              ],
            ],
          ),
        );
      }),
    );
  }

  String _todaySummary(int lessonCount, int examCount) {
    if (lessonCount == 0 && examCount == 0) return '今天没有课程安排，放松一下';
    if (lessonCount == 0) return '今天有 $examCount 场考试';
    if (examCount == 0) return '今天有 $lessonCount 节课';
    return '今天有 $lessonCount 节课 · $examCount 场考试';
  }
}

/// 首页右上角的扫码导入入口。
class _HomeScanButton extends StatelessWidget {
  const _HomeScanButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: '扫码导入课表',
      child: Pressable(
        key: const ValueKey('home-qr-scan'),
        onTap: onTap,
        semanticLabel: '扫码导入课表',
        borderRadius: BorderRadius.circular(AppRadius.md),
        color: colors.surfaceMuted,
        pressedColor: context.buttonSurface,
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(AppIcons.qrCode, size: 18, color: colors.ink),
        ),
      ),
    );
  }
}

/// 首页分区：图标 + 标题与说明，下面承载具体卡片。
class _HomeSection extends StatelessWidget {
  const _HomeSection({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(icon, size: 13, color: colors.accent),
            ),
            const SizedBox(width: AppSpace.sm),
            Text(
              title,
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: text.labelSmall?.copyWith(color: colors.inkMuted),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        child,
      ],
    );
  }
}
