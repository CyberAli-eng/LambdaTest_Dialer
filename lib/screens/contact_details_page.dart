import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';

import '../services/local_call_log_service.dart';
import '../models/local_call_log.dart';
import '../models/crm_contact.dart';
import '../models/call_type.dart';
import '../services/contact_cache_service.dart';

class ContactDetailsPage extends StatefulWidget {
  final CRMContact contact;
  const ContactDetailsPage({super.key, required this.contact});

  @override
  State<ContactDetailsPage> createState() => _ContactDetailsPageState();
}

class _ContactDetailsPageState extends State<ContactDetailsPage> {
  Uint8List? _photo;
  bool _loadingPhoto = false;
  late final ContactCacheService _cache;
  final AudioPlayer _player = AudioPlayer();
  String? _playingPath;

  @override
  void initState() {
    super.initState();
    _cache = ContactCacheService.instance;
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    setState(() => _loadingPhoto = true);
    final bytes = await _cache.getContactPhoto(widget.contact.id);
    if (mounted) {
      setState(() {
        _photo = bytes;
        _loadingPhoto = false;
      });
    }
  }

  Future<void> _togglePlayback(String path) async {
    if (_playingPath == path) {
      await _player.stop();
      setState(() => _playingPath = null);
      return;
    }

    try {
      await _player.setFilePath(path);
      await _player.play();
      setState(() => _playingPath = path);

      _player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          setState(() => _playingPath = null);
        }
      });
    } catch (e) {
      debugPrint("Playback error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Could not play recording")),
        );
      }
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.contact.name.isNotEmpty
        ? widget.contact.name
        : widget.contact.phoneNumber;

    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: SafeArea(
        child: Consumer<LocalCallLogService>(
          builder: (context, service, _) {
            final logs = service.getLogsForPhone(widget.contact.phoneNumber);

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // --- Contact header ---
                Column(
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: Colors.grey.shade300,
                      backgroundImage:
                      _photo != null ? MemoryImage(_photo!) : null,
                      child: _photo == null
                          ? (_loadingPhoto
                          ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(),
                      )
                          : Text(
                        name.isNotEmpty ? name[0] : '?',
                        style: const TextStyle(fontSize: 24),
                      ))
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Text(widget.contact.name,
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    Text(widget.contact.phoneNumber,
                        style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
                const Divider(height: 32),

                // --- Logs ---
                if (logs.isEmpty)
                  const Center(child: Text("No call history yet")),
                ...logs.map((log) => _buildLogTile(log)).toList(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildLogTile(LocalCallLog log) {
    final d = log.callEnd.difference(log.callStart);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Call type & date
            Row(
              children: [
                _typeIcon(log),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _formatDate(log.callStart),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text("${d.inMinutes}m ${d.inSeconds % 60}s"),
              ],
            ),
            const SizedBox(height: 6),

            // Feedback
            if (log.rating != null || log.tag != null || log.notes != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (log.rating != null)
                    Row(
                      children: List.generate(
                        5,
                            (i) => Icon(
                          i < (log.rating ?? 0)
                              ? Icons.star
                              : Icons.star_border,
                          color: Colors.amber,
                          size: 18,
                        ),
                      ),
                    ),
                  if (log.tag != null)
                    Text("🏷 ${log.tag}",
                        style: const TextStyle(
                            fontStyle: FontStyle.italic, color: Colors.blue)),
                  if (log.notes != null) Text("📝 ${log.notes}"),
                  const SizedBox(height: 6),
                ],
              ),

            // Recording
            if (log.recordingPath != null &&
                log.recordingPath!.isNotEmpty) ...[
              Row(
                children: [
                  IconButton(
                    icon: Icon(
                      _playingPath == log.recordingPath
                          ? Icons.pause_circle
                          : Icons.play_circle,
                      size: 32,
                      color: Colors.green,
                    ),
                    onPressed: () => _togglePlayback(log.recordingPath!),
                  ),
                  Expanded(
                    child: Text(
                      log.recordingPath!.split('/').last,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _typeIcon(LocalCallLog log) {
    final ct = log.callType;
    if (ct == null) {
      return Icon(log.missed ? Icons.call_missed : Icons.call);
    }
    switch (ct) {
      case CallType.incoming:
        return const Icon(Icons.call_received, color: Colors.green);
      case CallType.outgoing:
        return const Icon(Icons.call_made, color: Colors.blue);
      case CallType.missed:
        return const Icon(Icons.call_missed, color: Colors.red);
      case CallType.blocked:
        return const Icon(Icons.block, color: Colors.black54);
    }
  }

  String _formatDate(DateTime d) =>
      '${d.year}-${_2(d.month)}-${_2(d.day)}  ${_2(d.hour)}:${_2(d.minute)}';
  String _2(int v) => v.toString().padLeft(2, '0');
}
