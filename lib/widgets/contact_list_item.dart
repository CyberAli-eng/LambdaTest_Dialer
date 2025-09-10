// contact_list_item.dart
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/crm_contact.dart';

class ContactListItem extends StatelessWidget {
  final CRMContact contact;
  final VoidCallback onTap;
  final VoidCallback onCall;

  const ContactListItem({
    super.key,
    required this.contact,
    required this.onTap,
    required this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: CircleAvatar(
        radius: 24,
        backgroundImage: contact.pictureUrl.isNotEmpty
            ? FileImage(File(contact.pictureUrl))
            : null,
        backgroundColor: contact.pictureUrl.isEmpty
            ? Theme.of(context).primaryColor
            : null,
        child: contact.pictureUrl.isEmpty
            ? Text(
          contact.name.isNotEmpty ? contact.name[0].toUpperCase() : '?',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        )
            : null,
      ),
      title: Text(
        contact.name.isNotEmpty ? contact.name : 'Unknown',
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: contact.phoneNumber.isNotEmpty
          ? Text(
        contact.phoneNumber,
        style: TextStyle(
          fontSize: 14,
          color: Colors.grey.shade600,
        ),
        overflow: TextOverflow.ellipsis,
      )
          : null,
      trailing: contact.allPhoneNumbers.length > 1
          ? IconButton(
        icon: const Icon(Icons.more_vert),
        onPressed: onTap,
      )
          : IconButton(
        icon: Icon(Icons.call, color: Colors.green.shade600),
        onPressed: onCall,
      ),
      onTap: onTap,
    );
  }
}