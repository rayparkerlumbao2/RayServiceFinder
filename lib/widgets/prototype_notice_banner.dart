import 'package:material_ui/material_ui.dart';

/// Minimalist notice banner placeholder (hidden for clean UI).
class PrototypeNoticeBanner extends StatelessWidget {
  final String? message;
  final bool dismissible;

  const PrototypeNoticeBanner({
    super.key,
    this.message,
    this.dismissible = true,
  });

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
