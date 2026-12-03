import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class ActivityLogCard extends StatefulWidget {
  final String adminActionsCollection;
  final String systemEventsCollection;

  const ActivityLogCard({
    super.key,
    this.adminActionsCollection = 'admin_actions',
    this.systemEventsCollection = 'system_events',
  });
  @override
  State<ActivityLogCard> createState() => _ActivityLogCardState();
}

class _ActivityLogCardState extends State<ActivityLogCard> {
  bool _expanded = true;

  Widget _buildListFromSnapshot(
    BuildContext context,
    AsyncSnapshot<QuerySnapshot> snapshot,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    final docs = snapshot.data?.docs ?? [];
    if (docs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Text('No recent items'),
      );
    }
    return Column(
      children:
          docs.map((d) {
            final data = d.data() as Map<String, dynamic>;
            final title = (data['title'] ?? data['action'] ?? '').toString();
            final subtitle =
                (data['detail'] ?? data['detail'] ?? '').toString();
            final ts = data['timestamp'];
            String timeStr = '';
            try {
              if (ts is Timestamp) {
                timeStr = ts.toDate().toString();
              } else if (ts is String) {
                timeStr = ts;
              }
            } catch (_) {}
            return ListTile(
              dense: true,
              title: Text(title, style: AppTextStyles.label(context)),
              subtitle: Text(subtitle),
              trailing: Text(timeStr, style: const TextStyle(fontSize: 11)),
            );
          }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Activity Log',
                    style: AppTextStyles.heading(context),
                  ),
                ),
                IconButton(
                  icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (!_expanded) ...[
              // summary counts when collapsed
              Row(
                children: [
                  StreamBuilder<QuerySnapshot>(
                    stream:
                        FirebaseFirestore.instance
                            .collection(widget.adminActionsCollection)
                            .snapshots(),
                    builder: (context, snap) {
                      final count = snap.data?.size ?? 0;
                      return Chip(label: Text('Admin actions: $count'));
                    },
                  ),
                  const SizedBox(width: 8),
                  StreamBuilder<QuerySnapshot>(
                    stream:
                        FirebaseFirestore.instance
                            .collection(widget.systemEventsCollection)
                            .snapshots(),
                    builder: (context, snap) {
                      final count = snap.data?.size ?? 0;
                      return Chip(label: Text('System events: $count'));
                    },
                  ),
                ],
              ),
            ],
            if (_expanded) ...[
              const SizedBox(height: 8),
              Text('Recent Admin Actions', style: AppTextStyles.label(context)),
              const SizedBox(height: 8),
              StreamBuilder<QuerySnapshot>(
                stream:
                    FirebaseFirestore.instance
                        .collection(widget.adminActionsCollection)
                        .orderBy('timestamp', descending: true)
                        .limit(5)
                        .snapshots(),
                builder: (context, snapshot) {
                  return _buildListFromSnapshot(context, snapshot);
                },
              ),
              const Divider(),
              const SizedBox(height: 8),
              Text('System Events', style: AppTextStyles.label(context)),
              const SizedBox(height: 8),
              StreamBuilder<QuerySnapshot>(
                stream:
                    FirebaseFirestore.instance
                        .collection(widget.systemEventsCollection)
                        .orderBy('timestamp', descending: true)
                        .limit(5)
                        .snapshots(),
                builder: (context, snapshot) {
                  return _buildListFromSnapshot(context, snapshot);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

