import 'dart:convert';

class InvalidInviteException implements Exception {
  const InvalidInviteException(this.reason);

  final String reason;

  @override
  String toString() => 'InvalidInviteException: $reason';
}

/// Contents of the QR invite. The whole payload lives in the URL fragment so
/// LAN IPs and the room secret never reach the web server when scanned by a
/// browser.
class InvitePayload {
  const InvitePayload({
    required this.roomId,
    required this.hostId,
    required this.secret,
    this.version = 1,
    this.lanEndpoints = const <String>[],
    this.signalingUrl,
    this.hostName = '',
  });

  static const int currentVersion = 2;
  static const String defaultHostId = 'host';
  static const String defaultSignalingUrl = 'https://signal.whotook.party';

  final int version;
  final String roomId;
  final String hostId;
  final List<String> lanEndpoints;
  final String? signalingUrl;
  final String secret;

  /// The host's display name, so the invite page can say whose room it is.
  /// Older invites omit it and the page falls back to a neutral label.
  final String hostName;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'v': version,
    'room': roomId,
    'hostId': hostId,
    'lan': lanEndpoints,
    'sig': signalingUrl,
    'secret': secret,
    if (hostName.isNotEmpty) 'hostName': hostName,
  };

  factory InvitePayload.fromJson(Map<String, dynamic> json) {
    final version = json['v'];
    if (version is! int) {
      throw const InvalidInviteException('missing version');
    }
    if (version > currentVersion || version < 1) {
      throw InvalidInviteException('unsupported version $version');
    }
    final room = json['room'];
    if (room is! String || !_roomIdPattern.hasMatch(room)) {
      throw const InvalidInviteException('invalid room id');
    }
    final host = json['hostId'];
    if (host is! String || host.isEmpty || host.length > 64) {
      throw const InvalidInviteException('invalid host id');
    }
    final secret = json['secret'];
    if (secret is! String || !_secretPattern.hasMatch(secret)) {
      throw const InvalidInviteException('invalid room secret');
    }
    final lan = json['lan'];
    if (lan != null && lan is! List) {
      throw const InvalidInviteException('lan must be a list');
    }
    final endpoints = <String>[];
    for (final entry in (lan as List<dynamic>?) ?? const <dynamic>[]) {
      if (entry is! String || entry.isEmpty) {
        throw const InvalidInviteException('invalid lan endpoint');
      }
      endpoints.add(entry);
    }
    final sig = json['sig'];
    if (sig != null && (sig is! String || sig.isEmpty)) {
      throw const InvalidInviteException('invalid signaling url');
    }
    final hostName = json['hostName'];
    if (hostName != null &&
        (hostName is! String || hostName.trim().length > 64)) {
      throw const InvalidInviteException('invalid host name');
    }
    return InvitePayload(
      version: version,
      roomId: room,
      hostId: host,
      secret: secret,
      lanEndpoints: List<String>.unmodifiable(endpoints),
      signalingUrl: sig as String?,
      hostName: (hostName as String?)?.trim() ?? '',
    );
  }

  static final RegExp _roomIdPattern = RegExp(r'^[A-Za-z0-9_-]{4,32}$');
  static final RegExp _secretPattern = RegExp(r'^[A-Za-z0-9_-]{8,128}$');
}

/// Encodes an invite using the compact self-contained v2 fragment format:
/// `https://whotook.party/j#2.<roomId>.<secret>[~n=<hostName>][~l=<lan>][~s=<sig>][~h=<hostId>]`.
/// Default `hostId` (`host`) and default signaling URL are omitted so typical
/// links stay ~50-75 characters with zero server contact. Older apps still read
/// legacy v1 base64url JSON via [tryParseInvite].
String _encodeV2Component(String value) =>
    Uri.encodeComponent(value).replaceAll('~', '%7E');

String encodeInviteUrl(
  InvitePayload payload, {
  String baseUrl = 'https://whotook.party/j',
}) {
  final parts = <String>['2.${payload.roomId}.${payload.secret}'];
  final trimmedName = payload.hostName.trim();
  if (trimmedName.isNotEmpty) {
    parts.add('n=${_encodeV2Component(trimmedName)}');
  }
  if (payload.lanEndpoints.isNotEmpty) {
    final encodedLan = payload.lanEndpoints.map(_encodeV2Component).join(',');
    parts.add('l=$encodedLan');
  }
  final sig = payload.signalingUrl?.trim() ?? '';
  if (sig.isNotEmpty && !_isDefaultSignalingUrl(sig)) {
    parts.add('s=${_encodeV2Component(sig)}');
  }
  if (payload.hostId.isNotEmpty &&
      payload.hostId != InvitePayload.defaultHostId) {
    parts.add('h=${_encodeV2Component(payload.hostId)}');
  }
  return '$baseUrl#${parts.join('~')}';
}

bool _isDefaultSignalingUrl(String url) {
  final normalized = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  return normalized == InvitePayload.defaultSignalingUrl ||
      normalized == 'wss://signal.whotook.party';
}

