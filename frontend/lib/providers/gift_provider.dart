import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/gift.dart';
import '../services/api_service.dart';

class GiftProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  List<Gift> _gifts = [];
  bool _isLoading = false;
  String? _error;
  final Map<String, bool> _localScratchState = {};
  Timer? _pollingTimer;
  String? _currentUserId;

  // ── Getters ──
  List<Gift> get gifts => _gifts;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Gift? getGiftById(String id) => _gifts.firstWhere((g) => g.id == id, orElse: () => _gifts.first);

  bool isGiftScratched(String giftId) => _localScratchState[giftId] ?? false;

  // ── Fetch All Gifts ──
  Future<void> fetchUserGifts(String userId, {bool autoClaim = false}) async {
    _currentUserId = userId;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _gifts = await _api.getUserGifts(userId);
      _isLoading = false;
      notifyListeners();
      
      if (autoClaim && _gifts.isEmpty) {
        await checkAndAutoClaimGift(userId);
      } else {
        _startPolling();
      }
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Auto-Claim Logic ──
  Future<void> checkAndAutoClaimGift(String userId) async {
    try {
      final events = await _api.getEvents();
      if (events.isNotEmpty) {
        final firstEventId = events[0]['id'];
        await createGift(guestId: userId, eventId: firstEventId);
      }
    } catch (e) {
      debugPrint('Auto-claim error: $e');
    }
  }

  // ── Create Gift (Legacy/Single) ──
  Future<void> createGift({
    required String guestId,
    required String eventId,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _api.createGift(guestId: guestId, eventId: eventId);
      // Instead of just adding to local list, fetch fresh list to ensure server-side defaults
      await fetchUserGifts(guestId);
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Unlock Gift (after scratch) ──
  Future<void> unlockGift(String giftId) async {
    try {
      final updated = await _api.unlockGift(giftId: giftId);
      _updateGiftInList(updated);
      _localScratchState[giftId] = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Unlock error: $e');
    }
  }

  // ── Refresh Status (polling) ──
  Future<void> refreshGifts({bool silent = false}) async {
    if (_currentUserId == null) return;
    try {
      final updatedGifts = await _api.getUserGifts(_currentUserId!);
      _gifts = updatedGifts;
      notifyListeners();
    } catch (e) {
      if (!silent) {
        _error = e.toString();
        notifyListeners();
      }
    }
  }

  // ── Share Gift ──
  Future<void> recordShare({required String giftId, required String sharedBy}) async {
    try {
      await _api.shareGift(giftId: giftId, sharedBy: sharedBy);
    } catch (e) {
      debugPrint('Record share error: $e');
    }
  }

  void _updateGiftInList(Gift updated) {
    final index = _gifts.indexWhere((g) => g.id == updated.id);
    if (index != -1) {
      _gifts[index] = updated;
    } else {
      _gifts.add(updated);
    }
  }

  // ── Polling ──
  void _startPolling() {
    _stopPolling();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_currentUserId != null) {
        refreshGifts(silent: true);
      }
    });
  }

  void _stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  // ── Mark scratched locally ──
  void markScratched(String giftId) {
    _localScratchState[giftId] = true;
    notifyListeners();
  }

  // ── Get Events ──
  Future<List<dynamic>> getEvents() async {
    try {
      return await _api.getEvents();
    } catch (e) {
      debugPrint('Get events error: $e');
      rethrow;
    }
  }

  // ── Reset all state ──
  void reset() {
    _stopPolling();
    _gifts = [];
    _isLoading = false;
    _error = null;
    _localScratchState.clear();
    _currentUserId = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _stopPolling();
    super.dispose();
  }
}
