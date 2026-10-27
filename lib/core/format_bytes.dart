/// Friendly, rounded size strings (spec section 17: "use consistent,
/// friendly rounded sizes, for example 'About 125 MB.'"). Exact byte counts
/// are kept internally wherever this is called from — this is display-only.
String formatBytesFriendly(int bytes) {
  if (bytes < 1024) return 'About ${bytes}B';
  final kb = bytes / 1024;
  if (kb < 1024) return 'About ${kb.round()} KB';
  final mb = kb / 1024;
  return 'About ${mb.toStringAsFixed(mb < 10 ? 1 : 0)} MB';
}
