import 'package:flutter/material.dart';
import '../../models/project_model.dart';
import '../../models/app_user_model.dart';
import '../../services/project_service.dart';

/// Bottom sheet for searching and adding members to a project.
/// Styled according to the KRS App design system.
class MemberManagementSheet extends StatefulWidget {
  final ProjectModel project;
  final ProjectService projectService;

  const MemberManagementSheet({
    super.key,
    required this.project,
    required this.projectService,
  });

  @override
  State<MemberManagementSheet> createState() => _MemberManagementSheetState();
}

class _MemberManagementSheetState extends State<MemberManagementSheet> {
  final _searchCtrl = TextEditingController();
  List<AppUserModel> _allUsers = [];
  List<AppUserModel> _filtered = [];
  bool _loading = true;
  final Set<String> _adding = {};

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    try {
      final users = await widget.projectService.getAllUsers();
      if (mounted) {
        setState(() {
          _allUsers = users;
          _filtered = _filterList(users, '');
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<AppUserModel> _filterList(List<AppUserModel> list, String q) {
    // Exclude already-added members
    final current = widget.project.memberIds.toSet();
    if (q.trim().isEmpty) {
      return list.where((u) => !current.contains(u.uid)).toList();
    }
    final lower = q.toLowerCase();
    return list.where((u) {
      if (current.contains(u.uid)) return false;
      return u.name.toLowerCase().contains(lower) ||
          u.email.toLowerCase().contains(lower) ||
          (u.rollNumber?.toLowerCase().contains(lower) ?? false);
    }).toList();
  }

  void _onSearch(String q) {
    setState(() => _filtered = _filterList(_allUsers, q));
  }

  Future<void> _addMember(AppUserModel user) async {
    setState(() => _adding.add(user.uid));
    try {
      await widget.projectService.addMember(
        projectId: widget.project.id,
        userId: user.uid,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            '${user.name} added to project',
            style: const TextStyle(fontFamily: 'Poppins', color: Colors.white),
          ),
          backgroundColor: const Color(0xFF4CAF50),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
        // Remove from current list
        setState(() {
          _filtered.removeWhere((u) => u.uid == user.uid);
          _allUsers.removeWhere((u) => u.uid == user.uid);
          _adding.remove(user.uid);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _adding.remove(user.uid));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            'Failed to add member: $e',
            style: const TextStyle(fontFamily: 'Poppins'),
          ),
          backgroundColor: const Color(0xFFEF5350),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF06132A),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            const SizedBox(height: 12),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE5A122).withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5A122).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.person_add_alt_1_rounded,
                      color: Color(0xFFE5A122),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Add Project Member',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: Colors.grey[400]),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Search
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _searchCtrl,
                onChanged: _onSearch,
                autofocus: true,
                style: const TextStyle(fontFamily: 'Poppins', color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search by name, email or roll number...',
                  hintStyle: TextStyle(
                    fontFamily: 'Poppins',
                    color: Colors.grey[500],
                    fontSize: 14,
                  ),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFFE5A122)),
                  filled: true,
                  fillColor: const Color(0xFF101E36),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: const Color(0xFFE5A122).withValues(alpha: 0.3),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: const Color(0xFFE5A122).withValues(alpha: 0.3),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFFE5A122),
                      width: 1.5,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // List
            Flexible(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: Color(0xFFE5A122)),
                    )
                  : _filtered.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.person_search_rounded,
                                size: 48,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _searchCtrl.text.isEmpty
                                    ? 'All registered users are already members of this project'
                                    : 'No available members found.',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  color: Colors.grey[400],
                                  fontSize: 14,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          itemCount: _filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final user = _filtered[i];
                            final isAdding = _adding.contains(user.uid);
                            return Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF101E36),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFE5A122).withValues(alpha: 0.2),
                                ),
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  radius: 20,
                                  backgroundColor: const Color(0xFFE5A122).withValues(alpha: 0.2),
                                  backgroundImage: user.photoUrl != null
                                      ? NetworkImage(user.photoUrl!)
                                      : null,
                                  child: user.photoUrl == null
                                      ? Text(
                                          user.initials,
                                          style: const TextStyle(
                                            color: Color(0xFFE5A122),
                                            fontFamily: 'Poppins',
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                        )
                                      : null,
                                ),
                                title: Text(
                                  user.name,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  user.rollNumber ?? user.email,
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 12,
                                    color: Colors.grey[400],
                                  ),
                                ),
                                trailing: isAdding
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          color: Color(0xFFE5A122),
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : ElevatedButton(
                                        onPressed: () => _addMember(user),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFFE5A122),
                                          foregroundColor: Colors.black,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 6,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          elevation: 1,
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: const Text(
                                          'Add',
                                          style: TextStyle(
                                            fontFamily: 'Poppins',
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
