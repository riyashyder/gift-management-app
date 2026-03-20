import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gift_provider.dart';
import '../../models/gift.dart';
import '../../widgets/glass_card.dart';
import 'gift_detail_screen.dart';

class GiftListScreen extends StatefulWidget {
  const GiftListScreen({super.key});

  @override
  State<GiftListScreen> createState() => _GiftListScreenState();
}

class _GiftListScreenState extends State<GiftListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.userId != null) {
        context.read<GiftProvider>().fetchUserGifts(auth.userId!, autoClaim: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: Text(
          'YOUR OFFERS',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 1.2,
          ),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              final auth = context.read<AuthProvider>();
              if (auth.userId != null) {
                context.read<GiftProvider>().refreshGifts();
              }
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1E1B4B), Color(0xFF0F172A)],
          ),
        ),
        child: Consumer<GiftProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading && provider.gifts.isEmpty) {
              return const Center(child: CircularProgressIndicator(color: Colors.white));
            }

            if (provider.error != null && provider.gifts.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      provider.error!,
                      style: const TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () {
                        final auth = context.read<AuthProvider>();
                        if (auth.userId != null) {
                          provider.fetchUserGifts(auth.userId!);
                        }
                      },
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              );
            }

            if (provider.gifts.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.card_giftcard_rounded,
                      color: Colors.white.withValues(alpha: 0.2),
                      size: 80,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'No gifts available yet.',
                      style: TextStyle(color: Colors.white60, fontSize: 18),
                    ),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                final auth = context.read<AuthProvider>();
                if (auth.userId != null) {
                  await provider.refreshGifts();
                }
              },
              color: const Color(0xFF6366F1),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 100), // Extra padding for FAB
                itemCount: provider.gifts.length,
                itemBuilder: (context, index) {
                  final gift = provider.gifts[index];
                  return _buildGiftTile(context, gift, index);
                },
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showClaimGiftDialog(context),
        backgroundColor: const Color(0xFF6366F1),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          'CLAIM GIFT',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
      ).animate().scale(delay: 800.ms, curve: Curves.easeOutBack),
    );
  }

  void _showClaimGiftDialog(BuildContext context) async {
    final giftProvider = context.read<GiftProvider>();
    final auth = context.read<AuthProvider>();
    
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
            child: GlassCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Available Events',
                    style: GoogleFonts.outfit(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Select an event to claim your gift card',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13),
                  ),
                  const SizedBox(height: 24),
                  FutureBuilder<List<dynamic>>(
                    future: giftProvider.getEvents(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: Padding(
                          padding: EdgeInsets.all(40.0),
                          child: CircularProgressIndicator(color: Color(0xFF6366F1)),
                        ));
                      }
                      
                      if (snapshot.hasError) {
                        return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.redAccent)));
                      }

                      final events = snapshot.data ?? [];
                      if (events.isEmpty) {
                        return const Center(child: Text('No active events found.', style: TextStyle(color: Colors.white54)));
                      }

                      return ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: events.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final event = events[index];
                            return InkWell(
                              onTap: () async {
                                Navigator.pop(context);
                                if (auth.userId != null) {
                                  await giftProvider.createGift(
                                    guestId: auth.userId!,
                                    eventId: event['id'],
                                  );
                                }
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.event_available_rounded, color: Color(0xFF6366F1)),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            event['event_name'] ?? 'Mystery Event',
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            event['event_date']?.split('T')[0] ?? 'Upcoming',
                                            style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.add_circle_outline_rounded, color: Colors.white24),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('CANCEL', style: TextStyle(color: Colors.white.withValues(alpha: 0.5))),
                  ),
                ],
              ),
            ),
          ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack).fadeIn();
        },
      ),
    );
  }

  Widget _buildGiftTile(BuildContext context, Gift gift, int index) {
    Color statusColor;
    IconData statusIcon;
    String statusText;

    switch (gift.status) {
      case 'locked':
        statusColor = const Color(0xFF6366F1);
        statusIcon = Icons.lock_outline_rounded;
        statusText = 'LOCKED';
        break;
      case 'unlocked':
        statusColor = const Color(0xFF10B981);
        statusIcon = Icons.qr_code_2_rounded;
        statusText = 'UNLOCKED';
        break;
      case 'redeemed':
      default:
        statusColor = Colors.white24;
        statusIcon = Icons.verified_rounded;
        statusText = 'REDEEMED';
        break;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => GiftDetailScreen(
                giftId: gift.id,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(24),
        child: GlassCard(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              // Icon Container
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Icon(statusIcon, color: statusColor, size: 30),
              ),
              const SizedBox(width: 20),
              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gift Pass',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Event: ${gift.eventId}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
              // Status Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText,
                  style: GoogleFonts.outfit(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: Colors.white24),
            ],
          ),
        ),
      ).animate(delay: (100 * index).ms).fadeIn().slideX(begin: 0.2, end: 0),
    );
  }
}
