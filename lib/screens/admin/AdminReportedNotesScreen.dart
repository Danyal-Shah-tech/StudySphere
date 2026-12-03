import 'package:provider/provider.dart';
import 'package:study_sphere_1/providers/Admin/AdminReportedNotesProvider.dart';
import 'package:flutter/material.dart';
import 'package:study_sphere_1/screens/Notes/widgets/PdfViewerScreen.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:study_sphere_1/screens/admin/widgets/CustomAppBar.dart';
import 'package:study_sphere_1/screens/admin/widgets/AdminGreeting.dart';

class AdminReportedNotesScreen extends StatelessWidget {
  void _viewNote(BuildContext context, String fileUrl, String fileName) {
    final urlLower = fileUrl.toLowerCase();
    final nameLower = fileName.toLowerCase();
    final isPdf =
        RegExp(r'\.pdf(\?|$)').hasMatch(urlLower) || nameLower.endsWith('.pdf');
    final isImage =
        RegExp(r'\.(jpg|jpeg|png)(\?|$)').hasMatch(urlLower) ||
        nameLower.endsWith('.jpg') ||
        nameLower.endsWith('.jpeg') ||
        nameLower.endsWith('.png');
    if (isPdf) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder:
              (context) =>
                  PDFViewerScreen(fileUrl: fileUrl, fileName: fileName),
        ),
      );
    } else if (isImage) {
      showDialog(
        context: context,
        builder:
            (ctx) => Dialog(
              child: InteractiveViewer(
                child: Image.network(fileUrl, fit: BoxFit.contain),
              ),
            ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unsupported file type for viewing.')),
      );
    }
  }

  const AdminReportedNotesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        compact: true,
        primaryFilled: true,
        titleWidget: const AdminGreeting(),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<AdminReportedNotesProvider>(
                context,
                listen: false,
              ).refreshReportedNotes();
            },
          ),
        ],
      ),
      body: Consumer<AdminReportedNotesProvider>(
        builder: (context, provider, _) {
          if (provider.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.error != null) {
            return Center(
              child: Text(
                'Error loading reported notes: [36m${provider.error}[39m',
              ),
            );
          }
          if (provider.notes.isEmpty) {
            return const Center(child: Text('No reported notes found'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: provider.notes.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final n = provider.notes[i];
              return ReportedNoteCard(
                note: n,
                onPreview: () => _viewNote(context, n.fileUrl, n.title),
                onDelete: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder:
                        (ctx) => AlertDialog(
                          title: const Text('Delete Note'),
                          content: const Text(
                            'Are you sure you want to permanently delete this note and all related reports?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(true),
                              child: const Text(
                                'Delete',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                  );
                  if (confirm == true) {
                    await Provider.of<AdminReportedNotesProvider>(
                      context,
                      listen: false,
                    ).deleteNoteAndReports(n.id, n.fileUrl);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Note and related reports deleted.'),
                      ),
                    );
                  }
                },
                onKeep: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder:
                        (ctx) => AlertDialog(
                          title: const Text('Dismiss Reports'),
                          content: const Text(
                            'Mark these reports as reviewed and keep the note (reports will be removed).',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(true),
                              child: const Text('Keep Note'),
                            ),
                          ],
                        ),
                  );
                  if (confirm == true) {
                    await Provider.of<AdminReportedNotesProvider>(
                      context,
                      listen: false,
                    ).dismissReports(n.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Reports dismissed and note retained.'),
                      ),
                    );
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}

String _timeAgo(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${dt.day}/${dt.month}/${dt.year}';
}

class ReportedNoteCard extends StatelessWidget {
  final AdminReportedNote note;
  final VoidCallback onPreview;
  final Future<void> Function() onDelete;
  final Future<void> Function() onKeep;

  const ReportedNoteCard({
    Key? key,
    required this.note,
    required this.onPreview,
    required this.onDelete,
    required this.onKeep,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.insert_drive_file, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    note.title.isNotEmpty ? note.title : 'Untitled Note',
                    style: AppTextStyles.heading(
                      context,
                    ).copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.shade600,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${note.reportCount} reports',
                    style: AppTextStyles.button(
                      context,
                    ).copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Column(
              children:
                  note.reportDetails.map((r) {
                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 18,
                        child: Text(
                          r.reportedBy.isNotEmpty
                              ? r.reportedBy[0].toUpperCase()
                              : '?',
                        ),
                      ),
                      title: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Chip(
                            label: Text(
                              r.reason.isNotEmpty ? r.reason : 'Other',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            backgroundColor: Colors.transparent,
                          ),
                          if (r.description.isNotEmpty)
                            Text(
                              r.description,
                              style: AppTextStyles.muted(
                                context,
                              ).copyWith(fontSize: 13),
                            ),
                        ],
                      ),
                      subtitle: Text(
                        'By ${r.reportedBy} • ${_timeAgo(r.timestamp)}',
                      ),
                    );
                  }).toList(),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Switch to stacked layout on narrow widths to avoid overflow
                if (constraints.maxWidth < 420) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: onPreview,
                            icon: const Icon(Icons.remove_red_eye),
                            label: const Text('Preview File'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () async => await onKeep(),
                            child: const Text('Keep Note'),
                            style: OutlinedButton.styleFrom(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                          onPressed: () async => await onDelete(),
                          icon: const Icon(Icons.delete, color: Colors.white),
                          label: Text(
                            'Delete Note',
                            style: AppTextStyles.button(
                              context,
                            ).copyWith(color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  );
                }

                // Default horizontal layout for wider screens
                return Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: onPreview,
                      icon: const Icon(Icons.remove_red_eye),
                      label: const Text('Preview File'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () async => await onKeep(),
                      child: const Text('Keep Note'),
                      style: OutlinedButton.styleFrom(),
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      onPressed: () async => await onDelete(),
                      icon: const Icon(Icons.delete, color: Colors.white),
                      label: Text(
                        'Delete Note',
                        style: AppTextStyles.button(
                          context,
                        ).copyWith(color: Colors.white),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}


