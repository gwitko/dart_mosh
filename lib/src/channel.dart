import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

/// Carries encrypted Mosh packets between a [MoshSession] and the server.
///
/// Sessions use [MoshUdpChannel], a `dart:io` UDP socket, unless they are
/// given another channel. Supply your own to move packets some other way: a
/// platform socket, a proxy or tunnel, or a tap that records traffic while
/// debugging. The session encrypts, frames and retransmits; a channel only
/// moves opaque packets.
abstract interface class MoshDatagramChannel {
  /// Packets from the server, in arrival order. Errors on this stream are
  /// reported through [MoshSession.errors] and do not end the session.
  Stream<Uint8List> get datagrams;

  /// Sends one packet to the server. Returns false when it could not be sent
  /// right now (no network, say); the session treats that as packet loss and
  /// retransmits later.
  bool send(Uint8List packet);

  /// Releases the channel. [datagrams] may still be listened to until then.
  Future<void> close();
}

/// Opens a [MoshDatagramChannel] for a session.
///
/// [localAddress] and [localPort] come from [MoshSession.connect] or
/// [MoshSession.rehome]; a channel that has no use for them may ignore them.
typedef MoshDatagramChannelFactory =
    Future<MoshDatagramChannel> Function({
      InternetAddress? localAddress,
      int localPort,
    });

/// The default channel: a `dart:io` UDP socket talking to one server.
class MoshUdpChannel implements MoshDatagramChannel {
  MoshUdpChannel._(this._socket, this._remoteAddress, this._remotePort) {
    _subscription = _socket.listen(_handleEvent, onError: _datagrams.addError);
  }

  /// Binds a UDP socket for packets to [remoteAddress] on [remotePort].
  ///
  /// Binds to [localAddress], or to the wildcard address of the remote's
  /// family, on [localPort] (0 picks a free port).
  static Future<MoshUdpChannel> open({
    required InternetAddress remoteAddress,
    required int remotePort,
    InternetAddress? localAddress,
    int localPort = 0,
  }) async {
    final bindAddress =
        localAddress ??
        (remoteAddress.type == InternetAddressType.IPv6
            ? InternetAddress.anyIPv6
            : InternetAddress.anyIPv4);
    final socket = await RawDatagramSocket.bind(bindAddress, localPort);
    return MoshUdpChannel._(socket, remoteAddress, remotePort);
  }

  final RawDatagramSocket _socket;
  final InternetAddress _remoteAddress;
  final int _remotePort;
  final _datagrams = StreamController<Uint8List>.broadcast(sync: true);
  late final StreamSubscription<RawSocketEvent> _subscription;

  @override
  Stream<Uint8List> get datagrams => _datagrams.stream;

  @override
  bool send(Uint8List packet) {
    try {
      _socket.send(packet, _remoteAddress, _remotePort);
      return true;
    } on SocketException {
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    _socket.close();
    await _datagrams.close();
  }

  void _handleEvent(RawSocketEvent event) {
    if (event != RawSocketEvent.read) return;
    Datagram? datagram;
    while ((datagram = _socket.receive()) != null) {
      _datagrams.add(datagram!.data);
    }
  }
}