/// Encodes an invite using the legacy v1 base64url JSON format.
String encodeInviteUrlV1(
  InvitePayload payload, {
  String baseUrl = 'https://whotook.party/j',
}) {
  final body = base64Url
      .encode(utf8.encode(jsonEncode(<String, dynamic>{
        ...payload.toJson(),
        'v': 1,
      })))
      .replaceAll('=', '');
  return '$baseUrl#$body';
}

/// Parses any accepted invite form. Throws [InvalidInviteException] for a bad
/// QR code instead of returning a half filled payload.
InvitePayload tryParseInvite(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    throw const InvalidInviteException('empty invite');
  }

  final fragment = _extractFragment(trimmed);
  if (fragment != null) {
    return _decodeBody(fragment);
  }
  return _decodeBody(trimmed);
}

String? _extractFragment(String raw) {
  final hashIndex = raw.indexOf('#');
  if (hashIndex >= 0) {
    final head = raw.substring(0, hashIndex);
    final body = raw.substring(hashIndex + 1).trim();
    if (body.isEmpty) {
      throw const InvalidInviteException('empty invite fragment');
    }
    final isHttp = head.startsWith('https://') || head.startsWith('http://');
    final isAppScheme = head.startsWith('whotook://');
    if (isHttp) {
      final uri = Uri.tryParse(head);
      final path = uri?.path ?? '';
      // The web page redirects /j to /j/, so both forms are valid invites.
      final isInvitePath =
          path == '/j' ||
          path.endsWith('/j') ||
          path == '/j/' ||
          path.endsWith('/j/');
      if (!isInvitePath) {
        throw const InvalidInviteException('invite path must be /j');
      }
      return body;
    }
    if (isAppScheme) {
      final host = head.substring('whotook://'.length);
      if (host != 'join') {
        throw const InvalidInviteException('app link must be whotook://join');
      }
      return body;
    }
    throw const InvalidInviteException('unsupported invite scheme');
  }
  return null;
}

InvitePayload _decodeBody(String body) {
  if (body.startsWith('2.')) {
    return _decodeV2Body(body);
  }
  final decoded = _tryBase64Json(body);
  if (decoded != null) {
    return decoded;
  }
  if (body.startsWith('{')) {
    final Object? parsed;
    try {
      parsed = jsonDecode(body);
    } on FormatException {
      throw const InvalidInviteException('malformed invite JSON');
    }
    if (parsed is! Map<String, dynamic>) {
      throw const InvalidInviteException('invite JSON must be an object');
    }
    return InvitePayload.fromJson(parsed);
  }
  throw const InvalidInviteException('invite is neither v2, base64 nor JSON');
}

InvitePayload _decodeV2Body(String body) {
  final sections = body.split('~');
  final core = sections.first.split('.');
  if (core.length != 3 || core[0] != '2') {
    throw const InvalidInviteException('malformed v2 invite');
  }
  final roomId = core[1];
  final secret = core[2];
  String hostId = InvitePayload.defaultHostId;
  String hostName = '';
  String? signalingUrl = InvitePayload.defaultSignalingUrl;
  final endpoints = <String>[];

  for (var i = 1; i < sections.length; i++) {
    final part = sections[i];
    if (part.startsWith('n=')) {
      hostName = _safeDecodeComponent(part.substring(2)).trim();
    } else if (part.startsWith('l=')) {
      final rawLan = part.substring(2);
      if (rawLan.isNotEmpty) {
        for (final entry in rawLan.split(',')) {
          final decodedEntry = _safeDecodeComponent(entry).trim();
          if (decodedEntry.isNotEmpty) {
            endpoints.add(decodedEntry);
          }
        }
      }
    } else if (part.startsWith('s=')) {
      final decodedSig = _safeDecodeComponent(part.substring(2)).trim();
      signalingUrl = decodedSig.isEmpty ? null : decodedSig;
    } else if (part.startsWith('h=')) {
      final decodedHost = _safeDecodeComponent(part.substring(2)).trim();
      if (decodedHost.isNotEmpty) {
        hostId = decodedHost;
      }
    }
  }

  return InvitePayload.fromJson(<String, dynamic>{
    'v': 2,
    'room': roomId,
    'hostId': hostId,
    'lan': endpoints,
    'sig': signalingUrl,
    'secret': secret,
    if (hostName.isNotEmpty) 'hostName': hostName,
  });
}

String _safeDecodeComponent(String value) {
  try {
    return Uri.decodeComponent(value);
  } on ArgumentError {
    throw const InvalidInviteException('invalid percent-encoding in v2 invite');
  }
}

InvitePayload? _tryBase64Json(String body) {
  final List<int> bytes;
  try {
    final cleaned = body.replaceAll(RegExp(r'=+$'), '');
    bytes = base64Url.decode(base64Url.normalize(cleaned));
  } on FormatException {
    return null;
  }
  final Object? parsed;
  try {
    parsed = jsonDecode(utf8.decode(bytes));
  } on FormatException {
    return null;
  }
  if (parsed is! Map<String, dynamic>) {
    throw const InvalidInviteException('invite JSON must be an object');
  }
  return InvitePayload.fromJson(parsed);
}
