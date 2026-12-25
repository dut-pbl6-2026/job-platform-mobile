/// Mentions travel as `@[Name](userId)`; people read and type `@Name`.
final _token = RegExp(r'@\[([^\]\r\n]{1,100})\]\(([0-9a-fA-F-]{36})\)');

/// The readable form of a note body and the mentions found in it.
({String text, Map<String, String> mentions}) decodeMentions(String body) {
  final mentions = <String, String>{};
  final text = body.replaceAllMapped(_token, (match) {
    mentions[match.group(1)!] = match.group(2)!;
    return '@${match.group(1)}';
  });
  return (text: text, mentions: mentions);
}

/// Turns every `@Name` of [mentions] back into its token.
String encodeMentions(String text, Map<String, String> mentions) {
  if (mentions.isEmpty) return text;
  // Longest first, so "@Lan Anh" is not read as "@Lan".
  final names = mentions.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  final pattern = RegExp('@(${names.map(RegExp.escape).join('|')})');
  return text.replaceAllMapped(
    pattern,
    (match) => '@[${match.group(1)}](${mentions[match.group(1)]})',
  );
}
