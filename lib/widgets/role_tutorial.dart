import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'top_notification.dart';

typedef TourStep = ({GlobalKey target, String title, String text, int tab});

/// Only authenticated role entry points supply a uid; previews never prompt.
mixin RoleTutorial<T extends StatefulWidget> on State<T> {
  String? get tutorialUid;
  String get tutorialRole;
  List<TourStep> get tutorialSteps;
  void selectTutorialTab(int tab);
  final _targets = <String, GlobalKey>{};
  GlobalKey tourKey(String id) => _targets.putIfAbsent(id, () => GlobalKey());
  bool _checked = false;
  bool _showing = false;
  bool _scheduled = false;
  bool get _visible => mounted && ModalRoute.of(context)?.isCurrent == true;
  String get _preference => 'unifood.tutorial.v1.$tutorialRole.$tutorialUid';

  void tutorialReady() {
    if (_checked || _scheduled || tutorialUid == null) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _scheduled = false;
      if (!_visible || _showing || _checked) return;
      _checked = true;
      try {
        final saved = await SharedPreferencesAsync().getString(_preference);
        if (saved == null && _visible && !_showing) await _open(invite: true);
      } catch (_) {
        // Help remains available when local storage cannot be read.
      }
    });
  }

  void showTutorial() {
    if (!_visible || _showing) return;
    if (!_checked && tutorialUid != null) {
      showTopNotification(
        context,
        'The quick guide will be available once the dashboard loads.',
      );
      return;
    }
    _open(invite: false);
  }

  Future<void> _navigateToStep(TourStep step) async {
    if (!mounted) return;

    selectTutorialTab(step.tab);

    await WidgetsBinding.instance.endOfFrame;
  }

  Future<void> _open({required bool invite}) async {
    _showing = true;
    final steps = tutorialSteps;
    var index = invite ? -1 : 0;
    var navigating = false;

    FocusManager.instance.primaryFocus?.unfocus();

    try {
      if (steps.isEmpty) return;

      if (!invite) {
        await _navigateToStep(steps.first);
        if (!mounted || !_visible) return;
      }

      final result = await showGeneralDialog<String>(
        context: context,
        barrierColor: Colors.transparent,
        pageBuilder: (ctx, _, _) => StatefulBuilder(
          builder: (ctx, update) {
            Future<void> goToStep(int nextIndex) async {
              if (navigating) return;

              update(() => navigating = true);

              try {
                await _navigateToStep(steps[nextIndex]);

                if (!mounted || !ctx.mounted) return;

                update(() => index = nextIndex);
              } finally {
                if (ctx.mounted) {
                  update(() => navigating = false);
                }
              }
            }

            final step = index < 0 ? null : steps[index];
            return Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _Spotlight(
                    step?.target,
                    Theme.of(ctx).colorScheme.primary,
                  ),
                ),
                SafeArea(
                  child: Center(
                    child: FractionallySizedBox(
                      heightFactor: .68,
                      child: Center(
                        child: Dialog(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (step != null)
                                  Text('Step ${index + 1} of ${steps.length}'),
                                Semantics(
                                  header: true,
                                  liveRegion: true,
                                  child: Text(
                                    step?.title ?? 'Take a quick tour?',
                                    style: Theme.of(ctx).textTheme.titleLarge,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  step?.text ?? 'Learn the main controls. You can revisit this tour from Help.',
                                ),
                                const SizedBox(height: 16),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, 'skipped'),
                                      child: const Text('Skip'),
                                    ),
                                    if (index > 0)
                                      OutlinedButton(
                                        onPressed: navigating
                                            ? null
                                            : () => goToStep(index - 1),
                                        child: const Text('Back'),
                                      ),
                                    FilledButton(
                                      onPressed: navigating
                                          ? null
                                          : () {
                                              if (index == steps.length - 1) {
                                                Navigator.pop(ctx, 'completed');
                                              } else {
                                                goToStep(index + 1);
                                              }
                                            },
                                      child: Text(
                                        index < 0
                                            ? 'Start Tutorial'
                                            : index == steps.length - 1
                                            ? 'Finish'
                                            : 'Next',
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
      if (mounted && tutorialUid != null) {
        try {
          await SharedPreferencesAsync().setString(
            _preference,
            result ?? 'skipped',
          );
        } catch (_) {
          if (mounted) {
            showTopNotification(
              context,
              'Could not save your tutorial preference on this device.',
              isError: true,
            );
          }
        }
      }
    } finally {
      _showing = false;
    }
  }
}

class _Spotlight extends CustomPainter {
  const _Spotlight(this.target, this.color);
  final GlobalKey? target;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final shade = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    final box = target?.currentContext?.findRenderObject();
    RRect? highlight;
    if (box is RenderBox && box.attached && box.hasSize) {
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if (rect.isFinite && !rect.isEmpty) {
        highlight = RRect.fromRectAndRadius(
          rect.inflate(2),
          const Radius.circular(12),
        );
        shade.addRRect(highlight);
      }
    }
    canvas.drawPath(shade, Paint()..color = Colors.black54);
    if (highlight != null) {
      canvas.drawRRect(
        highlight,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_Spotlight oldDelegate) => true;
}
