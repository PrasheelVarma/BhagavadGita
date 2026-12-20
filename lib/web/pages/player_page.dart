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
    final isDesktopLandscape = screenWidth > GitaLayout.tabletBreakpoint;

    final playerContent = !isWide
        ? PlayerScreen(controller: controller, isMobileWeb: true)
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
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, child) {
                final isPlaying = controller.isPlaying;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    // Subtle radial saffron-gold aura behind the player card
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.easeOut,
                      width: 620,
                      height: 620,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            GitaColors.amber
                                .withValues(alpha: isPlaying ? 0.18 : 0.08),
                            GitaColors.crimson
                                .withValues(alpha: isPlaying ? 0.06 : 0.02),
                            Colors.transparent,
                          ],
                          stops: const [0.35, 0.7, 1.0],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: isDesktopLandscape ? 1040 : 460,
                                maxHeight: isDesktopLandscape ? 600 : 740,
                              ),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeOut,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: isPlaying
                                        ? GitaColors.antiqueGold
                                        : const Color(0xFFC4AF8C),
                                    width: 2.0,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: GitaColors.darkBg
                                          .withValues(alpha: isPlaying ? 0.16 : 0.12),
                                      blurRadius: isPlaying ? 36 : 26,
                                      offset: const Offset(0, 10),
                                    ),
                                    if (isPlaying)
                                      BoxShadow(
                                        color: GitaColors.amber
                                            .withValues(alpha: 0.18),
                                        blurRadius: 28,
                                        spreadRadius: 2,
                                      ),
                                  ],
                                ),
                                child: child,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Space  Play / Pause   •   ← / →  Skip 10s',
                            style: GitaTextStyles.caption.copyWith(
                              fontSize: 12.5,
                              color: GitaColors.textLight,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: PlayerScreen(
                  controller: controller,
                  isWebLandscape: isDesktopLandscape,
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
