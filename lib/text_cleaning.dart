/// Removes control, zero-width, and bidirectional formatting characters from
/// user-provided names, so names display as typed and cannot spoof text order.
library;

final _unsafe = RegExp(
  r'[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u202a-\u202e\u2066-\u2069]',
);

String stripUnsafeCharacters(String input) => input.replaceAll(_unsafe, '');

/// Like [stripUnsafeCharacters] but keeps line breaks for design text.
String stripUnsafeText(String input) =>
    input.split('\n').map(stripUnsafeCharacters).join('\n');
