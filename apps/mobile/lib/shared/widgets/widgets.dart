/// Golden Hour component library. Import this one file in screens:
///
/// ```dart
/// import 'package:golden_hour/shared/widgets/widgets.dart';
/// ```
///
/// Rules for screens:
/// - Colours: `context.colors` (Material roles) and `context.tokens`
///   (success / warning / info / emergency / muted text). No hex literals.
/// - Text: `context.text.<role>` from the type scale. No raw `fontSize:`.
/// - Spacing: `AppSpacing` constants. Page gutter is `AppSpacing.gutter`.
/// - Build with the components below before writing a custom widget.
library;

export '../../core/theme/app_spacing.dart';
export '../../core/theme/app_tokens.dart';
export 'app_avatar.dart';
export 'app_card.dart';
export 'app_list_row.dart';
export 'empty_state_widget.dart';
export 'error_view_widget.dart';
export 'golden_button.dart';
export 'icon_badge.dart';
export 'info_banner.dart';
export 'key_value_row.dart';
export 'loading_indicator.dart';
export 'quick_action_tile.dart';
export 'section_header.dart';
export 'skeleton.dart';
export 'status_pill.dart';
