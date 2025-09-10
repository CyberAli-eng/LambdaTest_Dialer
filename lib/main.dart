import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'dart:ui'; // ADD THIS IMPORT

import 'package:flutter/foundation.dart'; // ADD THIS IMPORT
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

import 'tabs/call_logs_tab.dart';
import 'tabs/dial_pad_tab.dart';
import 'tabs/ContactsTab.dart';

import 'services/local_call_log_service.dart';
import 'services/crm_service.dart';
import 'services/analytics_service.dart'; // Make sure this exists

import 'models/crm_contact.dart';
import 'models/local_call_log.dart';
import 'models/call_type.dart';

import 'widgets/feedback_form_popup.dart';

import 'screens/contact_details_page.dart';

// This is an enum to represent the choices in the settings menu.
enum _MenuChoice {
  showAll,
  outgoing,
  incoming,
  missed,
  blocked,
  deleteAll,
  settings
}

// Native channels
const MethodChannel _callChannel =
MethodChannel('com.example.dialer/call_channel');
const MethodChannel _platformChannel =
MethodChannel('com.example.dialer/platform_channel');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Setup global error handling
  FlutterError.onError = (details) {
    AnalyticsService.logError(
      details.exception.toString(),
      details.stack ?? StackTrace.current,
      context: 'FlutterError: ${details.library}',
    );

    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  // Handle platform-level errors
  PlatformDispatcher.instance.onError = (error, stack) {
    AnalyticsService.logError(
      error.toString(),
      stack,
      context: 'PlatformError',
    );
    return true; // Prevent app from closing
  };

  await Hive.initFlutter();

  // Register Hive adapters (use unique typeIds)
  Hive.registerAdapter(CallTypeAdapter()); // typeId: 0
  Hive.registerAdapter(LocalCallLogAdapter()); // typeId: 1

  final logService = await LocalCallLogService.create();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LocalCallLogService>.value(value: logService),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LambdaTest Dial',
      theme: ThemeData(primarySwatch: Colors.blue),
      routes: {
        '/contact': (ctx) {
          final args =
          ModalRoute.of(ctx)!.settings.arguments as Map<String, dynamic>;
          return ContactDetailsPage(
            contact: args['contact'] as CRMContact,
          );
        },
      },
      home: const DialerHome(),
    );
  }
}

class DialerHome extends StatefulWidget {
  const DialerHome({super.key});

  @override
  State<DialerHome> createState() => _DialerHomeState();
}

