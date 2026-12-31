import 'dart:async';

import 'package:beats_music/blocs/internet_connectivity/cubit/connectivity_cubit.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ConnectivityCubit VPN detection', () {
    test('detects active VPN on initial connectivity check', () async {
      final controller = StreamController<List<ConnectivityResult>>();
      addTearDown(controller.close);

      final cubit = ConnectivityCubit(
        checkConnectivity: () async => [
          ConnectivityResult.wifi,
          ConnectivityResult.vpn,
        ],
        onConnectivityChanged: controller.stream,
      );
      addTearDown(cubit.close);

      final vpnEvents = <bool>[];
      final sub = cubit.vpnStream.listen(vpnEvents.add);
      addTearDown(sub.cancel);

      await Future<void>.delayed(Duration.zero);

      expect(cubit.state, ConnectivityState.connected);
      expect(cubit.isVpnActive, isTrue);
      expect(vpnEvents, [true]);
    });

    test('emits VPN transitions without duplicate events', () async {
      final controller = StreamController<List<ConnectivityResult>>();
      addTearDown(controller.close);

      final cubit = ConnectivityCubit(
        checkConnectivity: () async => [ConnectivityResult.wifi],
        onConnectivityChanged: controller.stream,
      );
      addTearDown(cubit.close);

      final vpnEvents = <bool>[];
      final sub = cubit.vpnStream.listen(vpnEvents.add);
      addTearDown(sub.cancel);

      await Future<void>.delayed(Duration.zero);
      expect(cubit.isVpnActive, isFalse);

      // Turn VPN on
      controller.add([ConnectivityResult.wifi, ConnectivityResult.vpn]);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.isVpnActive, isTrue);

      // Another event while VPN remains on should not emit a duplicate true
      controller.add([ConnectivityResult.mobile, ConnectivityResult.vpn]);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.isVpnActive, isTrue);

      // Turn VPN off
      controller.add([ConnectivityResult.wifi]);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.isVpnActive, isFalse);
      expect(cubit.state, ConnectivityState.connected);

      // Disconnect completely
      controller.add([ConnectivityResult.none]);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, ConnectivityState.disconnected);
      expect(cubit.isVpnActive, isFalse);

      expect(vpnEvents, [true, false]);
    });
  });
}
