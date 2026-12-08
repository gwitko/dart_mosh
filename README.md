# dart_mosh

Dart building blocks for talking to `mosh-server`.

This package handles the Mosh UDP side: keys, nonces, AES-OCB packets,
fragmentation, compression, protobuf messages, acks, retransmits, resize, and
basic session rehoming.

It does not open SSH connections or provide a terminal UI. Your app starts
`mosh-server`, parses its `MOSH CONNECT` line, then passes the result here.

```dart
final output = await ssh.run(MoshSshBootstrap().command());
final server = MoshServerConfig.parse(output, host: 'example.com');

final session = await MoshSession.connect(
  server: server,
  cipher: MoshPacketCipher.aesOcb(server.key),
  columns: 120,
  rows: 40,
);

session.stdout.listen(terminal.writeBytes);
await session.send(utf8.encode('ls\r'));
```

## Bring your own transport

Packets go over a `dart:io` UDP socket (`MoshUdpChannel`) by default. To send
them some other way, such as a platform socket, a proxy or tunnel, or a tap that
logs traffic while debugging, implement `MoshDatagramChannel` and pass a
factory:

```dart
final session = await MoshSession.connect(
  server: server,
  cipher: MoshPacketCipher.aesOcb(server.key),
  openChannel: ({localAddress, localPort = 0}) async => MyChannel(server),
);
```

The session still does all the encryption, framing, and retransmission; a
channel only moves opaque packets. `rehome()` asks the factory for a fresh
channel.

Used by Conduit for Mosh transport.
