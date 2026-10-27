/// Username rules (product spec section 12): 3-20 characters, letters,
/// numbers, and underscores only, checked case-insensitively for
/// uniqueness server-side (see AuthRepository.signUp/changeUsername).
final RegExp usernamePattern = RegExp(r'^[a-zA-Z0-9_]{3,20}$');

/// A minimal starting blocklist for "block abusive and impersonating
/// usernames" — reserved/brand/role words that shouldn't be claimable as a
/// personal display name. This is a small, honest first pass, not a real
/// moderation system (no slur/profanity list is included here — that needs
/// a maintained, reviewed word list, not one invented for this pass).
const Set<String> reservedUsernames = {
  'admin',
  'administrator',
  'moderator',
  'mod',
  'support',
  'staff',
  'official',
  'ateso',
  'learnateso',
  'learn_ateso',
  'system',
  'root',
};

/// Returns a user-facing validation message, or null if [value] is valid.
/// This only checks *shape* (length/characters/reserved words) — case-
/// insensitive uniqueness against other learners is checked server-side by
/// the repository, since it requires a backend read.
String? validateUsernameShape(String value) {
  if (!usernamePattern.hasMatch(value)) {
    return '3-20 characters: letters, numbers, and underscores only';
  }
  if (reservedUsernames.contains(value.toLowerCase())) {
    return 'That username isn\'t available';
  }
  return null;
}
