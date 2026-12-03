import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String displayName;
  final String email;
  final String role;
  final String? profileImageUrl; // Nullable
  final String? photoURL; // For compatibility with Firestore field
  final String? status; // Nullable user status, e.g. 'online' or 'offline'
  final int points;
  final int aiPoints;
  final int streak;
  final int quizzesTaken;
  final List<String> badges;
  final String? bio;
  final String? fieldOfInterest;
  final String? qualificationLevel;
  final String? rank;
  final DateTime? dob;
  final DateTime? lastLogin;

  UserModel({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.role,
    this.profileImageUrl,
    this.photoURL,
    this.status,
    this.points = 0,
    this.aiPoints = 0,
    this.streak = 0,
    this.quizzesTaken = 0,
    this.badges = const [],
    this.bio,
    this.fieldOfInterest,
    this.qualificationLevel,
    this.rank,
    this.dob,
    this.lastLogin,
  });

  factory UserModel.fromMap(Map<String, dynamic> data) {
    DateTime? lastLogin;
    if (data['lastLogin'] is Timestamp) {
      lastLogin = (data['lastLogin'] as Timestamp).toDate();
    } else if (data['lastLogin'] is DateTime) {
      lastLogin = data['lastLogin'];
    }
    return UserModel(
      uid: data['uid'] ?? '',
      displayName: data['displayName'] ?? '',
      email: data['email'] ?? '',
      role: data['role'] ?? '',
      profileImageUrl: data['profileImageUrl'],
      photoURL: data['photoURL'],
      status: data['status'],
      points:
          data['points'] is int
              ? data['points']
              : (data['points'] == null
                  ? 0
                  : int.tryParse(data['points'].toString()) ?? 0),
      aiPoints:
          data['aiPoints'] is int
              ? data['aiPoints']
              : (data['aiPoints'] == null
                  ? 0
                  : int.tryParse(data['aiPoints'].toString()) ?? 0),
      streak:
          data['streak'] is int
              ? data['streak']
              : (data['streak'] == null
                  ? 0
                  : int.tryParse(data['streak'].toString()) ?? 0),
      quizzesTaken:
          data['quizzesTaken'] is int
              ? data['quizzesTaken']
              : (data['quizzesTaken'] == null
                  ? 0
                  : int.tryParse(data['quizzesTaken'].toString()) ?? 0),
      badges:
          data['badges'] is List
              ? List<String>.from(data['badges'].map((e) => e.toString()))
              : <String>[],
      bio: data['bio'],
      fieldOfInterest: data['fieldOfInterest'],
      qualificationLevel: data['qualificationLevel'],
      rank: data['rank'],
      dob:
          data['dob'] is Timestamp
              ? (data['dob'] as Timestamp).toDate()
              : (data['dob'] is DateTime ? data['dob'] : null),
      lastLogin: lastLogin,
    );
  }

  factory UserModel.fromSnapshot(DocumentSnapshot snapshot) {
    final data = snapshot.data() as Map<String, dynamic>? ?? {};
    return UserModel.fromMap({...data, 'uid': snapshot.id});
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'email': email,
      'role': role,
      'profileImageUrl': profileImageUrl,
      'photoURL': photoURL,
      'status': status,
      'points': points,
      'aiPoints': aiPoints,
      'streak': streak,
      'quizzesTaken': quizzesTaken,
      'badges': badges,
      'bio': bio,
      'fieldOfInterest': fieldOfInterest,
      'qualificationLevel': qualificationLevel,
      'rank': rank,
      'dob': dob,
      'lastLogin': lastLogin,
    };
  }
}
