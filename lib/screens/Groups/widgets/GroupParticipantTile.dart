import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class GroupParticipantTile extends StatelessWidget {
  final String name;
  final String photo;
  final bool isOnline;
  final String lastSeenStr;
  final bool isAdmin;
  final double fontScale;
  final String initials;
  final Widget? trailing;
  const GroupParticipantTile({
    super.key,
    required this.name,
    required this.photo,
    required this.isOnline,
    required this.lastSeenStr,
    required this.isAdmin,
    required this.fontScale,
    required this.initials,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: CircleAvatar(
            radius: 20 * fontScale,
            backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
            backgroundColor: Colors.grey.shade300,
            child:
                photo.isEmpty
                    ? Text(
                      initials,
                      style: AppTextStyles.heading(
                        context,
                      ).copyWith(fontSize: 16 * fontScale, color: Colors.black),
                    )
                    : null,
          ),
          title: Text(
            name,
            style: AppTextStyles.heading(
              context,
            ).copyWith(fontSize: 16 * fontScale),
          ),
          subtitle:
              isOnline
                  ? Text(
                    'Online',
                    style: AppTextStyles.subtitle(
                      context,
                    ).copyWith(fontSize: 14 * fontScale, color: Colors.green),
                  )
                  : (lastSeenStr.isNotEmpty
                      ? Text(
                        lastSeenStr,
                        style: AppTextStyles.subtitle(context).copyWith(
                          fontSize: 14 * fontScale,
                          color: Colors.grey.shade600,
                        ),
                      )
                      : null),
          trailing:
              isAdmin
                  ? Container(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2FA4A0),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Admin',
                      style: AppTextStyles.label(
                        context,
                      ).copyWith(fontSize: 12 * fontScale, color: Colors.white),
                    ),
                  )
                  : trailing,
        ),
      ],
    );
  }
}

