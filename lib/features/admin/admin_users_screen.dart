import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/user_model.dart';
import '../../models/user_role.dart';
import '../../services/firestore_user_service.dart';

/// Admin screen showing all registered users with real-time Firestore synchronization.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final FirestoreUserService _userService = FirestoreUserService();
  String _searchQuery = '';
  String _filterRole = 'All';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleUserStatus(UserModel user) async {
    final newStatus = !user.isActive;
    try {
      await _userService.setUserActiveStatus(user.uid, newStatus);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: newStatus ? AppColors.success : AppColors.error,
          content: Text(
            newStatus
                ? '${user.name} reactivated.'
                : '${user.name} deactivated. They can no longer log in.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Failed to update status: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Registered Users')),
      body: StreamBuilder<List<UserModel>>(
        stream: _userService.usersStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final allUsers = snapshot.data ?? [];
          final filtered = allUsers.where((user) {
            final matchesSearch = _searchQuery.isEmpty ||
                user.name.toLowerCase().contains(_searchQuery) ||
                user.phoneNumber.contains(_searchQuery) ||
                (user.email != null &&
                    user.email!.toLowerCase().contains(_searchQuery));
            final matchesRole = _filterRole == 'All' ||
                user.role.displayName == _filterRole;
            return matchesSearch && matchesRole;
          }).toList();

          return Column(
            children: [
              // Search + Filter bar
              Padding(
                padding: AppConstants.paddingScreen,
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(
                          () => _searchQuery = val.trim().toLowerCase()),
                      decoration: InputDecoration(
                        hintText: 'Search by name, email, or phone...',
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: AppColors.textMuted),
                        border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppConstants.radiusM)),
                        enabledBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppConstants.radiusM),
                            borderSide:
                                const BorderSide(color: AppColors.cardBorder)),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          'All',
                          'Customer',
                          'Service Worker',
                          'Administrator'
                        ]
                            .map((role) => Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(role),
                                    selected: _filterRole == role,
                                    onSelected: (_) =>
                                        setState(() => _filterRole = role),
                                    selectedColor: AppColors.primary,
                                    labelStyle: TextStyle(
                                      color: _filterRole == role
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ),

              // Users count
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spaceM),
                child: Row(
                  children: [
                    Text('${filtered.length} users registered',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No registered users found.',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.spaceM),
                        itemCount: filtered.length,
                        separatorBuilder: (_, r) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final user = filtered[index];
                          return _UserTile(
                              user: user,
                              onToggle: () => _toggleUserStatus(user));
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  final UserModel user;
  final VoidCallback onToggle;

  const _UserTile({required this.user, required this.onToggle});

  Color get _roleColor {
    switch (user.role) {
      case UserRole.admin:
        return AppColors.accent;
      case UserRole.worker:
        return AppColors.secondary;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayContact =
        (user.email != null && user.email!.isNotEmpty)
            ? user.email!
            : user.phoneNumber;

    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceM),
      decoration: BoxDecoration(
        color: user.isActive ? AppColors.surface : AppColors.background,
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        border: Border.all(
            color: user.isActive
                ? AppColors.cardBorder
                : AppColors.error.withAlpha(60)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: _roleColor.withAlpha(25),
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _roleColor),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(user.name,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _roleColor.withAlpha(20),
                        borderRadius: BorderRadius.circular(
                            AppConstants.radiusFull),
                      ),
                      child: Text(user.role.displayName,
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: _roleColor)),
                    ),
                  ],
                ),
                Text(
                  displayContact,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                if (!user.isActive)
                  const Text('DEACTIVATED',
                      style: TextStyle(
                          fontSize: 11,
                          color: AppColors.error,
                          fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          if (user.role != UserRole.admin)
            Switch(
              value: user.isActive,
              onChanged: (_) => onToggle(),
              activeThumbColor: AppColors.success,
            ),
        ],
      ),
    );
  }
}
