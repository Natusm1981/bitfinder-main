import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/wallet_challenge.dart';

class ChallengeLoader {
  static const String _assetPath = 'assets/wallet_challenges.json';
  static const String _cacheKey = 'wallet_challenges_json';
  static const Duration _downloadTimeout = Duration(seconds: 5);
  static final Uri _source = Uri.https(
    's3.us-east-1.amazonaws.com',
    '/mantovani.net.br/button-sounds/wallet_challenges.json',
  );
  static Future<WalletChallengeCollection>? _catalog;

  /// Share one catalog load across screens for the duration of the launch.
  static Future<WalletChallengeCollection> loadChallenges() =>
      _catalog ??= _loadChallenges();

  static Future<WalletChallengeCollection> _loadChallenges() async {
    String? downloaded;
    WalletChallengeCollection? remote;
    final client = HttpClient();
    try {
      downloaded = await _download(client).timeout(_downloadTimeout);
      remote = _parse(downloaded);
    } catch (error) {
      debugPrint('Could not download wallet challenges: $error');
    } finally {
      client.close(force: true);
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      if (remote != null) {
        if (!await prefs.setString(_cacheKey, downloaded!)) {
          debugPrint('Could not save the wallet challenge catalog.');
        }
      } else {
        final cached = prefs.getString(_cacheKey);
        if (cached != null) return _parse(cached);
      }
    } catch (error) {
      debugPrint('Could not use the wallet challenge cache: $error');
    }

    return remote ?? _parse(await rootBundle.loadString(_assetPath));
  }

  static Future<String> _download(HttpClient client) async {
    final request = await client.getUrl(_source);
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${response.statusCode}', uri: _source);
    }
    return response.transform(utf8.decoder).join();
  }

  static WalletChallengeCollection _parse(String content) {
    final catalog = WalletChallengeCollection.fromJson(
      jsonDecode(content) as Map<String, dynamic>,
    );
    final ids = <int>{};
    if (catalog.challenges.isEmpty ||
        catalog.challenges.any((challenge) => !ids.add(challenge.id))) {
      throw const FormatException('Empty catalog or duplicate challenge IDs.');
    }
    return catalog;
  }

  /// Get challenges filtered by solved status
  static Future<List<WalletChallenge>> getChallengesBySolvedStatus({
    required bool solved,
  }) async {
    final collection = await loadChallenges();
    return collection.challenges.where((c) => c.solved == solved).toList();
  }

  /// Get challenge by ID
  static Future<WalletChallenge?> getChallengeById(int id) async {
    final collection = await loadChallenges();
    try {
      return collection.challenges.firstWhere((c) => c.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get challenges by difficulty range (bits)
  static Future<List<WalletChallenge>> getChallengesByBitsRange({
    required int minBits,
    required int maxBits,
  }) async {
    final collection = await loadChallenges();
    return collection.challenges
        .where((c) => c.bits >= minBits && c.bits <= maxBits)
        .toList();
  }
}
