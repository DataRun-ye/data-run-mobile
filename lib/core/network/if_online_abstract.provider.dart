import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/network/reactive_connectivity_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show FutureProvider;
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'if_online_abstract.provider.g.dart';

/// a StreamProvider that emits true/false as the internet comes and goes
@riverpod
Stream<bool> isOnline(Ref ref) {
  final conn = appLocator<ConnectivityService>();
  return conn.onStatusChange
      .map((status) => status == InternetStatus.connected);
}

/// Whether the phone reaches the server now: one check (a ping of up to
/// 5 s) when a screen starts watching it, and again when invalidated;
/// never every 3 s while watched, as [isOnlineProvider] pings. For a
/// control that needs to know at its showing and at its tap («مزامنة الآن»).
/// A failed check is not retried by itself.
final isOnlineNowProvider = FutureProvider.autoDispose<bool>(
  (ref) => appLocator<ConnectivityService>().isOnline,
  retry: (_, __) => null,
);
