import 'package:flutter/material.dart';

/// Suffix for live search fields: spinner while pending/loading, otherwise
/// an optional clear button. Idle empty fields keep the existing search icon.
class SearchFieldBusySuffix extends StatelessWidget {
  const SearchFieldBusySuffix({
    super.key,
    required this.busy,
    required this.hasText,
    this.onClear,
    this.idle,
  });

  final bool busy;
  final bool hasText;
  final VoidCallback? onClear;
  final Widget? idle;

  @override
  Widget build(BuildContext context) {
    if (busy) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (hasText && onClear != null) {
      return IconButton(
        tooltip: 'Clear search',
        icon: const Icon(Icons.clear, size: 18),
        onPressed: onClear,
      );
    }
    return idle ?? const SizedBox.shrink();
  }
}
