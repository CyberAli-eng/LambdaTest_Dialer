import 'package:flutter/material.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:provider/provider.dart';

import '../models/local_call_log.dart';
import '../models/call_type.dart';
import '../services/local_call_log_service.dart';

class CallLogTile extends StatelessWidget {
  final LocalCallLog log;
  final void Function()? onCallPressed;
  final void Function()? onFavoritePressed;
  final void Function()? onFeedbackPressed;
  final bool isCalling; // Add this parameter

  const CallLogTile({
    super.key,
    required this.log,
    this.onCallPressed,
    this.onFavoritePressed,
    this.onFeedbackPressed,
    this.isCalling = false, // Default to false
  });

  Icon _typeIcon() {
    switch (log.callType) {
      case CallType.incoming:
        return const Icon(Icons.call_received, color: Colors.green);
      case CallType.outgoing:
        return const Icon(Icons.call_made, color: Colors.blue);
      case CallType.missed:
        return const Icon(Icons.call_missed, color: Colors.red);
      case CallType.blocked:
        return const Icon(Icons.block, color: Colors.grey);
      case null: // ✅ handle null
        return const Icon(Icons.call, color: Colors.black);
    }
  }

  @override
  Widget build(BuildContext context) {
    final titleText =
    (log.contactName.isNotEmpty && log.contactName != log.phoneNumber)
        ? log.contactName
        : log.phoneNumber;

    final subtitleLines = <String>[
      if (log.contactName.isNotEmpty && log.contactName != log.phoneNumber)
        log.phoneNumber,
      _friendlyDate(log.callStart),
      "⏱ ${log.duration.inMinutes}m ${log.duration.inSeconds % 60}s",
      if (log.tag != null && log.tag!.isNotEmpty) "🏷 ${log.tag}",
      if (log.notes != null && log.notes!.isNotEmpty) "📝 ${log.notes}",
    ];

    return ListTile(
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: Colors.blue,
        child: Text(
          log.contactName.isNotEmpty
              ? log.contactName[0].toUpperCase()
              : '?',
          style: const TextStyle(color: Colors.white, fontSize: 20),
        ),
      ),
      title: Text(titleText, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        subtitleLines.join(" • "),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Wrap(
        spacing: 8,
        children: [
          // Updated call button with loading indicator
          IconButton(
            icon: isCalling
                ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation(Colors.green),
                strokeWidth: 2,
              ),
            )
                : const Icon(Icons.call, color: Colors.green),
            onPressed: isCalling ? null : onCallPressed,
            tooltip: isCalling ? "Calling..." : "Call",
          ),
          IconButton(
            icon: Icon(
              log.isFavorite ? Icons.star : Icons.star_border,
              color: log.isFavorite ? Colors.amber : Colors.grey,
            ),
            onPressed: onFavoritePressed,
            tooltip: log.isFavorite ? 'Unfavorite' : 'Favorite',
          ),
          IconButton(
            icon: const Icon(Icons.feedback, color: Colors.blue),
            onPressed: onFeedbackPressed,
            tooltip: "Feedback",
          ),
        ],
      ),
    );
  }

  String _friendlyDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) {
      return "Today, ${_hm(dt)}";
    } else if (diff.inDays == 1) {
      return "Yesterday, ${_hm(dt)}";
    }
    return "${dt.year}-${_2(dt.month)}-${_2(dt.day)} ${_hm(dt)}";
  }

  String _hm(DateTime dt) => "${_2(dt.hour % 24)}:${_2(dt.minute)}";
  String _2(int n) => n.toString().padLeft(2, '0');
}