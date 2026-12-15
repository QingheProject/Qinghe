import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// 普通功能统一用 Bold 线框，导航选中状态用 Fill 实心。
@staticIconProvider
abstract final class AppIcons {
  static const home = PhosphorIconsBold.house;
  static const homeFill = PhosphorIconsFill.house;
  static const calendar = PhosphorIconsBold.calendarDots;
  static const calendarFill = PhosphorIconsFill.calendarDots;
  static const user = PhosphorIconsBold.user;
  static const userFill = PhosphorIconsFill.user;
  static const arrowBack = PhosphorIconsBold.arrowLeft;
  static const arrowForward = PhosphorIconsBold.arrowRight;
  static const chevronRight = PhosphorIconsBold.caretRight;
  static const chevronDown = PhosphorIconsBold.caretDown;
  static const chevronUp = PhosphorIconsBold.caretUp;
  static const school = PhosphorIconsBold.graduationCap;
  static const clock = PhosphorIconsBold.clock;
  static const location = PhosphorIconsBold.mapPin;
  static const sun = PhosphorIconsBold.sun;
  static const sparkle = PhosphorIconsBold.sparkle;
  static const notifications = PhosphorIconsBold.bell;
  static const notificationsOff = PhosphorIconsBold.bellSlash;
  static const offline = PhosphorIconsBold.cloudSlash;
  static const palette = PhosphorIconsBold.palette;
  static const columns = PhosphorIconsBold.columns;
  static const rows = PhosphorIconsBold.rows;
  static const table = PhosphorIconsBold.table;
  static const upload = PhosphorIconsBold.fileArrowUp;
  static const code = PhosphorIconsBold.code;
  static const chat = PhosphorIconsBold.chatCircleDots;
  static const copy = PhosphorIconsBold.copy;
  static const check = PhosphorIconsBold.check;
  static const add = PhosphorIconsBold.plus;
  static const minus = PhosphorIconsBold.minus;
  static const checkCircle = PhosphorIconsBold.checkCircle;
  static const refresh = PhosphorIconsBold.arrowsClockwise;
  static const search = PhosphorIconsBold.magnifyingGlass;
  static const swap = PhosphorIconsBold.arrowsLeftRight;
  static const settings = PhosphorIconsBold.slidersHorizontal;
  static const close = PhosphorIconsBold.x;
  static const edit = PhosphorIconsBold.pencilSimple;
  static const gallery = PhosphorIconsBold.images;
  static const delete = PhosphorIconsBold.trash;
  static const error = PhosphorIconsBold.warningCircle;
  static const info = PhosphorIconsBold.info;
  static const calendarCheck = PhosphorIconsBold.calendarCheck;
  static const todo = PhosphorIconsBold.listChecks;
  static const todoFill = PhosphorIconsFill.listChecks;
  static const flag = PhosphorIconsBold.flag;
  static const flagFill = PhosphorIconsFill.flag;
  static const textTop = PhosphorIconsBold.alignTopSimple;
  static const textCenter = PhosphorIconsBold.alignCenterVerticalSimple;
  static const textBottom = PhosphorIconsBold.alignBottomSimple;
  static const textSpacing = PhosphorIconsBold.arrowsVertical;
  static const windowMinimize = PhosphorIconsBold.minus;
  static const windowMaximize = PhosphorIconsBold.square;
  static const windowRestore = PhosphorIconsBold.copy;

  static const book = PhosphorIconsBold.bookOpenText;

  /// 时间线的实心状态标记。
  static const statusDot = PhosphorIconsFill.circle;
}
