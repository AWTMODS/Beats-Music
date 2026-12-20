import 'dart:developer' as developer;
import 'dart:io' as io;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Centralized logger for screen navigation, BLoC errors, playback, and plugin updates.
/// Outputs to Android logcat via [debugPrint] / [developer.log] and persists crash/error
/// entries to a writable directory when [logDirectory] is configured.
class AppLogger {
  AppLogger._();

  static String currentScreen = '/Startup';
  static String? _logDirectory;

  static void setLogDirectory(String dirPath) {
    if (dirPath.isNotEmpty) {
      _logDirectory = dirPath;
    }
  }

  static void info(String tag, String message) {
    final line = '[Beats][$tag][Screen:$currentScreen] $message';
    developer.log(line, name: 'BeatsMusic');
    debugPrint(line);
  }

  static void warn(String tag, String message, {Object? error}) {
    final suffix = error != null ? ' | error: $error' : '';
    final line = '[Beats][WARN][$tag][Screen:$currentScreen] $message$suffix';
    developer.log(line, name: 'BeatsMusic', level: 900);
    debugPrint(line);
  }

  static void error(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final errPart = error != null ? '\nError: $error' : '';
    final stackPart = stackTrace != null ? '\nStack:\n$stackTrace' : '';
    final formatted =
        '[Beats][ERROR][$tag][Screen:$currentScreen] $message$errPart$stackPart';

    developer.log(
      message,
      name: 'BeatsMusic.$tag',
      error: error,
      stackTrace: stackTrace,
      level: 1000,
    );
    debugPrint(formatted);
    _appendCrashLog(formatted);
  }

  static void _appendCrashLog(String entry) {
    try {
      final dir = _logDirectory;
      if (dir == null || dir.isEmpty) return;
      final file = io.File('$dir${io.Platform.pathSeparator}error_crash.log');
      file.writeAsStringSync(
        '${DateTime.now().toIso8601String()} $entry\n'
        '========================================\n',
        mode: io.FileMode.append,
      );
    } catch (_) {}
  }
}

/// Logs every route transition across all screens to Android logcat and keeps
/// [AppLogger.currentScreen] up to date for contextual error reporting.
class AppRouteObserver extends NavigatorObserver {
  String _describeRoute(Route<dynamic>? route) {
    if (route == null) return '<none>';
    final name = route.settings.name;
    if (name != null && name.isNotEmpty) return name;
    return route.runtimeType.toString();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    final name = _describeRoute(route);
    AppLogger.currentScreen = name;
    AppLogger.info('NAV', 'PUSH -> $name (from ${_describeRoute(previousRoute)})');
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    final target = _describeRoute(previousRoute);
    AppLogger.currentScreen = target;
    AppLogger.info('NAV', 'POP ${_describeRoute(route)} -> $target');
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    final name = _describeRoute(newRoute);
    AppLogger.currentScreen = name;
    AppLogger.info('NAV', 'REPLACE ${_describeRoute(oldRoute)} -> $name');
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    AppLogger.info('NAV', 'REMOVE ${_describeRoute(route)}');
  }
}

/// Global BLoC/Cubit observer that logs errors from every screen's state management
/// directly to Android logcat.
class AppBlocObserver extends BlocObserver {
  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    AppLogger.error(
      'BLOC:${bloc.runtimeType}',
      'Unhandled BLoC/Cubit error',
      error: error,
      stackTrace: stackTrace,
    );
    super.onError(bloc, error, stackTrace);
  }
}
