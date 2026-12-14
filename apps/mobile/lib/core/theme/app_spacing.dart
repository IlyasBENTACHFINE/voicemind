import 'package:material_ui/material_ui.dart';

/// 4-pt spacing scale.
abstract final class Space {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;

  static const page = EdgeInsetsDirectional.symmetric(horizontal: 20);
  static const maxContentWidth = 720.0;
}

abstract final class Radii {
  static const sm = Radius.circular(8);
  static const md = Radius.circular(12);
  static const lg = Radius.circular(18);
  static const xl = Radius.circular(28);
  static const card = BorderRadius.all(md);
  static const sheet = BorderRadius.vertical(top: xl);
}

abstract final class Motion {
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);
  static const curve = Curves.easeOutCubic;

  /// Respects the OS "reduce motion" / "remove animations" setting.
  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false ? Duration.zero : d;
}
