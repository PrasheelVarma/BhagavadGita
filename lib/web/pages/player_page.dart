import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../screens/player_screen.dart';
import '../../services/audio_player_controller.dart';
import '../theme.dart';

/// Player page — wraps the existing PlayerScreen for the website.
/// Preserves the player's original design and controls untouched;
/// the surrounding frame adapts to desktop/tablet/mobile viewports.
class PlayerPage extends StatelessWidget {
  final AudioPlayerController controller;

  const PlayerPage({super.key, required this.controller});

  void _skipBy(Duration delta) {
    if (!controller.isInitialized || controller.isLoading) return;
    controller.seek(controller.position + delta);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > GitaLayout.mobileBreakpoint;

    final playerContent = !isWide
        ? PlayerScreen(controller: controller)
        : Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [GitaColors.parchment, GitaColors.sandalwood],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: ListenableBuilder(
                  listenable: controller,
                  builder: (context, child) {
                    final isPlaying = controller.isPlaying;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOut,
                      margin: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isPlaying
                              ? GitaColors.antiqueGold.withValues(alpha: 0.85)
                              : GitaColors.surfaceBorder,
                          width: 1.4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isPlaying
                                ? GitaColors.amber.withValues(alpha: 0.16)
                                : GitaColors.darkBg.withValues(alpha: 0.08),
                            blurRadius: isPlaying ? 38 : 28,
                            spreadRadius: isPlaying ? 2 : 0,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: child,
                    );
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: PlayerScreen(controller: controller),
                  ),
                ),
              ),
            ),
          );

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.space): () {
          if (controller.isCompleted) {
            controller.restart();
          } else {
            controller.togglePlayPause();
          }
        },
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _skipBy(const Duration(seconds: -10)),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _skipBy(const Duration(seconds: 10)),
      },
      child: Focus(
        autofocus: true,
        child: playerContent,
      ),
    );
  }
}
