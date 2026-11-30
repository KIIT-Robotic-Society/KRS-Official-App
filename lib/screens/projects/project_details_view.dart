import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/project_model.dart';
import '../../models/task_model.dart';
import '../../models/app_user_model.dart';
import '../../services/project_service.dart';
import 'edit_project_screen.dart';

/// Screen 3: Project Details View (Vaishnavi)
///
/// Serves as the origin and return screen for Screen 4 (Edit Project Screen).
/// Tapping the edit action opens Screen 4. When updates are saved in Screen 4,
/// the user is automatically redirected back here with updated state.
class ProjectDetailsView extends StatefulWidget {
  final String projectId;
  final ProjectService? projectService;
  final bool canEdit;

  const ProjectDetailsView({
    super.key,
    required this.projectId,
    this.projectService,
    this.canEdit = true,
  });

  @override
  State<ProjectDetailsView> createState() => _ProjectDetailsViewState();
}

typedef Screen3 = ProjectDetailsView;
typedef ProjectDetailsScreen = ProjectDetailsView;

class _ProjectDetailsViewState extends State<ProjectDetailsView> {
  late final ProjectService _projectService;

  @override
  void initState() {
    super.initState();
    _projectService = widget.projectService ?? ProjectService();
  }

  Future<void> _navigateToEditScreen() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProjectScreen(
          projectId: widget.projectId,
          projectService: _projectService,
        ),
      ),
    );

    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Project updated successfully!',
            style: TextStyle(fontFamily: 'Poppins', color: Colors.white),
          ),
          backgroundColor: const Color(0xFF4CAF50),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ProjectModel>(
      stream: _projectService.watchProject(widget.projectId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF06132A),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFFE5A122)),
            ),
          );
        }

        if (snap.hasError || !snap.hasData) {
          return Scaffold(
            backgroundColor: const Color(0xFF06132A),
            appBar: AppBar(
              backgroundColor: const Color(0xFF0B172E),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFFE5A122)),
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: const Text('Project Details',
                  style: TextStyle(fontFamily: 'Poppins', color: Colors.white)),
            ),
            body: Center(
              child: Text(
                snap.error?.toString() ?? 'Project not found',
                style: TextStyle(fontFamily: 'Poppins', color: Colors.grey[400]),
              ),
            ),
          );
        }

        final project = snap.data!;
        return Scaffold(
          backgroundColor: const Color(0xFF06132A),
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(kToolbarHeight + 10),
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
              child: AppBar(
                backgroundColor: const Color(0xFF0B172E),
                elevation: 2,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFFE5A122)),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      project.name.isEmpty ? 'Project Details' : project.name,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        color: Color(0xFFE5A122),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Text(
                      'SCREEN 3 • PROJECT DETAILS VIEW',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: Colors.white54,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                actions: [
                  if (widget.canEdit)
                    IconButton(
                      icon: const Icon(Icons.edit_rounded, color: Color(0xFFE5A122)),
                      onPressed: _navigateToEditScreen,
                      tooltip: 'Edit Project (Screen 4)',
                    ),
                ],
              ),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF101E36),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFE5A122).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              project.name,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          _buildStatusBadge(project.status),
                        ],
                      ),
                      if (project.description.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          project.description,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            color: Colors.grey[300],
                            height: 1.4,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Divider(color: Color(0xFF233253), height: 1),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                            color: Color(0xFFE5A122),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              project.deadline != null
                                  ? 'Deadline: ${DateFormat('MMM d, yyyy').format(project.deadline!)}'
                                  : 'No deadline set',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                color: project.deadline != null
                                    ? Colors.white
                                    : Colors.grey[500],
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${project.memberIds.length} Members',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              color: Color(0xFFE5A122),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Team Members section
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Team Members',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (widget.canEdit)
                      TextButton.icon(
                        onPressed: _navigateToEditScreen,
                        icon: const Icon(Icons.person_add_rounded, size: 16),
                        label: const Text('Manage'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFE5A122),
                          textStyle: const TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (project.memberIds.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF101E36),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'No members assigned yet.',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: Colors.grey[500],
                        fontSize: 13,
                      ),
                    ),
                  )
                else
                  FutureBuilder<List<AppUserModel>>(
                    future: _projectService.getUsersByIds(project.memberIds),
                    builder: (ctx, memberSnap) {
                      final members = memberSnap.data ?? [];
                      return SizedBox(
                        height: 70,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: members.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (_, i) {
                            final m = members[i];
                            final isLead = m.uid == project.leadId;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF101E36),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isLead
                                      ? const Color(0xFFE5A122)
                                      : const Color(0xFFE5A122).withValues(alpha: 0.2),
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: const Color(0xFFE5A122)
                                        .withValues(alpha: 0.2),
                                    backgroundImage: m.photoUrl != null
                                        ? NetworkImage(m.photoUrl!)
                                        : null,
                                    child: m.photoUrl == null
                                        ? Text(
                                            m.initials,
                                            style: const TextStyle(
                                              color: Color(0xFFE5A122),
                                              fontWeight: FontWeight.bold,
                                              fontSize: 11,
                                            ),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        m.name,
                                        style: const TextStyle(
                                          fontFamily: 'Poppins',
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        isLead ? 'Lead' : 'Member',
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          color: isLead
                                              ? const Color(0xFFE5A122)
                                              : Colors.grey[400],
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 24),

                // Tasks section
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Tasks & Deliverables',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (widget.canEdit)
                      TextButton.icon(
                        onPressed: _navigateToEditScreen,
                        icon: const Icon(Icons.add_task_rounded, size: 16),
                        label: const Text('Edit Tasks'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFE5A122),
                          textStyle: const TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                StreamBuilder<List<TaskModel>>(
                  stream: _projectService.watchTasks(project.id),
                  builder: (ctx, taskSnap) {
                    final tasks = taskSnap.data ?? [];
                    if (tasks.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF101E36),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.checklist_rounded,
                                color: Colors.grey[600], size: 24),
                            const SizedBox(width: 12),
                            Text(
                              'No tasks added yet.',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                color: Colors.grey[400],
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final completedCount = tasks.where((t) => t.isCompleted).length;
                    final progress = tasks.isEmpty ? 0.0 : completedCount / tasks.length;

                    return Column(
                      children: [
                        // Progress bar
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF101E36),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFE5A122).withValues(alpha: 0.2),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Progress ($completedCount/${tasks.length})',
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${(progress * 100).toInt()}%',
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      color: Color(0xFFE5A122),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: progress,
                                backgroundColor: const Color(0xFF06132A),
                                color: const Color(0xFFE5A122),
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Tasks list
                        ...tasks.map((t) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF101E36),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: t.isCompleted
                                      ? const Color(0xFF4CAF50).withValues(alpha: 0.3)
                                      : const Color(0xFFE5A122).withValues(alpha: 0.2),
                                ),
                              ),
                              child: ListTile(
                                leading: Icon(
                                  t.isCompleted
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: t.isCompleted
                                      ? const Color(0xFF4CAF50)
                                      : const Color(0xFFE5A122),
                                ),
                                title: Text(
                                  t.title,
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    color: t.isCompleted
                                        ? Colors.grey[500]
                                        : Colors.white,
                                    decoration: t.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                subtitle: t.deadline != null
                                    ? Text(
                                        'Due ${DateFormat('MMM d').format(t.deadline!)}',
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 11,
                                          color: Colors.grey[400],
                                        ),
                                      )
                                    : null,
                              ),
                            )),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 30),

                // Edit Project Button (Admins/TLs only)
                if (widget.canEdit)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _navigateToEditScreen,
                      icon: const Icon(Icons.edit_note_rounded, size: 20),
                      label: const Text('Edit Project (Screen 4)'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE5A122),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                        textStyle: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(ProjectStatus status) {
    Color color;
    switch (status) {
      case ProjectStatus.active:
        color = const Color(0xFF4CAF50);
        break;
      case ProjectStatus.completed:
        color = const Color(0xFFE5A122);
        break;
      case ProjectStatus.archived:
        color = const Color(0xFFFFA726);
        break;
      case ProjectStatus.terminated:
        color = const Color(0xFFEF5350);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        status.label.toUpperCase(),
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
