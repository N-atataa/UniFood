import 'dart:async';

import 'package:material_ui/material_ui.dart';

OverlayEntry? _activeNotification;
Timer? _dismissTimer;
Object? _notificationOwner;

void dismissOwnedTopNotification(Object owner) {
  if (identical(_notificationOwner, owner)) _dismissNotification();
}

void _dismissNotification() {
  _notificationOwner = null;
  _dismissTimer?.cancel();
  _dismissTimer = null;

  final entry = _activeNotification;
  _activeNotification = null;

  entry?.remove();
  entry?.dispose();
}

void showTopNotification(
  BuildContext context,
  String message, {
  bool isError = false,
  Object? owner,
}) {
  if (!context.mounted) return;

  final overlay = Overlay.maybeOf(context, rootOverlay: true);

  if (overlay == null) return;

  _dismissNotification();

  final entry = OverlayEntry(
    builder: (context) => Positioned(
      top: 0,
      left: 16,
      right: 16,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 64),
          child: IgnorePointer(
            child: Semantics(
              liveRegion: true,
              child: Material(
                color: isError
                    ? const Color(0xFF940000)
                    : const Color(0xFF173B68),
                elevation: 6,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(
                        isError
                            ? Icons.error_outline
                            : Icons.check_circle_outline,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          message,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  _notificationOwner = owner;
  _activeNotification = entry;
  overlay.insert(entry);

  _dismissTimer = Timer(
    Duration(seconds: isError ? 4 : 2),
    _dismissNotification,
  );
}
