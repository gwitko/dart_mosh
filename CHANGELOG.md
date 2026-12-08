# Changelog

## 0.1.0

- Pluggable transport: `MoshSession.connect` takes an optional `openChannel`
  factory for a `MoshDatagramChannel`, so apps can carry packets over a
  platform socket, a proxy, or a debugging tap instead of `dart:io` UDP
  ([#1](https://github.com/gwitko/dart_mosh/issues/1)). `rehome()` opens its
  new channel through the same factory.
- The UDP socket handling moved into `MoshUdpChannel`, the default channel.
  Behaviour is unchanged.

## 0.0.4

- Treat UDP send failures (e.g. the local interface going down) as ordinary
  packet loss instead of throwing. The transmit loop keeps scheduling, so a
  session recovers on its own when connectivity returns rather than surfacing
  a `SocketException`.

## 0.0.3

- Detect the server shutdown sentinel (`new_num == uint64(-1)`) so
  `MoshSession.done` completes when the remote program exits, instead of
  hanging until the caller closes the session.

## 0.0.2

- Added public API documentation.
- Added package example.

## 0.0.1

Initial release.

- Added `mosh-server` bootstrap command helpers.
- Added `MOSH CONNECT` parsing and printable key support.
- Added Mosh packet encryption with pure Dart AES-OCB.
- Added transport framing, compression, fragmentation, replay protection, and
  protobuf codecs.
- Added `MoshSession` for UDP terminal I/O, resize, retransmit, acknowledgements,
  and rehoming.
