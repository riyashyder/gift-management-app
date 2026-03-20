import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../../widgets/glass_card.dart';

class UserSetupScreen extends StatefulWidget {
  final String role; // 'guest' or 'host'

  const UserSetupScreen({super.key, required this.role});

  @override
  State<UserSetupScreen> createState() => _UserSetupScreenState();
}

class _UserSetupScreenState extends State<UserSetupScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _eventNameController = TextEditingController();

  bool _isLoading = false;
  String? _error;

  Future<void> _setupAndProceed() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // 1. Create User
      final user = await _api.createUser(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        role: widget.role,
      );
      final userId = user.id;

      // 2. Create/Select Event (For demo purposes, we create a new one each time or we could list)
      final eventResponse = await _api.createEvent(
        eventName: _eventNameController.text.trim().isEmpty
            ? 'New Year Celebration'
            : _eventNameController.text.trim(),
        eventDate: DateTime.now().toIso8601String(),
      );
      final eventId = eventResponse['event']['id'];

      // 3. Return IDs to previous screen to navigate to Guest/Host flows
      if (mounted) {
        Navigator.pop(context, {
          'userId': userId,
          'eventId': eventId,
          'userName': _nameController.text.trim(),
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isGuest = widget.role == 'guest';
    final themeColor = isGuest
        ? const Color(0xFF6366F1)
        : const Color(0xFF10B981);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: Text('${widget.role.toUpperCase()} SETUP'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
      ),
      body: Container(
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF1E1B4B),
              themeColor.withValues(alpha: 0.1),
              const Color(0xFF0F172A),
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const SizedBox(height: 20),
              Icon(
                isGuest
                    ? Icons.person_add_rounded
                    : Icons.admin_panel_settings_rounded,
                size: 80,
                color: themeColor,
              ).animate().scale().fadeIn(),
              const SizedBox(height: 24),
              Text(
                'Create Your Profile',
                style: GoogleFonts.outfit(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter details to start the real-time demo',
                style: TextStyle(color: Colors.white60),
              ),
              const SizedBox(height: 40),
              GlassCard(
                child: Column(
                  children: [
                    _buildTextField(
                      controller: _nameController,
                      label: 'Full Name',
                      icon: Icons.badge_outlined,
                      themeColor: themeColor,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _phoneController,
                      label: 'Phone Number',
                      icon: Icons.phone_android_rounded,
                      themeColor: themeColor,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _eventNameController,
                      label: 'Event Name (Optional)',
                      icon: Icons.celebration_rounded,
                      themeColor: themeColor,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ],
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                                if (_nameController.text.trim().isEmpty ||
                                    _phoneController.text.trim().isEmpty) {
                                  setState(
                                    () =>
                                        _error = 'Name and Phone are required',
                                  );
                                  return;
                                }
                                _setupAndProceed();
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: themeColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text('Register & Proceed'),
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color themeColor,
  }) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: Icon(icon, color: Colors.white30),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: themeColor),
        ),
      ),
    );
  }
}
