import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:study_sphere_1/providers/Admin/AdminUserProvider.dart';
import 'package:study_sphere_1/screens/admin/widgets/AdminUserCard.dart';
import 'package:study_sphere_1/screens/admin/widgets/CustomAppBar.dart';
import 'package:study_sphere_1/screens/admin/widgets/AdminGreeting.dart';
import 'package:study_sphere_1/widgets/TagPill.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({Key? key}) : super(key: key);

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String _searchQuery = '';
  bool _showDeletedUsers = false;
  int _refreshKey = 0;
  String _sortBy = 'name'; // 'name', 'joined', 'reports'
  bool _sortAscending = true;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPadding = screenWidth < 600 ? 8.0 : 24.0;
    final isTablet = screenWidth > 600;
    final cardWidth =
        isTablet
            ? ((screenWidth - 2 * horizontalPadding - 32) / 2).clamp(
              300.0,
              500.0,
            )
            : (screenWidth - 2 * horizontalPadding).clamp(
              300.0,
              double.infinity,
            );

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Admin-style header (consistent across admin screens)
          CustomAppBar(
            compact: true,
            primaryFilled: true,
            titleWidget: const AdminGreeting(),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  Provider.of<AdminUserProvider>(
                    context,
                    listen: false,
                  ).reloadUsers();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Search bar with sort icon
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search users...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: PopupMenuButton<String>(
                  icon: const Icon(Icons.sort),
                  onSelected: (value) {
                    setState(() {
                      if (_sortBy == value) {
                        _sortAscending = !_sortAscending;
                      } else {
                        _sortBy = value;
                        _sortAscending = true;
                      }
                    });
                  },
                  itemBuilder:
                      (BuildContext context) => <PopupMenuEntry<String>>[
                        if (!_showDeletedUsers) ...[
                          const PopupMenuItem<String>(
                            value: 'name',
                            child: Text('Sort by Name'),
                          ),
                          const PopupMenuItem<String>(
                            value: 'joined',
                            child: Text('Sort by Join Date'),
                          ),
                          const PopupMenuItem<String>(
                            value: 'reports',
                            child: Text('Sort by Reports'),
                          ),
                        ] else ...[
                          const PopupMenuItem<String>(
                            value: 'name',
                            child: Text('Sort by Name'),
                          ),
                          const PopupMenuItem<String>(
                            value: 'deletedAt',
                            child: Text('Sort by Deletion Date'),
                          ),
                        ],
                      ],
                ),
                filled: true,
                fillColor: Theme.of(context).cardColor,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          const SizedBox(height: 12),

          // Toggle pills (centered)
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TagPill(
                    label: 'Active Users',
                    selected: !_showDeletedUsers,
                    onTap: () => setState(() => _showDeletedUsers = false),
                  ),
                  const SizedBox(width: 8),
                  TagPill(
                    label: 'Deleted Users',
                    selected: _showDeletedUsers,
                    onTap: () => setState(() => _showDeletedUsers = true),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),
          // Content area
          !_showDeletedUsers
              ? Consumer<AdminUserProvider>(
                builder: (context, provider, _) {
                  if (provider.loading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (provider.error != null) {
                    return Center(
                      child: Text('Error loading users: ${provider.error}'),
                    );
                  }
                  final query = _searchQuery.toLowerCase();
                  final filteredUsers =
                      provider.users.where((user) {
                        return user.name.toLowerCase().contains(query) ||
                            user.email.toLowerCase().contains(query);
                      }).toList();

                  // Apply sorting
                  if (_sortBy == 'name') {
                    filteredUsers.sort(
                      (a, b) =>
                          _sortAscending
                              ? a.name.compareTo(b.name)
                              : b.name.compareTo(a.name),
                    );
                  } else if (_sortBy == 'joined') {
                    filteredUsers.sort(
                      (a, b) =>
                          _sortAscending
                              ? a.joined.compareTo(b.joined)
                              : b.joined.compareTo(a.joined),
                    );
                  } else if (_sortBy == 'reports') {
                    filteredUsers.sort(
                      (a, b) =>
                          _sortAscending
                              ? a.reports.compareTo(b.reports)
                              : b.reports.compareTo(a.reports),
                    );
                  }

                  if (filteredUsers.isEmpty) {
                    return const Center(child: Text('No users found'));
                  }

                  // On small screens show a single-column ListView for clarity and fit.
                  if (screenWidth < 600) {
                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filteredUsers.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, idx) {
                        final user = filteredUsers[idx];
                        return AdminUserCard(
                          name: user.name,
                          email: user.email,
                          status: user.status,
                          reports: user.reports,
                          notes: user.notes,
                          joined: user.joined,
                          photoUrl: user.photoUrl,
                        );
                      },
                    );
                  }

                  // Larger screens: wrap into cards with constrained width
                  return SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      alignment: WrapAlignment.start,
                      children:
                          filteredUsers.map((user) {
                            return ConstrainedBox(
                              constraints: BoxConstraints(
                                minWidth: 300,
                                maxWidth: cardWidth,
                              ),
                              child: SizedBox(
                                width: cardWidth,
                                child: AdminUserCard(
                                  name: user.name,
                                  email: user.email,
                                  status: user.status,
                                  reports: user.reports,
                                  notes: user.notes,
                                  joined: user.joined,
                                  photoUrl: user.photoUrl,
                                ),
                              ),
                            );
                          }).toList(),
                    ),
                  );
                },
              )
              : FutureBuilder(
                key: ValueKey('${_searchQuery}_$_refreshKey'),
                future:
                    FirebaseFirestore.instance
                        .collection('deleted_users')
                        .get(),
                builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text('Error loading deleted users'),
                      ),
                    );
                  }
                  final docs = snapshot.data?.docs ?? [];

                  // Remove duplicates based on UID
                  final seen = <String>{};
                  final uniqueDocs = <QueryDocumentSnapshot>[];
                  for (final doc in docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    final uid = data['uid'] as String?;
                    if (uid != null && !seen.contains(uid)) {
                      seen.add(uid);
                      uniqueDocs.add(doc);
                    }
                  }

                  final query = _searchQuery.toLowerCase();
                  final filtered =
                      uniqueDocs.where((d) {
                        final data = d.data() as Map<String, dynamic>;
                        final name =
                            (data['displayName'] ?? '')
                                .toString()
                                .toLowerCase();
                        final email =
                            (data['email'] ?? '').toString().toLowerCase();
                        return name.contains(query) || email.contains(query);
                      }).toList();

                  // Apply sorting for deleted users
                  if (_sortBy == 'name') {
                    filtered.sort((a, b) {
                      final dataA = a.data() as Map<String, dynamic>;
                      final dataB = b.data() as Map<String, dynamic>;
                      final nameA = (dataA['displayName'] ?? '').toString();
                      final nameB = (dataB['displayName'] ?? '').toString();
                      return _sortAscending
                          ? nameA.compareTo(nameB)
                          : nameB.compareTo(nameA);
                    });
                  } else if (_sortBy == 'deletedAt') {
                    filtered.sort((a, b) {
                      final dataA = a.data() as Map<String, dynamic>;
                      final dataB = b.data() as Map<String, dynamic>;
                      final dateA =
                          dataA['deletedAt'] is Timestamp
                              ? (dataA['deletedAt'] as Timestamp).toDate()
                              : DateTime.now();
                      final dateB =
                          dataB['deletedAt'] is Timestamp
                              ? (dataB['deletedAt'] as Timestamp).toDate()
                              : DateTime.now();
                      return _sortAscending
                          ? dateA.compareTo(dateB)
                          : dateB.compareTo(dateA);
                    });
                  }

                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.person_off,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No deleted users found',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  // Improved UI for deleted users
                  if (screenWidth < 600) {
                    return ListView.separated(
                      padding: const EdgeInsets.all(12),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final data = filtered[i].data() as Map<String, dynamic>;
                        final deletedAtStr =
                            data['deletedAt'] != null
                                ? data['deletedAt'] is Timestamp
                                    ? (data['deletedAt'] as Timestamp)
                                        .toDate()
                                        .toString()
                                        .split(' ')[0]
                                    : data['deletedAt'].toString().split(' ')[0]
                                : 'Unknown';
                        return Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.red[100],
                              child: Icon(
                                Icons.person_off,
                                color: Colors.red[700],
                              ),
                            ),
                            title: Text(
                              data['displayName'] ?? 'Unknown',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  data['email'] ?? '',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.color
                                        ?.withOpacity(0.7),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red[50],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Deleted: $deletedAtStr',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall?.copyWith(
                                      color: Colors.red[700],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  }

                  // Better UI for larger screens - card grid
                  return SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      alignment: WrapAlignment.start,
                      children:
                          filtered.map((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final deletedAtStr =
                                data['deletedAt'] != null
                                    ? data['deletedAt'] is Timestamp
                                        ? (data['deletedAt'] as Timestamp)
                                            .toDate()
                                            .toString()
                                            .split(' ')[0]
                                        : data['deletedAt'].toString().split(
                                          ' ',
                                        )[0]
                                    : 'Unknown';
                            return ConstrainedBox(
                              constraints: BoxConstraints(
                                minWidth: 300,
                                maxWidth: cardWidth,
                              ),
                              child: Card(
                                elevation: 3,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 28,
                                            backgroundColor: Colors.red[100],
                                            child: Icon(
                                              Icons.person_off,
                                              size: 32,
                                              color: Colors.red[700],
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  data['displayName'] ??
                                                      'Unknown',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleMedium
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  data['email'] ?? '',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: Theme.of(context)
                                                            .textTheme
                                                            .bodySmall
                                                            ?.color
                                                            ?.withOpacity(0.6),
                                                      ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      const Divider(height: 1),
                                      const SizedBox(height: 12),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.red[50],
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: Colors.red[200]!,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.calendar_today,
                                              size: 14,
                                              color: Colors.red[700],
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Deleted: $deletedAtStr',
                                              style: Theme.of(
                                                context,
                                              ).textTheme.bodySmall?.copyWith(
                                                color: Colors.red[700],
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                    ),
                  );
                },
              ),
        ],
      ),
    );
  }
}