class _DialerHomeState extends State<DialerHome>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController;
  bool _askedOnce = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 3, vsync: this);

    _setupCallOverlayChannel();
    _ensureBaselinePermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Re-check permissions when app comes to foreground
      _ensureBaselinePermissions();
    }
  }

  /// Ask mic + phone permissions once
  Future<void> _ensureBaselinePermissions() async {
    if (!Platform.isAndroid || _askedOnce) return;
    _askedOnce = true;

    final phone = await Permission.phone.status;
    final mic = await Permission.microphone.status;

    if (!phone.isGranted || !mic.isGranted) {
      await _explainAndRequestPermissions();
    }
  }

  Future<void> _explainAndRequestPermissions() async {
    final didAccept = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Permissions Needed'),
        content: const Text(
          'This app needs:\n\n'
              '• Phone: to place and end calls\n'
              '• Microphone: to record calls\n\n'
              'You can grant them now.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('CANCEL')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('GRANT')),
        ],
      ),
    );

    if (didAccept == true) {
      final permissions = [
        Permission.phone,
        Permission.microphone,
      ];

      if (Platform.isAndroid) {
        final notificationStatus = await Permission.notification.status;
        if (notificationStatus.isDenied) {
          permissions.add(Permission.notification);
        }
      }

      final statuses = await permissions.request();

      // Log each permission result
      for (final permission in permissions) {
        final status = statuses[permission];
        if (status != null) {
          AnalyticsService.logPermissionRequested(
              permission.toString().split('.').last, status.isGranted);
        }
      }
    }
  }

  Future<void> _handleCall(
      String contactName, String phoneNumber, String script, String myDetails) async {
    final logService =
    Provider.of<LocalCallLogService>(context, listen: false);

    // Check overlay permission
    if (Platform.isAndroid) {
      final bool? hasOverlay =
      await _platformChannel.invokeMethod('checkOverlayPermission');

      // If permission is not granted, ask for it and then return.
      if (hasOverlay != true) {
        final go = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Allow overlay'),
            content: const Text(
                'To show the in-call controls above the Phone app, allow "Draw over other apps".'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('LATER')),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('OPEN SETTINGS')),
            ],
          ),
        );
        if (go == true) {
          await _platformChannel.invokeMethod('requestOverlayPermission');
          // It's crucial to RETURN here after requesting permission.
          // The user will be taken to a new screen and the app will restart,
          // so you should not try to start the overlay service immediately.
          return;
        } else {
          // User chose LATER, do not proceed with the call.
          return;
        }
      }
    }

    final callStart = DateTime.now();
    final callId = "${phoneNumber}-${callStart.millisecondsSinceEpoch}";

    // Place the call
    try {
      await _callChannel.invokeMethod('makeCall', {
        'contactName': contactName,
        'phoneNumber': phoneNumber,
      });
    } on PlatformException catch (e) {
      AnalyticsService.logError(e.message ?? 'Unknown PlatformException',
          StackTrace.current,
          context: 'makeCall failed');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to make call: ${e.message}')));
      }
      return;
    }

    // Immediately create a temporary call log
    await logService.createCallLogImmediately(
      callId: callId,
      contactName: contactName,
      phoneNumber: phoneNumber,
      callStart: callStart,
      callType: 'outgoing', // Set initial call type
    );

    // Start overlay now that we are sure we have permission
    if (Platform.isAndroid) {
      await _platformChannel.invokeMethod('startOverlayService', {
        'contactName': contactName,
        'phoneNumber': phoneNumber,
        'callId': callId,
        'callType': 'outgoing', // Pass call type to native
      });
    }
  }

  // Add this method to handle the call ended event from native
  void _setupCallOverlayChannel() {
    const channel = MethodChannel('com.example.dialer/overlay_channel');

    channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'callEndedWithDetails':
          final data = call.arguments as Map<dynamic, dynamic>;
          _handleCallEnded(data);
          break;
        case 'recordingSaved':
          final data = call.arguments as Map<dynamic, dynamic>;
          _handleRecordingSaved(data);
          break;
      }
    });
  }

  void _handleCallEnded(Map<dynamic, dynamic> data) {
    final callId = data['callId'] as String;
    final contactName = data['contactName'] as String;
    final phoneNumber = data['phoneNumber'] as String;
    final callStart = DateTime.fromMillisecondsSinceEpoch(data['callStart'] as int);
    final callEnd = DateTime.fromMillisecondsSinceEpoch(data['callEnd'] as int);
    final durationSeconds = data['durationSeconds'] as int;
    final recordingPath = data['recordingPath'] as String?;
    final callType = data['callType'] as String?;
    final missed = data['missed'] as bool? ?? false;
    final blocked = data['blocked'] as bool? ?? false;

    // Finalize the log using the service
    final logService = Provider.of<LocalCallLogService>(context, listen: false);
    logService.finalizeCallWithFeedback(
      callId: callId,
      durationSeconds: durationSeconds,
      recordingPath: recordingPath,
      callType: callType,
      missed: missed,
      blocked: blocked,
    );

    // Show feedback form automatically
    _showFeedbackForm(
      callId: callId,
      contactName: contactName,
      phoneNumber: phoneNumber,
      callStart: callStart,
      callEnd: callEnd,
      durationSeconds: durationSeconds,
      recordingPath: recordingPath,
      callType: callType,
      missed: missed,
      blocked: blocked,
    );
  }

  void _handleRecordingSaved(Map<dynamic, dynamic> data) {
    final path = data['path'] as String;
    final phone = data['phoneNumber'] as String;
    final callId = data['callId'] as String;

    final service = Provider.of<LocalCallLogService>(context, listen: false);
    service.addRecordingPath(callId, path);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Recording saved")));
    }
  }

  void _showFeedbackForm({
    required String callId,
    required String contactName,
    required String phoneNumber,
    required DateTime callStart,
    required DateTime callEnd,
    required int durationSeconds,
    String? recordingPath,
    String? callType,
    bool missed = false,
    bool blocked = false,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => FeedbackFormPopup(
        contactName: contactName,
        phoneNumber: phoneNumber,
        callStart: callStart,
        callEnd: callEnd,
        onSave: (updatedLog) {
          // The finalizeCallWithFeedback method in the service now handles this
          // The feedback form is purely for UI and additional data input
        },
        existingId: callId,
        initialRecordingPath: recordingPath,
        initialCallType: _parseCallType(callType, missed, blocked),
        initialBlocked: blocked,
      ),
    );
  }

  // Helper method to parse call type
  CallType? _parseCallType(String? typeString, bool missed, bool blocked) {
    if (blocked) return CallType.blocked;
    if (missed) return CallType.missed;

    switch (typeString) {
      case 'incoming':
        return CallType.incoming;
      case 'outgoing':
        return CallType.outgoing;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LambdaTest Dial'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.dialpad), text: "Dialpad"),
            Tab(icon: Icon(Icons.contacts), text: "Contacts"),
            Tab(icon: Icon(Icons.history), text: "Call Logs"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          DialPadTab(onCall: _handleCall),
          ContactsTab(onCall: _handleCall),
          CallLogsTab(),
        ],
      ),
    );
  }
}