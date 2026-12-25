import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/user_model.dart';
import '../../models/user_role.dart';
import '../../services/auth_notifier.dart';
import '../../services/firestore_user_service.dart';
import 'admin_shell.dart';

/// Screen 34: Workers and customers management screen synced with FirestoreUserService.
class AdminUsersScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;

  const AdminUsersScreen({super.key, this.authNotifier});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String _searchQuery = '';
  String _selectedTab = 'Workers';

  Future<void> _toggleUserStatus(UserModel user) async {
    final newStatus = !user.isActive;
    try {
      await FirestoreUserService().setUserActiveStatus(user.uid, newStatus);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: newStatus ? AppColors.primary : AppColors.emergency,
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
          backgroundColor: AppColors.emergency,
          content: Text('Failed to update status: $e'),
        ),
      );
    }
  }

  static final List<_DemoAccountRow> _fallbackWorkers = [
    const _DemoAccountRow(
      'Faisal Mehmood',
      'AC technician',
      'Faisalabad',
      '4.8',
      '121',
      true,
      'Aug 2026',
    ),
    const _DemoAccountRow(
      'Naveed Anwar',
      'Mason',
      'Multan',
      '4.7',
      '88',
      true,
      'Sep 2026',
    ),
    const _DemoAccountRow(
      'Ali Raza',
      'Plumber',
      'Sahiwal',
      '4.8',
      '158',
      true,
      'Mar 2026',
    ),
    const _DemoAccountRow(
      'Waqas Iqbal',
      'Electrician',
      'Sahiwal',
      '4.7',
      '301',
      true,
      'Jan 2026',
    ),
    const _DemoAccountRow(
      'Bilal Ahmed',
      'Carpenter',
      'Okara',
      '4.9',
      '131',
      true,
      'Feb 2026',
    ),
    const _DemoAccountRow(
      'Usman Tariq',
      'AC technician',
      'Sahiwal',
      '4.7',
      '96',
      false,
      'May 2026',
    ),
    const _DemoAccountRow(
      'Hamza Shafiq',
      'Electrician',
      'Sahiwal',
      '4.8',
      '143',
      true,
      'Apr 2026',
    ),
    const _DemoAccountRow(
      'Muhammad Imran',
      'Electrician',
      'Sahiwal',
      '4.9',
      '212',
      true,
      'Dec 2026',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final hasFirebase = Firebase.apps.isNotEmpty;

    return AdminShell(
      activeIndex: 2,
      pendingCount: 12,
      title: 'Workers and customers',
      subtitle: 'Manage accounts across all five cities',
      authNotifier: widget.authNotifier,
      onSearchChanged: (v) =>
          setState(() => _searchQuery = v.trim().toLowerCase()),
      child: hasFirebase
          ? StreamBuilder<List<UserModel>>(
              stream: FirestoreUserService().usersStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final users = snapshot.data ?? [];
                if (users.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No users found in Firestore yet.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }

                final suspendedCount = users.where((u) => !u.isActive).length;
                final filtered = users.where((u) {
                  final matchesSearch =
                      _searchQuery.isEmpty ||
                      u.name.toLowerCase().contains(_searchQuery) ||
                      u.phoneNumber.contains(_searchQuery) ||
                      (u.email?.toLowerCase().contains(_searchQuery) ?? false);
                  final matchesTab =
                      (_selectedTab == 'Workers' &&
                          u.role == UserRole.worker &&
                          u.isActive) ||
                      (_selectedTab == 'Customers' &&
                          u.role == UserRole.customer &&
                          u.isActive) ||
                      (_selectedTab == 'Suspended' && !u.isActive);
                  return matchesSearch && matchesTab;
                }).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildFilterBar(suspendedCount),
                    const SizedBox(height: 16),
                    if (filtered.isEmpty)
                      const KhCard(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No matching accounts found.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    else
                      KhCard(
                        padding: EdgeInsets.zero,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(
                              AppColors.background,
                            ),
                            columns: const [
                              DataColumn(
                                label: Text(
                                  'Name',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Role',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Contact',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Verification',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Status',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Action',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                            rows: filtered.map((u) {
                              final contact =
                                  (u.email != null && u.email!.isNotEmpty)
                                  ? u.email!
                                  : u.phoneNumber;
                              return DataRow(
                                cells: [
                                  DataCell(
                                    Row(
                                      children: [
                                        KhAvatar(name: u.name, size: 36),
                                        const SizedBox(width: 10),
                                        Text(
                                          u.name,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  DataCell(Text(u.role.displayName)),
                                  DataCell(Text(contact)),
                                  DataCell(
                                    Text(
                                      u.emailVerified ? 'Verified' : 'Pending',
                                    ),
                                  ),
                                  DataCell(
                                    u.isActive
                                        ? KhStatusPill.approved('Active')
                                        : KhStatusPill.rejected('Suspended'),
                                  ),
                                  DataCell(
                                    u.role == UserRole.admin
                                        ? const Text('—')
                                        : IconButton(
                                            icon: Icon(
                                              u.isActive
                                                  ? Icons.block_outlined
                                                  : Icons.check_circle_outline,
                                              color: u.isActive
                                                  ? AppColors.emergency
                                                  : AppColors.primary,
                                            ),
                                            tooltip: u.isActive
                                                ? 'Suspend account'
                                                : 'Reactivate account',
                                            onPressed: () =>
                                                _toggleUserStatus(u),
                                          ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                  ],
                );
              },
            )
          : _buildFallbackTable(),
    );
  }

  Widget _buildFilterBar(int suspendedCount) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        KhFilterPill(
          label: 'Workers',
          selected: _selectedTab == 'Workers',
          onTap: () => setState(() => _selectedTab = 'Workers'),
        ),
        KhFilterPill(
          label: 'Customers',
          selected: _selectedTab == 'Customers',
          onTap: () => setState(() => _selectedTab = 'Customers'),
        ),
        KhFilterPill(
          label: 'Suspended $suspendedCount',
          selected: _selectedTab == 'Suspended',
          onTap: () => setState(() => _selectedTab = 'Suspended'),
        ),
      ],
    );
  }

  Widget _buildFallbackTable() {
    final suspendedCount = _fallbackWorkers.where((w) => !w.active).length;
    final rows = _fallbackWorkers.where((w) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          w.name.toLowerCase().contains(_searchQuery) ||
          w.city.toLowerCase().contains(_searchQuery);
      if (_selectedTab == 'Suspended') return matchesSearch && !w.active;
      if (_selectedTab == 'Customers') return false;
      return matchesSearch;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildFilterBar(suspendedCount),
        const SizedBox(height: 16),
        KhCard(
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(AppColors.background),
              columns: const [
                DataColumn(
                  label: Text(
                    'Name',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Skill',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'City',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Rating',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Jobs',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Status',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Joined',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                DataColumn(label: Text('')),
              ],
              rows: rows
                  .map(
                    (w) => DataRow(
                      cells: [
                        DataCell(
                          Row(
                            children: [
                              KhAvatar(name: w.name, size: 36),
                              const SizedBox(width: 10),
                              Text(
                                w.name,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        DataCell(Text(w.skill)),
                        DataCell(Text(w.city)),
                        DataCell(Text(w.rating)),
                        DataCell(Text(w.jobs)),
                        DataCell(
                          w.active
                              ? KhStatusPill.approved('Active')
                              : KhStatusPill.rejected('Suspended'),
                        ),
                        DataCell(Text(w.joined)),
                        const DataCell(
                          Icon(
                            Icons.more_horiz_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class _DemoAccountRow {
  final String name;
  final String skill;
  final String city;
  final String rating;
  final String jobs;
  final bool active;
  final String joined;
  const _DemoAccountRow(
    this.name,
    this.skill,
    this.city,
    this.rating,
    this.jobs,
    this.active,
    this.joined,
  );
}
