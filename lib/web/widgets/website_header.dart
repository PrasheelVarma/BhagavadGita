import 'package:flutter/material.dart';

import '../theme.dart';

/// Clean, dignified sticky navigation header for the Bhagavad Gita website.
class WebsiteHeader extends StatelessWidget {
  final String currentRoute;
  final bool isAudioPlaying;
  final VoidCallback onNavigateHome;
  final VoidCallback onNavigatePlayer;
  final VoidCallback onNavigateAbout;
  final VoidCallback onNavigateContact;

  const WebsiteHeader({
    super.key,
    required this.currentRoute,
    this.isAudioPlaying = false,
    required this.onNavigateHome,
    required this.onNavigatePlayer,
    required this.onNavigateAbout,
    required this.onNavigateContact,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < GitaLayout.mobileBreakpoint;

    return Container(
      height: isMobile ? 64.0 : GitaLayout.headerHeight,
      decoration: BoxDecoration(
        gradient: isMobile
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  GitaColors.vermillion,
                  GitaColors.crimson,
                  GitaColors.saffron,
                ],
              )
            : const LinearGradient(
                colors: [GitaColors.linen, GitaColors.sandalwood],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
        border: Border(
          bottom: BorderSide(
            color: isMobile
                ? GitaColors.gold
                : GitaColors.antiqueGold.withValues(alpha: 0.55),
            width: 1.5,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: isMobile
                ? GitaColors.vermillion.withValues(alpha: 0.35)
                : GitaColors.darkBg.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: Offset(0, isMobile ? 3 : 2),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: GitaLayout.headerMaxWidth),
          child: Padding(
            padding: GitaLayout.responsivePadding(screenWidth),
            child: Row(
              children: [
                // Brand
                _buildLogo(isMobile: isMobile),
                const Spacer(),
                // Navigation
                if (isMobile)
                  _buildMobileMenu(context)
                else
                  _buildDesktopNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo({required bool isMobile}) {
    final logoSize = isMobile ? 38.0 : 44.0;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onNavigateHome,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: logoSize,
              height: logoSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isMobile
                    ? GitaColors.vermillion.withValues(alpha: 0.55)
                    : GitaColors.crimson,
                border: Border.all(
                  color: isMobile
                      ? GitaColors.gold.withValues(alpha: 0.85)
                      : GitaColors.antiqueGold.withValues(alpha: 0.75),
                  width: 1.4,
                ),
              ),
              padding: EdgeInsets.all(isMobile ? 3 : 4),
              child: Image.asset(
                'assets/img2.png',
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
            ),
            SizedBox(width: isMobile ? 10 : 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Bhagavad Gita',
                  style: TextStyle(
                    fontFamily: GitaTextStyles.displayFont,
                    fontFamilyFallback: GitaTextStyles.displayFallback,
                    fontSize: isMobile ? 19 : 20,
                    fontWeight: isMobile ? FontWeight.w800 : FontWeight.w700,
                    color: isMobile ? Colors.white : GitaColors.crimson,
                    letterSpacing: isMobile ? 0.5 : 0.2,
                    shadows: isMobile
                        ? const [
                            Shadow(
                              color: Colors.black38,
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                ),
                Text(
                  'Telugu • Sri Ghantasala',
                  style: TextStyle(
                    fontSize: isMobile ? 11.5 : 12.5,
                    fontWeight: FontWeight.w500,
                    color: isMobile
                        ? Colors.white.withValues(alpha: 0.9)
                        : GitaColors.textLight.withValues(alpha: 0.9),
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopNav() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _NavLink(
          label: 'Home',
          isActive: currentRoute == '/',
          onTap: onNavigateHome,
        ),
        const SizedBox(width: 34),
        _NavLink(
          label: 'Player',
          isActive: currentRoute == '/player',
          showPlayingDot: isAudioPlaying,
          onTap: onNavigatePlayer,
        ),
        const SizedBox(width: 34),
        _NavLink(
          label: 'About',
          isActive: currentRoute == '/about',
          onTap: onNavigateAbout,
        ),
        const SizedBox(width: 34),
        _NavLink(
          label: 'Contact',
          isActive: currentRoute == '/contact',
          onTap: onNavigateContact,
        ),
      ],
    );
  }

  Widget _buildMobileMenu(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 26),
      offset: const Offset(0, 56),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: GitaColors.antiqueGold.withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      color: GitaColors.parchment,
      elevation: 4,
      onSelected: (value) {
        switch (value) {
          case '/':
            onNavigateHome();
            break;
          case '/player':
            onNavigatePlayer();
            break;
          case '/about':
            onNavigateAbout();
            break;
          case '/contact':
            onNavigateContact();
            break;
        }
      },
      itemBuilder: (context) => [
        _buildMenuItem('Home', '/', currentRoute == '/'),
        _buildMenuItem('Player', '/player', currentRoute == '/player'),
        _buildMenuItem('About', '/about', currentRoute == '/about'),
        _buildMenuItem('Contact', '/contact', currentRoute == '/contact'),
      ],
    );
  }

  PopupMenuItem<String> _buildMenuItem(String label, String route, bool isActive) {
    return PopupMenuItem<String>(
      value: route,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          color: isActive ? GitaColors.crimson : GitaColors.textDark,
        ),
      ),
    );
  }
}

/// Navigation link with clean active/hover indicators.
class _NavLink extends StatefulWidget {
  final String label;
  final bool isActive;
  final bool showPlayingDot;
  final VoidCallback onTap;

  const _NavLink({
    required this.label,
    required this.isActive,
    this.showPlayingDot = false,
    required this.onTap,
  });

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final showUnderline = widget.isActive || _isHovered;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.label,
                    style: GitaTextStyles.navLink.copyWith(
                      color: widget.isActive
                          ? GitaColors.crimson
                          : _isHovered
                              ? GitaColors.crimson
                              : GitaColors.textDark,
                      fontWeight: widget.isActive ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  if (widget.showPlayingDot) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.graphic_eq_rounded,
                      size: 16,
                      color: GitaColors.crimson,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                height: 2,
                width: showUnderline ? 22 : 0,
                decoration: BoxDecoration(
                  color: GitaColors.crimson,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
