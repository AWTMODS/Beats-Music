import 'dart:async';
import 'dart:developer';
import 'package:bloc/bloc.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
part 'connectivity_state.dart';

class ConnectivityCubit extends Cubit<ConnectivityState> {
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  final StreamController<bool> _vpnController =
      StreamController<bool>.broadcast();
  bool _isVpnActive = false;

  /// Whether a VPN connection is currently active.
  bool get isVpnActive => _isVpnActive;

  /// Emits `true` when a VPN becomes active and `false` when it disconnects.
  Stream<bool> get vpnStream => _vpnController.stream;

  ConnectivityCubit({
    Future<List<ConnectivityResult>> Function()? checkConnectivity,
    Stream<List<ConnectivityResult>>? onConnectivityChanged,
  }) : super(ConnectivityState.disconnected) {
    final check = checkConnectivity ?? Connectivity().checkConnectivity;
    final stream =
        onConnectivityChanged ?? Connectivity().onConnectivityChanged;

    check().then((results) {
      if (!isClosed) {
        _handleConnectivityResults(results);
      }
    }).catchError((Object e) {
      log('Initial connectivity check failed: $e', name: 'ConnectivityCubit');
    });

    _subscription = stream.listen(_handleConnectivityResults);
  }

  void _handleConnectivityResults(List<ConnectivityResult> event) {
    if (event.contains(ConnectivityResult.wifi) ||
        event.contains(ConnectivityResult.mobile) ||
        event.contains(ConnectivityResult.ethernet) ||
        event.contains(ConnectivityResult.bluetooth) ||
        event.contains(ConnectivityResult.vpn)) {
      emit(ConnectivityState.connected);
      log('Connected to network: $event', name: 'ConnectivityCubit');
    } else {
      emit(ConnectivityState.disconnected);
      log('Disconnected from network: $event', name: 'ConnectivityCubit');
    }

    final vpnNow = event.contains(ConnectivityResult.vpn);
    if (vpnNow != _isVpnActive) {
      _isVpnActive = vpnNow;
      if (!_vpnController.isClosed) {
        _vpnController.add(vpnNow);
      }
      log(
        vpnNow ? 'VPN connection detected' : 'VPN connection ended',
        name: 'ConnectivityCubit',
      );
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    _vpnController.close();
    return super.close();
  }
}
