import 'package:material_ui/material_ui.dart';

const ink = Color(0xff24382d);
const mutedInk = Color(0xff526759);
const paper = Color(0xfff8f6ee);
const linen = Color(0xffe6eadb);
const green = Color(0xff315847);
const blush = Color(0xfff3e1d8);
const brick = Color(0xff843b2d);

ThemeData catTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: green,
    primary: green,
    onPrimary: Colors.white,
    surface: paper,
    onSurface: ink,
    onSurfaceVariant: mutedInk,
    error: brick,
    errorContainer: blush,
    outlineVariant: const Color(0xffcbd3c4),
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
    ),
  );
}

TextStyle titleStyle(BuildContext context) =>
    (Theme.of(context).textTheme.headlineSmall ?? const TextStyle(fontSize: 24))
        .copyWith(fontFamily: 'serif', color: ink, fontWeight: FontWeight.w700);

class StatusPanel extends StatelessWidget {
  const StatusPanel({
    required this.title,
    this.message,
    this.onRetry,
    this.onSkipPhoto,
    super.key,
  });

  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final VoidCallback? onSkipPhoto;

  @override
  Widget build(BuildContext context) {
    final retry = onRetry;
    final detail = message;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: retry == null ? linen : blush,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Semantics(
        liveRegion: true,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (retry == null)
              const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              const Icon(Icons.cloud_off_outlined, size: 33, color: brick),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: titleStyle(context),
            ),
            if (detail != null) ...[
              const SizedBox(height: 8),
              Text(detail, textAlign: TextAlign.center),
            ],
            if (retry != null) ...[
              const SizedBox(height: 16),
              Semantics(
                identifier: 'retry_button',
                child: FilledButton.icon(
                  key: const ValueKey('retry_button'),
                  onPressed: retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Повторить'),
                ),
              ),
            ],
            if (onSkipPhoto != null)
              TextButton(
                key: const ValueKey('skip_broken_photo'),
                onPressed: onSkipPhoto,
                child: const Text('Другой кот'),
              ),
          ],
        ),
      ),
    );
  }
}
