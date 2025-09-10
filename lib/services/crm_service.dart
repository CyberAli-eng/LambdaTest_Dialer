import 'dart:async';
import 'package:permission_handler/permission_handler.dart'; // Still useful for explicit permission status check
import 'package:flutter_contacts/flutter_contacts.dart' as fc; // Using flutter_contacts aliased as fc
import '../models/crm_contact.dart';
import '../models/local_call_log.dart';


class CRMService {
  static final CRMService _instance = CRMService._internal();
  factory CRMService() => _instance;
  CRMService._internal();

  List<CRMContact>? _cachedContacts;
  DateTime? _lastFetchTime;

  /// Fetches contacts from the device and caches them.
  ///
  /// Set [forceRefresh] to `true` to bypass the cache and fetch the latest contacts.
  Future<List<CRMContact>> fetchContacts({bool forceRefresh = false}) async {
    // Return cached contacts if they exist and are not stale
    if (!forceRefresh &&
        _cachedContacts != null &&
        _lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!) < const Duration(minutes: 5)) {
      return _cachedContacts!;
    }

    // Check and request contacts permission
    var status = await Permission.contacts.status;
    if (!status.isGranted) {
      status = await Permission.contacts.request();
      if (!status.isGranted) {
        print("❌ Contacts permission denied via permission_handler.");
        return _cachedContacts ?? [];
      }
    }

    try {
      // Fetch contacts from device using 'flutter_contacts'
      final deviceContacts = await fc.FlutterContacts.getContacts(
        withProperties: true, // Get phone numbers, emails, etc.
        withPhoto: false,     // This is the equivalent for not fetching the photo/thumbnail data
      );

      final contacts = deviceContacts
          .where((contact) =>
      contact.phones.isNotEmpty && // Filter out contacts with no phone numbers
          contact.phones.any((phone) => phone.number.isNotEmpty)
      )
          .map((contact) {
        // Get the first available phone number
        final phone = contact.phones.firstWhere(
              (p) => p.number.isNotEmpty,
          orElse: () => contact.phones.first,
        ).number; // Access the number string

        // Get all phone numbers for this contact
        final allPhones = contact.phones
            .where((p) => p.number.isNotEmpty)
            .map((p) => p.number)
            .toList();

        return CRMContact(
          id: contact.id, // flutter_contacts: Contact object has an 'id' field
          name: contact.displayName, // flutter_contacts: uses 'displayName'
          phoneNumber: _normalizePhoneNumber(phone),
          allPhoneNumbers: allPhones,
          pictureUrl: "", // Set to empty if not fetching/using photos
        );
      })
          .toList();

      _cachedContacts = contacts;
      _lastFetchTime = DateTime.now();

      return contacts;
    } catch (e) {
      print("❌ Error fetching contacts using flutter_contacts: $e");
      return _cachedContacts ?? [];
    }
  }

  String _normalizePhoneNumber(String phone) {
    // Remove all non-digit characters except plus sign at the beginning
    return phone.replaceAll(RegExp(r'[^\d+]'), '');
  }

  Future<List<CRMContact>> refreshContacts() {
    return fetchContacts(forceRefresh: true);
  }

  void clearCache() {
    _cachedContacts = null;
    _lastFetchTime = null;
  }

  /// Placeholder for saving call feedback to a CRM.
  Future<bool> saveFeedback(LocalCallLog log, {String? feedbackText, Map<String, dynamic>? additionalFeedbackData}) async {
    print("ℹ️ CRMService: Attempting to save feedback for log ID: ${log.id}");
    if (feedbackText != null) {
      print("Feedback text: $feedbackText");
    }
    if (additionalFeedbackData != null) {
      print("Additional feedback data: $additionalFeedbackData");
    }

    await Future.delayed(const Duration(seconds: 1)); // Simulate network latency
    bool success = true; // Assume success for this placeholder

    if (success) {
      print("✅ Feedback for log ID: ${log.id} saved successfully.");
      return true;
    } else {
      print("❌ Failed to save feedback for log ID: ${log.id}.");
      return false;
    }
  }
}
