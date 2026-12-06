/// A relay address or relay link the user entered, as the runtime reads it.
class RelayAddress {
  const RelayAddress({this.address, this.host, this.insecure = false});

  /// What to save, token included; null when the input was refused.
  final String? address;

  /// The relay's host name or IP address, for display.
  final String? host;

  /// Refused because it is `ws://` to a host outside the local network.
  final bool insecure;

  bool get valid => address != null;
}

/// What a relay answered to a test connection.
enum RelayTestResult { reachable, unauthorized, unreachable, invalid, insecure }

/// A connection test of [input]; [result] is null while it runs.
class RelayTest {
  const RelayTest(this.input, [this.result]);

  final String input;
  final RelayTestResult? result;
}

/// A relay the Sync page offers to save: one from an opened or scanned link,
/// or the one a paired device uses while this device has none.
class RelayProposal {
  const RelayProposal({
    required this.address,
    required this.host,
    required this.fromLink,
  });

  final String address;
  final String host;
  final bool fromLink;
}

/// Why a relay QR code could not be read.
enum RelayScanFailure { notRelayLink, unavailable }
