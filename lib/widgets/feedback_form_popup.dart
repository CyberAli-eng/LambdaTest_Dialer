import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';

import '../models/local_call_log.dart';
import '../models/call_type.dart';
import '../services/local_call_log_service.dart';

class FeedbackFormPopup extends StatefulWidget {
  final String? contactName;
  final String? phoneNumber;
  final DateTime callStart;
  final DateTime callEnd;

  final void Function(LocalCallLog updated) onSave;
  final String? existingId;

  final int? initialRating;
  final String? initialNotes;
  final String? initialTag;
  final String? initialRecordingPath;
  final bool? initialBlocked;
  final CallType? initialCallType;

  const FeedbackFormPopup({
    super.key,
    required this.contactName,
    required this.phoneNumber,
    required this.callStart,
    required this.callEnd,
    required this.onSave,
    this.existingId,
    this.initialRating,
    this.initialNotes,
    this.initialTag,
    this.initialRecordingPath,
    this.initialBlocked,
    this.initialCallType,
  });

  @override
  State<FeedbackFormPopup> createState() => _FeedbackFormPopupState();
}

class _FeedbackFormPopupState extends State<FeedbackFormPopup> {
  int _rating = 0;
  String _tag = "Follow-up";
  final TextEditingController _notesController = TextEditingController();

  final List<String> _tags = [
    "General",
    "Important",
    "Follow-up",
    "Interested",
    "Not Interested",
    "Callback Needed",
    "Closed",
    "Wrong Number",
    "Spam",
  ];

  String? _recordingPath;
  late AudioPlayer _player;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _rating = widget.initialRating ?? 0;
    _notesController.text = widget.initialNotes ?? '';
    _tag = widget.initialTag ?? "Follow-up";
    _recordingPath = widget.initialRecordingPath;
    _player = AudioPlayer();
  }

  Future<void> _togglePlayback() async {
    if (_recordingPath == null) return;

    if (_isPlaying) {
      await _player.pause();
      setState(() => _isPlaying = false);
    } else {
      try {
        await _player.setFilePath(_recordingPath!);
        await _player.play();
        setState(() => _isPlaying = true);

        _player.playerStateStream.listen((state) {
          if (state.processingState == ProcessingState.completed) {
            setState(() => _isPlaying = false);
          }
        });
      } catch (e) {
        debugPrint("Playback error: $e");
      }
    }
  }

  Future<void> _submitFeedback() async {
    final duration = widget.callEnd.difference(widget.callStart);
    final id = widget.existingId ??
        "${widget.phoneNumber}-${widget.callStart.millisecondsSinceEpoch}";

    final log = LocalCallLog(
      id: id,
      contactName: widget.contactName ?? "Unknown",
      phoneNumber: widget.phoneNumber ?? "",
      callStart: widget.callStart,
      callEnd: widget.callEnd,
      missed: false,
      durationSeconds: duration.inSeconds,
      rating: _rating == 0 ? null : _rating,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      tag: _tag,
      recordingPath: _recordingPath,
      callType: widget.initialCallType,
      blocked: widget.initialBlocked,
    );

    // Save into Hive call logs
    final service = Provider.of<LocalCallLogService>(context, listen: false);
    await service.addLog(log);

    // Return to caller
    widget.onSave(log);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Feedback saved ✅")),
      );
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _player.dispose();
    super.dispose();
  }

  // Helper method to format call type
  String _formatCallType(CallType type) {
    switch (type) {
      case CallType.incoming:
        return "Incoming";
      case CallType.outgoing:
        return "Outgoing";
      case CallType.missed:
        return "Missed";
      case CallType.blocked:
        return "Blocked";
      default:
        return "";
    }
  }

  @override
  Widget build(BuildContext context) {
    final duration = widget.callEnd.difference(widget.callStart);

    return Material(
      type: MaterialType.card,
      borderRadius: BorderRadius.circular(16),
      elevation: 6,
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Text(
                  "Call Feedback",
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 10),
              Text("📞 ${widget.contactName ?? "Unknown"}"),
              Text("☎️ ${widget.phoneNumber ?? "-"}"),
              Text("⏱ Duration: ${duration.inMinutes}m ${duration.inSeconds % 60}s"),
              if (widget.initialCallType != null)
                Text("📞 Type: ${_formatCallType(widget.initialCallType!)}"),
              if (widget.initialBlocked == true)
                Text("🚫 Blocked Call"),
              const Divider(height: 24),

              // ⭐ Rating
              const Text("Rate this call:"),
              Row(
                children: List.generate(5, (index) {
                  return IconButton(
                    icon: Icon(
                      index < _rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    ),
                    onPressed: () => setState(() => _rating = index + 1),
                  );
                }),
              ),
              const SizedBox(height: 8),

              // 🏷 Tag dropdown
              DropdownButtonFormField<String>(
                value: _tag,
                items: _tags
                    .map((tag) =>
                    DropdownMenuItem(value: tag, child: Text(tag)))
                    .toList(),
                onChanged: (v) => setState(() => _tag = v!),
                decoration: const InputDecoration(labelText: "Tag"),
              ),
              const SizedBox(height: 12),

              // Notes
              TextField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: "Notes",
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 20),

              // 🎙 Playback controls
              if (_recordingPath != null) ...[
                Text("Recording:",
                    style: Theme.of(context).textTheme.bodyLarge),
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        _isPlaying
                            ? Icons.pause_circle_filled
                            : Icons.play_circle_filled,
                        size: 40,
                        color: Colors.blue,
                      ),
                      onPressed: _togglePlayback,
                    ),
                    Expanded(
                      child: Text(
                        _recordingPath!.split('/').last,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],

              // ✅ Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.save),
                  label: const Text("Save Feedback"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _submitFeedback,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}