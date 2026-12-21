import 'dart:convert';

typedef TokenPair = ({String accessToken, String refreshToken});

class UserSession {
  static const String activeSessionScope = 'activeSessionContext';

  /// Appended to the username to key a practice session's local data.
  static const String practiceSuffix = '__practice';

  final String id;
  final String username;
  final String? firstName;
  final String? mobile;
  final List<String> userTeamsUIDs;

  /// A practice session: its uploads are checked by the server but never
  /// stored, and its data on the phone is kept apart from the real session.
  final bool practice;

  /// When this practice session began; see [practiceDayIsOver].
  final DateTime? practiceStartedAt;

  /// Key of this session's data on the phone (database, tokens, files). The
  /// server account is [username] either way.
  String get localId => practice ? '$username$practiceSuffix' : username;

  /// Whether this is a practice session whose day is over. Practice ends at
  /// midnight (phone time) of the day it began, so a practice session left
  /// on after training cannot quietly discard real work on later days. A
  /// practice session without a start time predates this rule and is over.
  bool practiceDayIsOver(DateTime now) {
    if (!practice) return false;
    final started = practiceStartedAt?.toLocal();
    if (started == null) return true;
    final today = now.toLocal();
    return started.year != today.year ||
        started.month != today.month ||
        started.day != today.day;
  }

  const UserSession({
    required this.id,
    required this.username,
    this.firstName,
    this.mobile,
    required this.userTeamsUIDs,
    this.practice = false,
    this.practiceStartedAt,
  });

  /// This account as a practice session beginning at [startedAt] (now when
  /// omitted).
  UserSession asPractice([DateTime? startedAt]) => UserSession(
        id: id,
        username: username,
        firstName: firstName,
        mobile: mobile,
        userTeamsUIDs: userTeamsUIDs,
        practice: true,
        practiceStartedAt: (startedAt ?? DateTime.now()).toUtc(),
      );

  /// The session as stored on the phone (toJson). A session stored by an
  /// earlier version carries more keys, which are ignored.
  factory UserSession.fromJson(Map<String, dynamic> json) {
    return UserSession(
      id: json['id'] as String,
      username: json['username'] as String,
      firstName: json['firstName'] as String?,
      mobile: json['mobile'] as String?,
      userTeamsUIDs: List<String>.from(json['userTeamsUIDs'] ?? const []),
      practice: json['practice'] == true,
      practiceStartedAt: json['practiceStartedAt'] is String
          ? DateTime.tryParse(json['practiceStartedAt'] as String)
          : null,
    );
  }

  /// `activated` is written for a rollback to 6.1.2, whose session reader
  /// requires it.
  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'firstName': firstName,
        'mobile': mobile,
        'activated': true,
        'userTeamsUIDs': userTeamsUIDs,
        'practice': practice,
        'practiceStartedAt': practiceStartedAt?.toUtc().toIso8601String(),
      };

  String toJsonString() => json.encode(toJson());

  factory UserSession.fromJsonString(String jsonString) =>
      UserSession.fromJson(json.decode(jsonString));

  factory UserSession.fromUser(String jsonString) =>
      UserSession.fromJson(json.decode(jsonString));
}
