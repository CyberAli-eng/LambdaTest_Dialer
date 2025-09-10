import 'dart:io';
import 'dart:async'; // Added for Timer
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/crm_contact.dart';
import '../services/crm_service.dart';
import '../screens/contact_details_page.dart';
import '../services/local_call_log_service.dart';
import '../widgets/contact_list_item.dart';
import '../utils/debouncer.dart'; // Added the new import

class ContactsTab extends StatefulWidget {
  final void Function(String, String, String, String) onCall;
  const ContactsTab({super.key, required this.onCall});

  @override
  State<ContactsTab> createState() => _ContactsTabState();
}

class _ContactsTabState extends State<ContactsTab> {
  final CRMService _crmService = CRMService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final _searchDebouncer = Debouncer(milliseconds: 500); // 🐛 New debouncer instance

  List<CRMContact> _allContacts = [];
  List<CRMContact> _filteredContacts = [];
  bool _loading = true;
  bool _error = false;
  String _errorMessage = '';
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      _searchDebouncer.run(() => _applyFilter());
    });
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    try {
      setState(() {
        _loading = true;
        _error = false;
        _errorMessage = '';
      });

      final contacts = await _crmService.fetchContacts();

      setState(() {
        _allContacts = contacts;
        _filteredContacts = contacts;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = true;
        _errorMessage = e.toString();
      });
      debugPrint("❌ Failed to load contacts: $e");
    }
  }

  void _applyFilter() {
    final query = _searchController.text.toLowerCase().trim();
    if (query.isEmpty) {
      setState(() => _filteredContacts = _allContacts);
      return;
    }

    setState(() {
      _filteredContacts = _allContacts.where((contact) {
        final nameMatch = contact.name.toLowerCase().contains(query);
        final phoneMatch = contact.phoneNumber.toLowerCase().contains(query);
        final allPhonesMatch = contact.allPhoneNumbers.any(
                (phone) => phone.toLowerCase().contains(query)
        );

        return nameMatch || phoneMatch || allPhonesMatch;
      }).toList();
    });
  }

  Future<void> _refreshContacts() async {
    if (_refreshing) return;

    setState(() => _refreshing = true);

    try {
      final contacts = await _crmService.refreshContacts();
      setState(() {
        _allContacts = contacts;
        _filteredContacts = contacts;
        _error = false;
        _errorMessage = '';
      });

      if (_searchController.text.isNotEmpty) {
        _applyFilter();
      }
    } catch (e) {
      setState(() {
        _error = true;
        _errorMessage = e.toString();
      });
    } finally {
      setState(() => _refreshing = false);
    }
  }

  void _showContactActionSheet(BuildContext context, CRMContact contact) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundImage: contact.pictureUrl.isNotEmpty
                            ? FileImage(File(contact.pictureUrl))
                            : null,
                        child: contact.pictureUrl.isEmpty
                            ? Text(
                          contact.name.isNotEmpty
                              ? contact.name[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        )
                            : null,
                        backgroundColor: contact.pictureUrl.isEmpty
                            ? Colors.blue.shade700
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              contact.name.isNotEmpty ? contact.name : 'Unknown',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (contact.phoneNumber.isNotEmpty)
                              Text(
                                contact.phoneNumber,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1),

                // Phone options
                if (contact.allPhoneNumbers.length > 1)
                  ...contact.allPhoneNumbers.map((phone) => ListTile(
                    leading: Icon(Icons.phone, color: Colors.blue.shade700),
                    title: Text(phone),
                    subtitle: Text(phone == contact.phoneNumber ? 'Primary' : ''),
                    onTap: () {
                      Navigator.pop(context);
                      _makeCall(contact.name, phone);
                    },
                  )).toList()
                else
                  ListTile(
                    leading: Icon(Icons.phone, color: Colors.blue.shade700),
                    title: Text(contact.phoneNumber),
                    onTap: () {
                      Navigator.pop(context);
                      _makeCall(contact.name, contact.phoneNumber);
                    },
                  ),

                // View details
                ListTile(
                  leading: Icon(Icons.person, color: Colors.blue.shade700),
                  title: const Text('View Details'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => ContactDetailsPage(contact: contact),
                      ),
                    );
                  },
                ),

                // Add to favorites (new feature)
                Consumer<LocalCallLogService>(
                  builder: (context, logService, child) {
                    final hasCalls = logService.getLogsForPhone(contact.phoneNumber).isNotEmpty;
                    return ListTile(
                      leading: Icon(Icons.star, color: Colors.amber.shade700),
                      title: const Text('View Call History'),
                      onTap: () {
                        Navigator.pop(context);
                        // You could navigate to call logs filtered by this contact
                        _showCallHistoryForContact(contact);
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _makeCall(String contactName, String phoneNumber) {
    final script = 'Calling $contactName';
    final myDetails = 'Business call';
    widget.onCall(contactName, phoneNumber, script, myDetails);
  }

  void _showCallHistoryForContact(CRMContact contact) {
    // This could show a dialog or navigate to call logs filtered by this contact
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Call history for ${contact.name}')),
    );
  }

  Widget _buildContactList() {
    if (_filteredContacts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.contacts_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              _searchController.text.isNotEmpty
                  ? 'No contacts found for "${_searchController.text}"'
                  : 'No contacts available',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            if (_searchController.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: ElevatedButton(
                  onPressed: () {
                    _searchController.clear();
                    _applyFilter();
                  },
                  child: const Text('Clear Search'),
                ),
              ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshContacts,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _filteredContacts.length,
        itemBuilder: (context, index) {
          final contact = _filteredContacts[index];
          return ContactListItem(
            contact: contact,
            onTap: () => _showContactActionSheet(context, contact),
            onCall: () => _makeCall(contact.name, contact.phoneNumber),
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Loading contacts...',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red.shade400,
            ),
            const SizedBox(height: 16),
            const Text(
              'Failed to load contacts',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadContacts,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade700,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _searchDebouncer.cancel(); // 🐛 Added to prevent memory leaks
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search contacts...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _applyFilter();
                  },
                )
                    : null,
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),

          // Contacts Count
          if (!_loading && !_error && _filteredContacts.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              alignment: Alignment.centerLeft,
              child: Text(
                '${_filteredContacts.length} contact${_filteredContacts.length == 1 ? '' : 's'}',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 14,
                ),
              ),
            ),

          // Content
          Expanded(
            child: _loading
                ? _buildLoadingState()
                : _error
                ? _buildErrorState()
                : _buildContactList(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _refreshContacts,
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        tooltip: 'Refresh contacts',
        child: _refreshing
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(Colors.white),
          ),
        )
            : const Icon(Icons.refresh),
      ),
    );
  }
}
