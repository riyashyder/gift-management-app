import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'guest/gift_list_screen.dart';
import 'host/host_scanner_screen.dart';
import 'admin/admin_dashboard_screen.dart';
import 'common/user_directory_screen.dart';
import '../providers/auth_provider.dart';
import '../providers/gift_provider.dart';
import '../widgets/glass_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: Stack(
        children: [
          // Dynamic Background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF1E1B4B), // Deep Navy
                  Color(0xFF312E81), // Indigo
                  Color(0xFF4338CA), // Primary Indigo
                  Color(0xFF581C87), // Purple
                ],
              ),
            ),
          ),

          // Animated Orbs for visual depth
          Positioned(
            top: -100,
            right: -100,
            child: _AnimatedOrb(
              color: const Color(0xFF6366F1).withValues(alpha: 0.3),
              size: 300,
            ),
          ),
          Positioned(
            bottom: -50,
            left: -50,
            child: _AnimatedOrb(
              color: const Color(0xFFA855F7).withValues(alpha: 0.2),
              size: 250,
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 40),

                  // Welcome header with user info
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome,',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                          Text(
                            auth.userName ?? 'User',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ).animate().fadeIn().moveX(begin: -10, end: 0),
                      // Logout button
                      IconButton(
                        onPressed: () async {
                          context.read<GiftProvider>().reset();
                          await auth.logout();
                        },
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.logout_rounded,
                            color: Colors.white70,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Role badge
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: (auth.isHost
                                ? const Color(0xFF10B981)
                                : const Color(0xFF6366F1))
                            .withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (auth.isAdmin
                                  ? const Color(0xFFF59E0B)
                                  : auth.isHost
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFF6366F1))
                              .withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        (auth.role ?? 'guest').toUpperCase(),
                        style: TextStyle(
                          color: auth.isAdmin
                              ? const Color(0xFFF59E0B)
                              : auth.isHost
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFF6366F1),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ).animate().fadeIn(delay: 200.ms),

                  const SizedBox(height: 20),

                  // App Branding
                  const Icon(
                        Icons.card_giftcard_rounded,
                        size: 72,
                        color: Colors.white,
                      )
                      .animate()
                      .scale(duration: 600.ms, curve: Curves.easeOutBack)
                      .fadeIn(),

                  const SizedBox(height: 12),

                  const Text(
                    'Giftly',
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -1.0,
                    ),
                  ).animate().fadeIn(delay: 200.ms).moveY(begin: 20, end: 0),

                  Text(
                    'The future of digital gifting',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.7),
                      fontWeight: FontWeight.w400,
                    ),
                  ).animate().fadeIn(delay: 400.ms),

                  const Spacer(),

                  // Show role-specific action
                  if (auth.isGuest || auth.role == null)
                    _RoleGlassButton(
                      icon: Icons.stars_rounded,
                      title: 'Open Gift Card',
                      subtitle: 'Scratch, reveal, and share your gift',
                      onTap: () => _navigateToGuest(context, auth),
                    ).animate().fadeIn(delay: 500.ms).moveX(begin: -20, end: 0),

                  if (auth.isHost)
                    _RoleGlassButton(
                      icon: Icons.qr_code_scanner_rounded,
                      title: 'Scan & Redeem',
                      subtitle: 'Verify and redeem guest gift cards',
                      onTap: () => _navigateToHost(context, auth),
                    ).animate().fadeIn(delay: 500.ms).moveX(begin: -20, end: 0),

                  if (auth.isAdmin)
                    _RoleGlassButton(
                      icon: Icons.admin_panel_settings_rounded,
                      title: 'Admin Dashboard',
                      subtitle: 'Manage events and global settings',
                      onTap: () => _navigateToAdmin(context),
                    ).animate().fadeIn(delay: 550.ms).moveX(begin: -20, end: 0),

                  const SizedBox(height: 16),

                  // User Directory (Only for Admin)
                  if (auth.isAdmin)
                    Center(
                      child: TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const UserDirectoryScreen(),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.people_alt_outlined,
                          color: Colors.white60,
                        ),
                        label: const Text(
                          'View User Directory',
                          style: TextStyle(color: Colors.white60),
                        ),
                      ),
                    ).animate().fadeIn(delay: 600.ms),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToGuest(BuildContext context, AuthProvider auth) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const GiftListScreen(),
      ),
    );
  }

  void _navigateToHost(BuildContext context, AuthProvider auth) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HostScannerScreen(
          initialHostId: auth.userId,
          initialHostName: auth.userName,
        ),
      ),
    );
  }

  void _navigateToAdmin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AdminDashboardScreen(),
      ),
    );
  }
}

class _RoleGlassButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleGlassButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white.withValues(alpha: 0.4),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedOrb extends StatelessWidget {
  final Color color;
  final double size;

  const _AnimatedOrb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        )
        .animate(onPlay: (controller) => controller.repeat(reverse: true))
        .moveY(
          begin: -20,
          end: 20,
          duration: 3.seconds,
          curve: Curves.easeInOut,
        )
        .scale(
          begin: const Offset(0.9, 0.9),
          end: const Offset(1.1, 1.1),
          duration: 2.seconds,
        );
  }
}
