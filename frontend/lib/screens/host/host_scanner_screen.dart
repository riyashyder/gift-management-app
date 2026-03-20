import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/glass_card.dart';

class HostScannerScreen extends StatefulWidget {
  final String? initialHostId;
  final String? initialHostName;

  const HostScannerScreen({
    super.key,
    this.initialHostId,
    this.initialHostName,
  });

  @override
  State<HostScannerScreen> createState() => _HostScannerScreenState();
}

class _HostScannerScreenState extends State<HostScannerScreen> {
  final ApiService _api = ApiService();
  final MobileScannerController _scannerController = MobileScannerController();

  bool _isProcessing = false;
  String? _resultMessage;
  bool? _isSuccess;
  final TextEditingController _hostIdController = TextEditingController();
  bool _hostIdSet = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialHostId != null) {
      _hostIdController.text = widget.initialHostId!;
      _hostIdSet = true;
    }
  }

  @override
  void dispose() {
    _scannerController.dispose();
    _hostIdController.dispose();
    super.dispose();
  }

  Future<void> _handleBarcode(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    final qrToken = barcode.rawValue!;
    if (!qrToken.startsWith('GIFT-')) return;

    setState(() {
      _isProcessing = true;
      _resultMessage = null;
      _isSuccess = null;
    });

    _scannerController.stop();

    try {
      final result = await _api.redeemGift(
        qrToken: qrToken,
        hostId: _hostIdController.text.trim(),
      );

      setState(() {
        _isProcessing = false;
        _isSuccess = true;
        _resultMessage = result['message'] ?? 'Gift redeemed successfully!';
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _isSuccess = false;
        _resultMessage = e.toString();
      });
    }
  }

  void _resetScanner() {
    setState(() {
      _resultMessage = null;
      _isSuccess = null;
      _isProcessing = false;
    });
    _scannerController.start();
  }

  @override
  Widget build(BuildContext context) {
    if (!_hostIdSet) return _buildHostOnboarding();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background Glow
          Positioned(
            top: -100,
            left: -100,
            child:
                Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        color: const Color(0xFF27AE60).withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                    )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scale(
                      begin: const Offset(1, 1),
                      end: const Offset(1.5, 1.5),
                      duration: 2.seconds,
                    ),
          ),

          // Scanner
          MobileScanner(
            controller: _scannerController,
            onDetect: _handleBarcode,
          ),

          // Custom Scanner Overlay
          _buildScannerOverlay(),

          // UI Controls
          _buildScannerControls(),

          // Status Overlays
          if (_isProcessing)
            const Scaffold(
              backgroundColor: Colors.transparent,
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFF10B981)),
              ),
            ),
          if (_resultMessage != null) _buildResultOverlay(),
        ],
      ),
    );
  }

  Widget _buildHostOnboarding() {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Icon(
                Icons.security_rounded,
                color: Color(0xFF10B981),
                size: 80,
              ).animate().scale().fadeIn(),
              const SizedBox(height: 24),
              Text(
                'Host Verification',
                style: GoogleFonts.outfit(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter your Host ID to authorize redemption',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60),
              ),
              if (widget.initialHostName != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    'Welcome, ${widget.initialHostName}',
                    style: const TextStyle(
                      color: Color(0xFF10B981),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              const SizedBox(height: 40),
              GlassCard(
                child: Column(
                  children: [
                    TextField(
                      controller: _hostIdController,
                      style: const TextStyle(color: Colors.white),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Host Access ID',
                        labelStyle: const TextStyle(color: Colors.white70),
                        prefixIcon: const Icon(
                          Icons.key_rounded,
                          color: Colors.white30,
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.05),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: Color(0xFF10B981),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _hostIdController.text.trim().isEmpty
                            ? null
                            : () {
                                // Store host info in AuthProvider
                                context.read<AuthProvider>().setUser(
                                  userId: _hostIdController.text.trim(),
                                  userName: widget.initialHostName ?? 'Host',
                                  role: 'host',
                                );
                                setState(() => _hostIdSet = true);
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Start Redemption Session'),
                      ),
                    ),
                  ],
                ),
              ).animate().slideY(begin: 0.2, end: 0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScannerOverlay() {
    return Container(
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45)),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(
                  color: const Color(0xFF10B981).withValues(alpha: 0.5),
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(32),
              ),
              child: Stack(
                children: [
                  // Inner scanning line
                  const _ScanningLine(),

                  // Corners
                  ...[
                    Alignment.topLeft,
                    Alignment.topRight,
                    Alignment.bottomLeft,
                    Alignment.bottomRight,
                  ].map((align) {
                    return Align(
                      alignment: align,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 40),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              borderRadius: BorderRadius.circular(30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Ready to Scan',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (widget.initialHostName != null)
                    Text(
                      'Host: ${widget.initialHostName}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScannerControls() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => Navigator.pop(context),
              child: GlassCard(
                padding: const EdgeInsets.all(12),
                borderRadius: BorderRadius.circular(12),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: Colors.white,
                ),
              ),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _ctrlBtn(
                  Icons.flash_on_rounded,
                  () => _scannerController.toggleTorch(),
                ),
                const SizedBox(width: 24),
                _ctrlBtn(
                  Icons.cameraswitch_rounded,
                  () => _scannerController.switchCamera(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _ctrlBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: BorderRadius.circular(20),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }

  Widget _buildResultOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.95),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: GlassCard(
            baseColor: _isSuccess! ? const Color(0xFF10B981) : Colors.red,
            opacity: 0.05,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isSuccess!
                      ? Icons.verified_rounded
                      : Icons.error_outline_rounded,
                  color: _isSuccess! ? const Color(0xFF10B981) : Colors.red,
                  size: 80,
                ).animate().scale(curve: Curves.elasticOut),
                const SizedBox(height: 24),
                Text(
                  _isSuccess! ? 'SUCCESS' : 'FAILED',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _resultMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _resetScanner,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black87,
                    ),
                    child: const Text('Next Scan'),
                  ),
                ),
              ],
            ),
          ).animate().slideY(begin: 0.1, end: 0),
        ),
      ),
    );
  }
}

class _ScanningLine extends StatefulWidget {
  const _ScanningLine();

  @override
  State<_ScanningLine> createState() => _ScanningLineState();
}

class _ScanningLineState extends State<_ScanningLine>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: 2.seconds)
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 260 * _ctrl.value),
          child: child,
        );
      },
      child: Container(
        height: 2,
        margin: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF10B981).withValues(alpha: 0.8),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
          color: const Color(0xFF10B981),
        ),
      ),
    );
  }
}
