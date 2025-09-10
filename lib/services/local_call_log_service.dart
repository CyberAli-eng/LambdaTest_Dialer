import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/local_call_log.dart';
import '../models/call_type.dart';

class LocalCallLogService extends ChangeNotifier {
  static const _boxName = 'call_logs_box';
  late final Box<LocalCallLog> _box;
  final List<LocalCallLog> _logs = [];
  CallType? _currentTypeFilter;
  bool _blockedOnly = false;
  bool _favoritesOnly = false;

  // Pagination
  int _currentPage = 0;
  final int _pageSize = 50;

  LocalCallLogService();

  // Initialize the service
  Future<void> init() async {
    _box = await Hive.openBox<LocalCallLog>(_boxName);
    _loadLogs();
  }

  void _loadLogs() {
    _logs
      ..clear()
      ..addAll(_box.values.toList().reversed);
    notifyListeners();
  }

  // --- Getters ---
  CallType? get currentTypeFilter => _currentTypeFilter;
  bool get blockedOnly => _blockedOnly;
  bool get favoritesOnly => _favoritesOnly;
  List<LocalCallLog> get logs => List.unmodifiable(_logs);

  String get currentFilterTitle {
    if (_favoritesOnly) return 'Favorite Logs';
    if (_blockedOnly) return 'Blocked Calls';
    if (_currentTypeFilter != null) {
      switch (_currentTypeFilter) {
        case CallType.incoming:
          return 'Incoming Calls';
        case CallType.outgoing:
          return 'Outgoing Calls';
        case CallType.missed:
          return 'Missed Calls';
        case CallType.blocked:
          return 'Blocked Calls';
        case null:
          return 'All Calls';
      }
    }
    return 'All Calls';
  }

  // --- Filtering ---
  void setFilter({CallType? type, bool? blockedOnly, bool? favoritesOnly}) {
    _currentTypeFilter = type;
    if (blockedOnly != null) _blockedOnly = blockedOnly;
    if (favoritesOnly != null) _favoritesOnly = favoritesOnly;
    resetPagination();
    notifyListeners();
  }

  List<LocalCallLog> filtered({String query = ''}) {
    Iterable<LocalCallLog> it = _logs;
    final q = query.trim().toLowerCase();

    if (q.isNotEmpty) {
      it = it.where((l) {
        final name = l.contactName.toLowerCase();
        final number = l.phoneNumber.toLowerCase();
        return name.contains(q) || number.contains(q);
      });
    }

    if (_blockedOnly) {
      it = it.where((l) => l.blocked == true);
    }

    if (_currentTypeFilter != null) {
      it = it.where((l) {
        if (l.callType != null) {
          return l.callType == _currentTypeFilter;
        } else {
          return _currentTypeFilter == CallType.missed && l.missed == true;
        }
      });
    }

    if (_favoritesOnly) {
      it = it.where((l) => l.isFavorite);
    }

    return it.toList()..sort((a, b) => b.callStart.compareTo(a.callStart));
  }

  // --- Pagination ---
  List<LocalCallLog> getPaginatedLogs({int page = 0, int limit = 50}) {
    final allLogs = filtered();
    final start = page * limit;
    if (start >= allLogs.length) return [];

    final end = (start + limit).clamp(0, allLogs.length);
    return allLogs.sublist(start, end);
  }

  bool get hasMoreLogs {
    final allLogs = filtered();
    return (_currentPage + 1) * _pageSize < allLogs.length;
  }

  void loadNextPage() {
    if (hasMoreLogs) {
      _currentPage++;
      notifyListeners();
    }
  }

  void resetPagination() {
    _currentPage = 0;
    notifyListeners();
  }

  // --- CRUD Operations ---
  Future<void> addLog(LocalCallLog log) async {
    final existingIndex = _logs.indexWhere((l) => l.id == log.id);
    if (existingIndex >= 0) {
      _logs[existingIndex] = log;
    } else {
      _logs.insert(0, log);
    }
    await _box.put(log.id, log);
    notifyListeners();
  }

  Future<void> updateLog(LocalCallLog updatedLog) => addLog(updatedLog);

  Future<void> deleteLog(String id) async {
    final index = _logs.indexWhere((l) => l.id == id);
    if (index >= 0) {
      _logs.removeAt(index);
      await _box.delete(id);
      notifyListeners();
    }
  }

