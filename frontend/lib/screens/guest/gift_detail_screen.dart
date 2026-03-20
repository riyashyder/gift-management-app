import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:provider/provider.dart';
import 'package:scratcher/scratcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:screenshot/screenshot.dart';
import 'package:path_provider/path_provider.dart';
import '../../models/gift.dart';
import '../../providers/gift_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/loading_overlay.dart';

class GiftDetailScreen extends StatefulWidget {
  final String giftId;

  const GiftDetailScreen({
    super.key,
    required this.giftId,
  });

  @override
  State<GiftDetailScreen> createState() => _GiftDetailScreenState();
}

class _GiftDetailScreenState extends State<GiftDetailScreen> {
  final ScreenshotController _screenshotController = ScreenshotController();
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
  }

  void _onScratchComplete(GiftProvider provider) {
    if (!provider.isGiftScratched(widget.giftId)) {
      HapticFeedback.heavyImpact();
      provider.unlockGift(widget.giftId);
    }
  }

  Future<void> _shareGiftImage(GiftProvider provider) async {
    final gift = provider.getGiftById(widget.giftId);
    if (gift == null || !gift.isUnlocked) return;

    setState(() => _isSharing = true);

    try {
      // 1. Capture Screenshot
      final imageBytes = await _screenshotController.capture();
      if (imageBytes == null) throw 'Failed to capture screenshot';

      // 2. Save to Temporary Directory
      final tempDir = await getTemporaryDirectory();
      final file = await File('${tempDir.path}/gift_card_${gift.id.substring(0, 8)}.png').create();
      await file.writeAsBytes(imageBytes);

      // 3. Record Share in Backend
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      await provider.recordShare(
        giftId: gift.id,
        sharedBy: auth.userId ?? 'Unknown',
      );

      // 4. Share via share_plus
      await Share.shareXFiles(
        [XFile(file.path)],
        text: '🎁 I received a gift! Use this QR to redeem.',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing: $e'), behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GiftProvider>(
      builder: (context, provider, _) {
        final gift = provider.getGiftById(widget.giftId);
        if (gift == null) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            title: const Text('Gift Details'),
            foregroundColor: Colors.white,
            backgroundColor: Colors.transparent,
          ),
          body: Stack(
            children: [
              // Background Gradient
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF312E81), Color(0xFF1E1B4B)],
                  ),
                ),
              ),

              SafeArea(
                child: RefreshIndicator(
                  onRefresh: () => provider.refreshGifts(),
                  color: const Color(0xFF6366F1),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        _buildStatusTag(gift.status),
                        const SizedBox(height: 24),

                        // The part to be screenshotted
                        Screenshot(
                          controller: _screenshotController,
                          child: _buildAnimatedMagicCard(provider, gift),
                        ),

                        const SizedBox(height: 40),

                        if (gift.isUnlocked)
                          SizedBox(
                            width: double.infinity,
                            child: _buildActionBtn(
                              onTap: _isSharing ? null : () => _shareGiftImage(provider),
                              icon: _isSharing ? Icons.hourglass_empty_rounded : Icons.share_rounded,
                              label: _isSharing ? 'Preparing...' : 'Share Full Card Image',
                              color: Colors.white.withValues(alpha: 0.15),
                            ),
                          ).animate().fadeIn(delay: 400.ms),

                        if (gift.isRedeemed)
                          GlassCard(
                            baseColor: Colors.green,
                            opacity: 0.1,
                            child: const Row(
                              children: [
                                Icon(Icons.check_circle_rounded, color: Colors.greenAccent),
                                SizedBox(width: 12),
                                Text(
                                  'Successfully Redeemed!',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ).animate().fadeIn().shimmer(),
                      ],
                    ),
                  ),
                ),
              ),

              if (provider.isLoading || _isSharing) 
                LoadingOverlay(message: _isSharing ? 'Generating Image...' : 'Updating...'),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusTag(String status) {
    String label = status.toUpperCase();
    Color color = Colors.amber;
    if (status == 'unlocked') color = Colors.greenAccent;
    if (status == 'redeemed') color = Colors.blueAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    ).animate().fadeIn();
  }

  Widget _buildAnimatedMagicCard(GiftProvider provider, Gift gift) {
    final auth = context.read<AuthProvider>();
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: (gift.isRedeemed ? Colors.grey : const Color(0xFF6366F1)).withValues(alpha: 0.3),
            blurRadius: 40,
            spreadRadius: 10,
          ),
        ],
      ),
      child: GlassCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.white.withValues(alpha: 0.1), Colors.transparent],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.wallet_giftcard_rounded, color: Colors.white),
                  const SizedBox(width: 12),
                  Text(
                    'GIFT PASS',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        auth.userName?.toUpperCase() ?? 'VIP GUEST',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      const Text('EXCLUSIVE ACCESS', style: TextStyle(color: Colors.white54, fontSize: 8)),
                    ],
                  ),
                ],
              ),
            ),

            // Content Area
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: gift.isLocked ? _buildScratcher(provider, gift) : _buildQrDisplay(gift),
            ),
          ],
        ),
      ),
    ).animate().slideY(begin: 0.1, end: 0, curve: Curves.easeOutBack);
  }

  Widget _buildScratcher(GiftProvider provider, Gift gift) {
    return Column(
      children: [
        const Text('Scratch the card to reveal magic', style: TextStyle(color: Colors.white70, fontSize: 14)),
        const SizedBox(height: 24),
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Scratcher(
            brushSize: 50,
            threshold: 40,
            color: const Color(0xFF6366F1),
            onChange: (value) {
              if (value > 40) _onScratchComplete(provider);
            },
            child: Container(
              width: 240,
              height: 240,
              color: Colors.white.withValues(alpha: 0.05),
              child: const Center(
                child: Icon(Icons.touch_app_rounded, color: Colors.white24, size: 64),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQrDisplay(Gift gift) {
    return Column(
      children: [
        const Text('Scan to Redeem Gift', style: TextStyle(color: Colors.white70, fontSize: 14)),
        const SizedBox(height: 24),
        GlassCard(
          baseColor: Colors.white,
          opacity: gift.isRedeemed ? 0.2 : 0.95,
          padding: const EdgeInsets.all(16),
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            width: 200,
            height: 200,
            child: PrettyQrView.data(
              data: gift.qrToken,
              decoration: PrettyQrDecoration(
                shape: PrettyQrSmoothSymbol(color: gift.isRedeemed ? Colors.grey : const Color(0xFF1E1B4B)),
              ),
            ),
          ),
        ).animate().scale(curve: Curves.elasticOut, duration: 800.ms),
        const SizedBox(height: 16),
        Text(gift.qrToken, style: GoogleFonts.firaCode(color: Colors.white30, fontSize: 12)),
      ],
    );
  }

  Widget _buildActionBtn({
    required VoidCallback? onTap,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
