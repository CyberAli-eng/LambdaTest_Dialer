import 'package:flutter/material.dart';

// Assuming AnalyticsService is correctly imported, e.g.:
// import '../services/analytics_service.dart'; 

class ErrorBoundary extends StatelessWidget {
  final Widget child; // This child is not directly used by ErrorWidget.builder
  // ErrorWidget.builder is for handling errors *during the build phase*
  // of Flutter's rendering pipeline, often for uncaught framework errors.
  // If you want a general try-catch boundary for your widget's logic,
  // that's a different pattern (often done in StatefulWidget's initState or build methods).

  const ErrorBoundary({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // The ErrorBoundary widget as defined here with just ErrorWidget.builder
    // doesn't directly 'wrap' the child in a way that catches errors *from* the child.
    // ErrorWidget.builder sets a global error widget display.
    // For this pattern to be an "error boundary" for 'child', you'd typically use
    // FlutterError.onError and then conditionally display your error UI or the child.
    // However, to fix the immediate error with ErrorWidget.builder:

    // This sets the global builder for ErrorWidget instances.
    // It does not 'catch' errors from the 'child' directly in this build method.
    ErrorWidget.builder =
        (FlutterErrorDetails details) { // <--- CORRECTED SIGNATURE
      // You can access the error and stack trace from the 'details' object
      print("Error caught by ErrorWidget.builder: ${details.exception}");
      print("Stack trace: ${details.stack}");

      // If AnalyticsService.logError expects separate error and stack:
      // AnalyticsService.logError(details.exception.toString(), details.stack);


      // It's good practice to ensure the error widget itself doesn't throw more errors.
      // Keep it simple.
      return Material( // Ensure there's a Material parent for theming and directionality
        child: Directionality( // Ensure text direction
          textDirection: TextDirection.ltr,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text(
                    'Oops! Something went wrong.',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    // Display a user-friendly message. Avoid showing raw error.toString() directly in production UI
                    // unless it's for a debug mode or specific diagnostic screen.
                    // For development, details.exceptionAsString() can be helpful.
                    'An unexpected error occurred. Please try again later.',
                    // Or for debugging: details.exceptionAsString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  // Optionally, display more details in debug mode
                  if (true) // Replace 'true' with a check for kDebugMode (import 'package:flutter/foundation.dart';)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        details.exception.toString(), // Raw error for debug
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.redAccent, fontSize: 10),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try Again / Restart App'),
                    onPressed: () {
                      // IMPORTANT: "Try Again" in an ErrorWidget usually means
                      // restarting the app or navigating to a safe state.
                      // You can't typically "retry" the failed build directly from here
                      // in a simple way that fixes the underlying issue.
                      // You might want to call a method that restarts the app:
                      // For example, if you have a method in main.dart to rebuild the app root.
                      print(
                          "Try Again button pressed. Implement app restart or navigation logic.");
                      // Example: Phoenix.rebirth(context); // If using flutter_phoenix package for app restart
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    };

    // After setting ErrorWidget.builder, what this ErrorBoundary's build method returns
    // is the 'child' that was passed to it. If an error occurs during the build of
    // *any* widget later in the tree (and it's not caught locally), the global
    // ErrorWidget.builder you just defined will be used to display the error.
    return child;
  }
}

import 'package:flutter/material.dart';

// Assuming AnalyticsService is correctly imported, e.g.:
// import '../services/analytics_service.dart';

class ErrorBoundary extends StatelessWidget {
  final Widget child; // This child is not directly used by ErrorWidget.builder
  // ErrorWidget.builder is for handling errors *during the build phase*
  // of Flutter's rendering pipeline, often for uncaught framework errors.
  // If you want a general try-catch boundary for your widget's logic,
  // that's a different pattern (often done in StatefulWidget's initState or build methods).

  const ErrorBoundary({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // The ErrorBoundary widget as defined here with just ErrorWidget.builder
    // doesn't directly 'wrap' the child in a way that catches errors *from* the child.
    // ErrorWidget.builder sets a global error widget display.
    // For this pattern to be an "error boundary" for 'child', you'd typically use
    // FlutterError.onError and then conditionally display your error UI or the child.
    // However, to fix the immediate error with ErrorWidget.builder:

    // This sets the global builder for ErrorWidget instances.
    // It does not 'catch' errors from the 'child' directly in this build method.
    ErrorWidget.builder =
        (FlutterErrorDetails details) { // <--- CORRECTED SIGNATURE
      // You can access the error and stack trace from the 'details' object
      print("Error caught by ErrorWidget.builder: ${details.exception}");
      print("Stack trace: ${details.stack}");

      // If AnalyticsService.logError expects separate error and stack:
      // AnalyticsService.logError(details.exception.toString(), details.stack);


      // It's good practice to ensure the error widget itself doesn't throw more errors.
      // Keep it simple.
      return Material( // Ensure there's a Material parent for theming and directionality
        child: Directionality( // Ensure text direction
          textDirection: TextDirection.ltr,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text(
                    'Oops! Something went wrong.',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    // Display a user-friendly message. Avoid showing raw error.toString() directly in production UI
                    // unless it's for a debug mode or specific diagnostic screen.
                    // For development, details.exceptionAsString() can be helpful.
                    'An unexpected error occurred. Please try again later.',
                    // Or for debugging: details.exceptionAsString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  // Optionally, display more details in debug mode
                  if (true) // Replace 'true' with a check for kDebugMode (import 'package:flutter/foundation.dart';)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        details.exception.toString(), // Raw error for debug
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.redAccent, fontSize: 10),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try Again / Restart App'),
                    onPressed: () {
                      // IMPORTANT: "Try Again" in an ErrorWidget usually means
                      // restarting the app or navigating to a safe state.
                      // You can't typically "retry" the failed build directly from here
                      // in a simple way that fixes the underlying issue.
                      // You might want to call a method that restarts the app:
                      // For example, if you have a method in main.dart to rebuild the app root.
                      print(
                          "Try Again button pressed. Implement app restart or navigation logic.");
                      // Example: Phoenix.rebirth(context); // If using flutter_phoenix package for app restart
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    };

    // After setting ErrorWidget.builder, what this ErrorBoundary's build method returns
    // is the 'child' that was passed to it. If an error occurs during the build of
    // *any* widget later in the tree (and it's not caught locally), the global
    // ErrorWidget.builder you just defined will be used to display the error.
    return child;
  }
}