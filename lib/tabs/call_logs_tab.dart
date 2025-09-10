// call_logs_tab.dart - Improved version
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/local_call_log_service.dart';
import '../models/local_call_log.dart';
import '../widgets/call_log_tile.dart';
import '../widgets/feedback_form_popup.dart';

class CallLogsTab extends StatefulWidget {
  final Future<void> Function(String, String, String, String)? onCall;
  const CallLogsTab({super.key, this.onCall});

  @override
  State<CallLogsTab> createState() => _CallLogsTabState();
}

class _CallLogsTabState extends State<CallLogsTab> {
  final TextEditingController _search = TextEditingController();
  final Map<String, bool> _callingStates = {};
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _search.addListener(_onSearchChanged);
    _loadCallLogs();
  }

  Future<void> _loadCallLogs() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final service = Provider.of<LocalCallLogService>(context, listen: false);
      // Remove this line entirely or replace with:
// This ensures logs are loaded by accessing them
      if (service.logs.isEmpty) {
        // If you need to force a reload, add a method to your service
        // or just access the logs to trigger loading
        service.logs;
      }
      // This will ensure logs are loaded

    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load call logs: ${e.toString()}';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _onSearchChanged() {
    setState(() {});
  }

  Future<void> _handleCall(LocalCallLog log) async {
    if (_callingStates[log.id] == true) return;

    setState(() => _callingStates[log.id] = true);

    try {
      final phoneGranted = await Permission.phone.isGranted;
      final micGranted = await Permission.microphone.isGranted;

      if (!phoneGranted || !micGranted) {
        final statuses = await [Permission.phone, Permission.microphone].request();
        if (!statuses.values.every((s) => s.isGranted)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Phone and microphone permissions are required')),
            );
          }
          return;
        }
      }

      if (widget.onCall != null) {
        await widget.onCall!(
          log.contactName,
          log.phoneNumber,
          "Call script placeholder",
          "My details placeholder",
        );
      }
    } catch (e) {
      debugPrint("Error making call from log: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error making call: ${e.toString()}")),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _callingStates[log.id] = false);
      }
    }
  }

  Future<void> _deleteLog(LocalCallLog log) async {
    try {
      final service = Provider.of<LocalCallLogService>(context, listen: false);
      final deletedLog = log;
      await service.deleteLog(log.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Call log deleted'),
            action: SnackBarAction(
              label: 'UNDO',
              onPressed: () => service.addLog(deletedLog),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete: ${e.toString()}')),
        );
      }
    }
  }

  @override
  void dispose() {
    _search.removeListener(_onSearchChanged);
    _search.dispose();
    _callingStates.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<LocalCallLogService>();
    final items = service.filtered(query: _search.text);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                service.currentFilterTitle,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: "Search by name or number...",
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: service.favoritesOnly ? 'Show all' : 'Show favorites',
                    onPressed: () => service.setFilter(favoritesOnly: !service.favoritesOnly),
                    icon: Icon(
                      service.favoritesOnly ? Icons.star : Icons.star_border,
                      color: service.favoritesOnly ? Colors.amber : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        if (_isLoading)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (_errorMessage != null)
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadCallLogs,
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          )
        else if (items.isEmpty)
            const Expanded(
              child: Center(
                child: Text(
                  'No call logs found',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final log = items[index];
                  final isCalling = _callingStates[log.id] ?? false;

                  return Dismissible(
                    key: ValueKey(log.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      color: Colors.red,
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (_) => _deleteLog(log),
                    child: Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: CallLogTile(
                        log: log,
                        isCalling: isCalling,
                        onCallPressed: () => _handleCall(log),
                        onFavoritePressed: () {
                          final logService = Provider.of<LocalCallLogService>(
                            context,
                            listen: false,
                          );
                          logService.updateLog(log.copyWith(isFavorite: !log.isFavorite));
                        },
                        onFeedbackPressed: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                            ),
                            builder: (_) => FeedbackFormPopup(
                              contactName: log.contactName,
                              phoneNumber: log.phoneNumber,
                              callStart: log.callStart,
                              callEnd: log.callEnd,
                              onSave: (updatedLog) {
                                final logService = Provider.of<LocalCallLogService>(
                                  context,
                                  listen: false,
                                );
                                logService.updateLog(updatedLog);
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
      ],
    );
  }
}