  Future<void> clearAll() async {
    _logs.clear();
    await _box.clear();
    notifyListeners();
  }

  // --- Call End Handling ---
  // Update finalizeCallWithFeedback to handle call type and missed status
  Future<void> finalizeCallWithFeedback({
    required String callId,
    required int durationSeconds,
    int? rating,
    String? notes,
    String? tag,
    String? recordingPath,
    String? callType,
    bool? missed,
    bool? blocked,
  }) async {
    final logIndex = _logs.indexWhere((log) => log.id == callId);

    if (logIndex == -1) {
      // Create new log with proper call type
      final newLog = LocalCallLog(
        id: callId,
        contactName: 'Unknown',
        phoneNumber: 'Unknown',
        callStart: DateTime.now().subtract(Duration(seconds: durationSeconds)),
        callEnd: DateTime.now(),
        missed: missed ?? false,
        durationSeconds: durationSeconds,
        rating: rating,
        notes: notes,
        tag: tag,
        recordingPath: recordingPath,
        callType: _parseCallType(callType, missed, blocked),
        blocked: blocked,
      );
      await addLog(newLog);
      return;
    }

    final existingLog = _logs[logIndex];
    final updatedLog = existingLog.copyWith(
      durationSeconds: durationSeconds,
      rating: rating,
      notes: notes,
      tag: tag,
      recordingPath: recordingPath,
      callEnd: DateTime.now(),
      callType: _parseCallType(callType, missed, blocked) ?? existingLog.callType,
      blocked: blocked ?? existingLog.blocked,
      missed: missed ?? existingLog.missed,
    );

    await updateLog(updatedLog);
  }

  // Helper method to parse call type
  CallType? _parseCallType(String? typeString, bool? missed, bool? blocked) {
    if (blocked == true) return CallType.blocked;
    if (missed == true) return CallType.missed;

    switch (typeString) {
      case 'incoming':
        return CallType.incoming;
      case 'outgoing':
        return CallType.outgoing;
      case 'missed':
        return CallType.missed;
      case 'blocked':
        return CallType.blocked;
      default:
        return null;
    }
  }

  // Add method to handle immediate call log creation
  Future<void> createCallLogImmediately({
    required String callId,
    required String contactName,
    required String phoneNumber,
    required DateTime callStart,
    required String callType,
    bool missed = false,
    bool blocked = false,
  }) async {
    final log = LocalCallLog(
      id: callId,
      contactName: contactName,
      phoneNumber: phoneNumber,
      callStart: callStart,
      callEnd: callStart, // Will be updated when call ends
      missed: missed,
      durationSeconds: 0, // Will be updated when call ends
      callType: _parseCallType(callType, missed, blocked),
      blocked: blocked,
    );

    await addLog(log);
  }

  // --- Phone Number Utilities ---
  String _normalizePhone(String raw) {
    return raw.replaceAll(RegExp(r'[^\d+]'), '');
  }

  List<LocalCallLog> getLogsForPhone(String phone) {
    final normalized = _normalizePhone(phone);
    return _logs
        .where((log) => _normalizePhone(log.phoneNumber).endsWith(normalized))
        .toList()
      ..sort((a, b) => b.callStart.compareTo(a.callStart));
  }

  Future<void> toggleFavorite(String id) async {
    final index = _logs.indexWhere((l) => l.id == id);
    if (index >= 0) {
      final updated = _logs[index].copyWith(isFavorite: !_logs[index].isFavorite);
      await updateLog(updated);
    }
  }

  Future<void> addRecordingPath(String callId, String path) async {
    final index = _logs.indexWhere((log) => log.id == callId);
    if (index >= 0) {
      final updated = _logs[index].copyWith(recordingPath: path);
      await updateLog(updated);
    }
  }

  Future<void> addRecordingPathToLatestForPhone(String phone, String path) async {
    final logs = getLogsForPhone(phone);
    if (logs.isNotEmpty) {
      final latest = logs.first;
      final updated = latest.copyWith(recordingPath: path);
      await updateLog(updated);
    }
  }

  // --- Initialization ---
  static Future<LocalCallLogService> create() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(LocalCallLogAdapter());
    }

    final service = LocalCallLogService();
    await service.init();
    return service;
  }

  @override
  void dispose() {
    _box.close();
    super.dispose();
  }
}