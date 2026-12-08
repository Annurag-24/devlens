import 'dart:convert';

class MessageEnvelope {
  const MessageEnvelope({required this.type, required this.payload});

  factory MessageEnvelope.fromJson(Map<String, dynamic> json) {
    return MessageEnvelope(
      type: json['type'] as String,
      payload: Map<String, dynamic>.from(json['payload'] as Map),
    );
  }

  factory MessageEnvelope.fromRaw(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return MessageEnvelope.fromJson(map);
  }

  final String type;
  final Map<String, dynamic> payload;

  Map<String, dynamic> toJson() => {'type': type, 'payload': payload};

  String toRaw() => jsonEncode(toJson());
}
