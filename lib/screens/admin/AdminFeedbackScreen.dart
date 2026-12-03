import 'package:provider/provider.dart';
import 'package:study_sphere_1/providers/Admin/AdminFeedbackProvider.dart';
import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';
import 'package:study_sphere_1/screens/admin/widgets/CustomAppBar.dart';
import 'package:study_sphere_1/screens/admin/widgets/AdminGreeting.dart';

class AdminFeedbackScreen extends StatefulWidget {
  const AdminFeedbackScreen({super.key});

  @override
  State<AdminFeedbackScreen> createState() => _AdminFeedbackScreenState();
}

class _AdminFeedbackScreenState extends State<AdminFeedbackScreen> {
  final TextEditingController _replyController = TextEditingController();
  String? _replyingToId;
  String _statusFilter = 'pending';

  // Future<void> _sendReply(String feedbackId) async {
  //   if (_replyController.text.trim().isEmpty) return;
  //   await FirebaseFirestore.instance
  //       .collection('feedback')
  //       .doc(feedbackId)
  //       .update({
  //         'adminResponse': _replyController.text.trim(),
  //         'status': 'done', // Mark status as done when admin responds
  //       });
  //   setState(() {
  //     _replyingToId = null;
  //     _replyController.clear();
  //   });
  // }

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
              Provider.of<AdminFeedbackProvider>(
                context,
                listen: false,
              ).refreshFeedbacks();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                const Text('Filter:'),
                const SizedBox(width: 12),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _statusFilter,
                          isExpanded: true,
                          isDense: true,
                          icon: const Icon(Icons.arrow_drop_down),
                          items: const [
                            DropdownMenuItem(
                              value: 'pending',
                              child: Text('Pending'),
                            ),
                            DropdownMenuItem(
                              value: 'done',
                              child: Text('Reviewed'),
                            ),
                            DropdownMenuItem(
                              value: 'all',
                              child: Text('All Feedback'),
                            ),
                          ],
                          onChanged: (val) {
                            setState(() {
                              _statusFilter = val ?? 'pending';
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Consumer<AdminFeedbackProvider>(
              builder: (context, provider, _) {
                if (provider.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.error != null) {
                  return Center(
                    child: Text('Error loading feedbacks: ${provider.error}'),
                  );
                }
                var feedbacks = provider.feedbacks;
                if (_statusFilter != 'all') {
                  feedbacks =
                      feedbacks
                          .where((f) => f.status == _statusFilter)
                          .toList();
                }
                if (feedbacks.isEmpty) {
                  return const Center(child: Text('No feedbacks found'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: feedbacks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final f = feedbacks[i];
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Star rating
                            Row(
                              children: List.generate(5, (idx) {
                                return Icon(
                                  idx < (f.rating.clamp(0, 5))
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: Colors.amber,
                                  size: 18,
                                );
                              }),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'User: ${f.userEmail}',
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(height: 8),
                            const SizedBox(height: 8),
                            // Tags / category chips
                            Wrap(
                              spacing: 8,
                              children:
                                  f.tags.map<Widget>((tag) {
                                    final tagStr = tag.toString();
                                    Color chipColor = Colors.blue;
                                    if (tagStr.toLowerCase().contains('ui') ||
                                        tagStr.toLowerCase().contains('ux')) {
                                      chipColor = Colors.blue;
                                    } else if (tagStr.toLowerCase().contains(
                                      'feature',
                                    )) {
                                      chipColor = Colors.purple;
                                    } else if (tagStr.toLowerCase().contains(
                                      'bug',
                                    )) {
                                      chipColor = Colors.red;
                                    } else {
                                      chipColor = Colors.grey;
                                    }
                                    return Chip(
                                      backgroundColor: Colors.transparent,
                                      side: BorderSide(
                                        color: chipColor,
                                        width: 1.5,
                                      ),
                                      label: Text(
                                        tagStr,
                                        style: TextStyle(
                                          color: chipColor,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                            ),
                            const SizedBox(height: 8),
                            Text('Suggestion: ${f.suggestion}'),
                            const SizedBox(height: 8),
                            const SizedBox(height: 8),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Timestamp: ${_formatTimestamp(f.timestamp)}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                // Status pill (read-only)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color:
                                          f.status == 'pending'
                                              ? Colors.orange
                                              : (f.status == 'done'
                                                  ? Colors.green
                                                  : Colors.grey),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Text(
                                    f.status == 'pending'
                                        ? 'Pending'
                                        : (f.status == 'done'
                                            ? 'Reviewed'
                                            : f.status),
                                    style: TextStyle(
                                      color:
                                          f.status == 'pending'
                                              ? Colors.orange
                                              : (f.status == 'done'
                                                  ? Colors.green
                                                  : Colors.grey),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (f.adminResponse != null &&
                                f.adminResponse!.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.green[50],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Admin Response: ${f.adminResponse}',
                                  style: const TextStyle(color: Colors.green),
                                ),
                              ),
                            if (f.adminResponse == null ||
                                f.adminResponse!.isEmpty)
                              _replyingToId == f.id
                                  ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      TextField(
                                        controller: _replyController,
                                        decoration: const InputDecoration(
                                          labelText: 'Reply to feedback',
                                          border: OutlineInputBorder(),
                                        ),
                                        minLines: 1,
                                        maxLines: 3,
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          ElevatedButton(
                                            onPressed: () async {
                                              await Provider.of<
                                                AdminFeedbackProvider
                                              >(
                                                context,
                                                listen: false,
                                              ).sendReply(
                                                f.id,
                                                _replyController.text.trim(),
                                              );
                                              setState(() {
                                                _replyingToId = null;
                                                _replyController.clear();
                                              });
                                            },
                                            child: const Text('Send'),
                                          ),
                                          const SizedBox(width: 8),
                                          TextButton(
                                            onPressed: () {
                                              setState(() {
                                                _replyingToId = null;
                                                _replyController.clear();
                                              });
                                            },
                                            child: const Text('Cancel'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  )
                                  : Row(
                                    children: [
                                      ElevatedButton(
                                        onPressed: () {
                                          setState(() {
                                            _replyingToId = f.id;
                                          });
                                        },
                                        child: const Text('Reply'),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red,
                                        ),
                                        onPressed: () async {
                                          await Provider.of<
                                            AdminFeedbackProvider
                                          >(
                                            context,
                                            listen: false,
                                          ).deleteFeedback(f.id);
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Feedback deleted.',
                                              ),
                                            ),
                                          );
                                        },
                                        child: Text(
                                          'Delete',
                                          style: AppTextStyles.button(
                                            context,
                                          ).copyWith(color: Colors.white),
                                        ),
                                      ),
                                    ],
                                  ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final two = (int n) => n.toString().padLeft(2, '0');
    final hh = two(dt.hour);
    final mm = two(dt.minute);
    final day = two(dt.day);
    final month = two(dt.month);
    final year = dt.year.toString();
    return '$hh:$mm $day/$month/$year';
  }
}


