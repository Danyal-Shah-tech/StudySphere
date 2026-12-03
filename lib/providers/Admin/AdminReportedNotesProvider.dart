import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart' as firebase_storage;

class AdminReportedNote {
  final String id;
  final String title;
  final String fileUrl;
  final int reportCount;
  final List<String> reportIds;
  final List<ReportDetail> reportDetails;

  AdminReportedNote({
    required this.id,
    required this.title,
    required this.fileUrl,
    required this.reportCount,
    required this.reportIds,
    required this.reportDetails,
  });
}

class ReportDetail {
  final String reason;
  final String description;
  final String reportedBy;
  final String noteTitle;
  final DateTime timestamp;

  ReportDetail({
    required this.reason,
    required this.description,
    required this.reportedBy,
    required this.noteTitle,
    required this.timestamp,
  });
}

class AdminReportedNotesProvider with ChangeNotifier {
  List<AdminReportedNote> _notes = [];
  bool _loading = true;
  String? _error;

  List<AdminReportedNote> get notes => _notes;
  bool get loading => _loading;
  String? get error => _error;

  AdminReportedNotesProvider() {
    setupRealtimeListener();
  }

  void setupRealtimeListener() {
    _loading = true;
    _error = null;
    notifyListeners();

    FirebaseFirestore.instance
        .collection('reports')
        .snapshots()
        .listen(
          (reportsSnap) {
            _loadReportedNotes(reportsSnap);
          },
          onError: (e) {
            _error = e.toString();
            _loading = false;
            notifyListeners();
          },
        );
  }

  Future<void> _loadReportedNotes(QuerySnapshot reportsSnap) async {
    try {
      final notesSnap =
          await FirebaseFirestore.instance.collection('notes').get();
      final usersSnap =
          await FirebaseFirestore.instance.collection('users').get();
      final Map<String, String> userIdToName = {};
      for (var doc in usersSnap.docs) {
        final data = doc.data();
        userIdToName[doc.id] = data['displayName'] ?? 'Unknown';
      }
      final Map<String, List<String>> noteReports = {};
      final Map<String, List<ReportDetail>> noteReportDetails = {};
      for (var doc in reportsSnap.docs) {
        final noteId = doc['noteId'] as String?;
        if (noteId != null) {
          noteReports[noteId] = (noteReports[noteId] ?? [])..add(doc.id);
          final reason = doc['reason']?.toString() ?? '';
          final description = doc['description']?.toString() ?? '';
          final reportedById = doc['reportedBy']?.toString() ?? '';
          final reportedBy = userIdToName[reportedById] ?? reportedById;
          final noteTitle = doc['noteTitle']?.toString() ?? '';
          final timestampRaw = doc['timestamp'];
          DateTime timestamp;
          if (timestampRaw is Timestamp) {
            timestamp = timestampRaw.toDate();
          } else if (timestampRaw is String) {
            timestamp = DateTime.tryParse(timestampRaw) ?? DateTime.now();
          } else {
            timestamp = DateTime.now();
          }
          final detail = ReportDetail(
            reason: reason,
            description: description,
            reportedBy: reportedBy,
            noteTitle: noteTitle,
            timestamp: timestamp,
          );
          noteReportDetails[noteId] =
              (noteReportDetails[noteId] ?? [])..add(detail);
        }
      }
      _notes =
          notesSnap.docs.where((doc) => noteReports.containsKey(doc.id)).map((
            doc,
          ) {
            final data = doc.data();
            return AdminReportedNote(
              id: doc.id,
              title: data['title'] ?? '',
              fileUrl: data['fileUrl'] ?? '',
              reportCount: noteReports[doc.id]?.length ?? 0,
              reportIds: noteReports[doc.id] ?? [],
              reportDetails:
                  (noteReportDetails[doc.id] != null)
                      ? noteReportDetails[doc.id]!
                      : <ReportDetail>[],
            );
          }).toList();
      _loading = false;
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> refreshReportedNotes() async {
    _loading = true;
    notifyListeners();
    try {
      final reportsSnap =
          await FirebaseFirestore.instance.collection('reports').get();
      await _loadReportedNotes(reportsSnap);
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> deleteNoteAndReports(String noteId, String fileUrl) async {
    // Delete note from notes collection
    await FirebaseFirestore.instance.collection('notes').doc(noteId).delete();
    // Delete all related reports
    final reportsSnap =
        await FirebaseFirestore.instance
            .collection('reports')
            .where('noteId', isEqualTo: noteId)
            .get();
    for (var doc in reportsSnap.docs) {
      await doc.reference.delete();
    }
    // Delete file from Firebase Storage
    if (fileUrl.isNotEmpty) {
      try {
        // Extract the storage path from the fileUrl
        final storageRef = firebase_storage.FirebaseStorage.instance.refFromURL(
          fileUrl,
        );
        await storageRef.delete();
      } catch (e) {
        // Optionally handle error (e.g., log or show message)
      }
    }
    // Real-time listener will automatically update
  }

  Future<void> dismissReports(String noteId) async {
    // Delete all related reports but keep the note
    final reportsSnap =
        await FirebaseFirestore.instance
            .collection('reports')
            .where('noteId', isEqualTo: noteId)
            .get();
    for (var doc in reportsSnap.docs) {
      await doc.reference.delete();
    }
    // Real-time listener will pick up changes
  }
}
