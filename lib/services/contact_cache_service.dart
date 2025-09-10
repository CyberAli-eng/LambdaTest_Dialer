// lib/services/contact_cache_service.dart
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'crm_service.dart';
import '../models/crm_contact.dart';

/// Simple in-memory cache for contacts + photos to avoid repeated device reads.
class ContactCacheService {
  ContactCacheService._private();
  static final ContactCacheService instance = ContactCacheService._private();

  final CRMService _crm = CRMService();

  List<CRMContact>? _cachedContacts;
  final Map<String, Uint8List?> _photoCache = {}; // key: raw device contact id

  /// Returns list of contacts (device contacts when available, fallback to mock).
  Future<List<CRMContact>> getContacts({bool forceRefresh = false}) async {
    if (_cachedContacts != null && !forceRefresh) return _cachedContacts!;
    final contacts = await _crm.fetchContacts();
    _cachedContacts = contacts;
    return contacts;
  }

  /// Clear cache (call after permissions changed or sync).
  void clear() {
    _cachedContacts = null;
    _photoCache.clear();
  }

  /// Returns raw device contact id extracted from crm id mapping.
  /// Example: mapping id might be "12345_919876543210" -> returns "12345"
  String _deviceIdFromMappedId(String mappedId) {
    if (mappedId.contains('_')) return mappedId.split('_').first;
    return mappedId;
  }

  /// Fetches contact photo bytes for a mapped CRMContact id.
  /// Will return null if no photo or permission denied.
  Future<Uint8List?> getContactPhoto(String mappedId) async {
    final deviceId = _deviceIdFromMappedId(mappedId);
    if (_photoCache.containsKey(deviceId)) return _photoCache[deviceId];

    try {
      final has = await FlutterContacts.requestPermission();
      if (!has) {
        _photoCache[deviceId] = null;
        return null;
      }
      final c = await FlutterContacts.getContact(deviceId, withPhoto: true);
      final photo = c?.photo;
      _photoCache[deviceId] = photo;
      return photo;
    } catch (e, st) {
      debugPrint('ContactCacheService: getContactPhoto error: $e\n$st');
      _photoCache[deviceId] = null;
      return null;
    }
  }
}
