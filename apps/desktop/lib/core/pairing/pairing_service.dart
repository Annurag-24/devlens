import 'dart:async';
import 'dart:math';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';

import '../transport/transport_config.dart';
import 'pairing_token.dart';

enum PairingState { closed, open, pairingInProgress, paired, failed }

class PairingService {
  PairingService({required TransportConfig config, required Logger log})
      : _config = config,
        _log = log;

  final TransportConfig _config;
  final Logger _log;

  PairingToken? _currentToken;
  PairingState _state = PairingState.closed;

  final _stateController = StreamController<PairingState>.broadcast();

  PairingState get state => _state;
  Stream<PairingState> get stateStream => _stateController.stream;
  bool get isPairingEnabled => _state == PairingState.open;

  PairingToken generateToken() {
    final token = _generateSecureToken();
    _currentToken = PairingToken(
      value: token,
      expiresAt: DateTime.now()
          .add(Duration(seconds: _config.pairingTokenExpirySeconds)),
    );
    _log.info(
        'Pairing token generated (expires in ${_config.pairingTokenExpirySeconds}s)');
    return _currentToken!;
  }

  void openPairingWindow() {
    generateToken();
    _setState(PairingState.open);
    _log.info('Pairing window opened');
  }

  void closePairingWindow() {
    _currentToken = null;
    _setState(PairingState.closed);
    _log.info('Pairing window closed');
  }

  /// Returns null on success, or a [SessionErrorCodes] value on failure.
  String? validatePairing(SessionHello hello) {
    if (_state != PairingState.open) {
      _log.warning('Pairing attempt while window is closed');
      return SessionErrorCodes.pairingNotEnabled;
    }

    final token = _currentToken;
    if (token == null || token.isExpired) {
      _log.warning('Pairing attempt with expired or missing token');
      return SessionErrorCodes.expiredPairingToken;
    }

    if (token.isUsed) {
      _log.warning('Pairing attempt reused an already-consumed token');
      return SessionErrorCodes.invalidPairingToken;
    }

    if (!token.matches(hello.pairingToken)) {
      _log.warning('Pairing attempt with invalid token');
      return SessionErrorCodes.invalidPairingToken;
    }

    return null;
  }

  void consumeToken() {
    if (_currentToken != null) {
      _currentToken = _currentToken!.markUsed();
      _log.info('Pairing token consumed');
    }
  }

  void markPaired() {
    _setState(PairingState.paired);
    _log.info('Pairing successful');
  }

  void markFailed() {
    _setState(PairingState.failed);
    _log.warning('Pairing failed');
  }

  PairingToken? get currentToken => _currentToken;

  void _setState(PairingState state) {
    _state = state;
    _stateController.add(state);
  }

  static String _generateSecureToken() {
    final rng = Random.secure();
    final bytes = List<int>.generate(32, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  void dispose() => _stateController.close();
}
