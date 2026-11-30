import 'package:flutter/material.dart';
import '../../models/project_model.dart';
import '../../services/project_service.dart';
import 'krs_confirm_dialog.dart';

/// Bottom sheet with all status-change actions:
/// Mark Complete, Reopen, Archive, Terminate.
/// Styled according to the KRS App design system.
class ProjectStatusSheet extends StatefulWidget {
  final ProjectModel project;
  final ProjectService projectService;
  final VoidCallback onDone;

  const ProjectStatusSheet({
    super.key,
    required this.project,
    required this.projectService,
    required this.onDone,
  });

  @override
  State<ProjectStatusSheet> createState() => _ProjectStatusSheetState();
}

class _ProjectStatusSheetState extends State<ProjectStatusSheet> {
  bool _loading = false;

  Future<void> _perform(Future<void> Function() action) async {
    setState(() => _loading = true);
    try {
      await action();
      if (mounted) widget.onDone();
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            'Failed: $e',
            style: const TextStyle(fontFamily: 'Poppins'),
          ),
          backgroundColor: const Color(0xFFEF5350),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    }
  }

  // ── Action handlers ────────────────────────────────────────────────────────

  Future<void> _markComplete() async {
    final confirm = await KrsConfirmDialog.show(
      context,
      title: 'Mark as Complete?',
      message:
          'This project will be marked as completed. Members will no longer make modifications unless reopened.',
      confirmLabel: 'Mark Complete',
      icon: Icons.task_alt_rounded,
      iconColor: const Color(0xFF4CAF50),
      isDestructive: false,
    );
    if (confirm != true) return;
    await _perform(() => widget.projectService.markProjectComplete(widget.project.id));
  }

  Future<void> _reopen() async {
    final confirm = await KrsConfirmDialog.show(
      context,
      title: 'Reopen Project?',
      message:
          'The project will be restored back to Active and editing will be fully re-enabled.',
      confirmLabel: 'Reopen',
      icon: Icons.restart_alt_rounded,
      iconColor: const Color(0xFFE5A122),
      isDestructive: false,
    );
    if (confirm != true) return;
    await _perform(() => widget.projectService.reopenProject(widget.project.id));
  }

  Future<void> _archive() async {
    final confirm = await KrsConfirmDialog.show(
      context,
      title: 'Archive Project?',
      message:
          'The project will be archived. It will be hidden from active project lists, but all project data and tasks are safely preserved.',
      confirmLabel: 'Archive',
      icon: Icons.archive_rounded,
      iconColor: const Color(0xFFFFA726),
      isDestructive: false,
    );
    if (confirm != true) return;
    await _perform(() => widget.projectService.archiveProject(widget.project.id));
  }

  Future<void> _terminate() async {
    final confirm = await KrsConfirmDialog.show(
      context,
      title: 'Terminate Project?',
      message:
          'This permanently ends and terminates the project. Project activities will cease. All records remain for society archival.',
      confirmLabel: 'Terminate',
      icon: Icons.cancel_rounded,
      iconColor: const Color(0xFFEF5350),
      isDestructive: true,
    );
    if (confirm != true) return;
    await _perform(() => widget.projectService.terminateProject(widget.project.id));
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final project = widget.project;
    return SafeArea(
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF06132A),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            // Handle
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5A122).withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Title
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5A122).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.settings_rounded,
                    color: Color(0xFFE5A122),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Project Status & Lifecycle',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: Colors.white,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                _StatusChip(status: project.status),
              ],
            ),
            const SizedBox(height: 20),

            if (_loading)
              const Padding(
                padding: EdgeInsets.all(28),
                child: CircularProgressIndicator(color: Color(0xFFE5A122)),
              )
            else ...[
              // ── Mark Complete ──────────────────────────────────────────────
              if (project.status == ProjectStatus.active) ...[
                _ActionTile(
                  icon: Icons.task_alt_rounded,
                  iconColor: const Color(0xFF4CAF50),
                  title: 'Mark as Completed',
                  subtitle: 'Close project successfully — deliverables finished.',
                  onTap: _markComplete,
                ),
                const SizedBox(height: 10),
              ],

              // ── Reopen Project ─────────────────────────────────────────────
              _ActionTile(
                icon: Icons.restart_alt_rounded,
                iconColor: const Color(0xFFE5A122),
                title: 'Reopen Project',
                subtitle: project.status == ProjectStatus.active
                    ? 'Project is currently Active.'
                    : 'Restore to Active to permit additional changes.',
                onTap: project.status == ProjectStatus.active ? null : _reopen,
              ),

              // ── Archive ────────────────────────────────────────────────────
              if (project.status == ProjectStatus.active ||
                  project.status == ProjectStatus.completed) ...[
                const SizedBox(height: 10),
                _ActionTile(
                  icon: Icons.archive_rounded,
                  iconColor: const Color(0xFFFFA726),
                  title: 'Archive Project',
                  subtitle: 'Hide from active lists. Data is securely preserved.',
                  onTap: _archive,
                ),
              ],

              // ── Terminate ──────────────────────────────────────────────────
              if (project.status != ProjectStatus.terminated) ...[
                const SizedBox(height: 10),
                _ActionTile(
                  icon: Icons.cancel_rounded,
                  iconColor: const Color(0xFFEF5350),
                  title: 'Terminate Project',
                  subtitle: 'Permanently stop project. Preserves historical record.',
                  onTap: _terminate,
                  isDestructive: true,
                ),
              ],

              // ── Terminated state ───────────────────────────────────────────
              if (project.status == ProjectStatus.terminated) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF5350).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFEF5350).withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFFEF5350),
                        size: 22,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'This project has been terminated. Modifications and tasks are permanently disabled.',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            color: Color(0xFFEF5350),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool isDestructive;

  const _ActionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1.0 : 0.55,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF101E36),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: iconColor.withValues(alpha: isDestructive ? 0.35 : 0.25),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        color: isDestructive ? const Color(0xFFEF5350) : Colors.white,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                enabled ? Icons.arrow_forward_ios_rounded : Icons.check_circle_outline_rounded,
                color: iconColor.withValues(alpha: 0.7),
                size: enabled ? 14 : 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final ProjectStatus status;
  const _StatusChip({required this.status});

  Color get _color {
    switch (status) {
      case ProjectStatus.active:
        return const Color(0xFF4CAF50);
      case ProjectStatus.completed:
        return const Color(0xFFE5A122);
      case ProjectStatus.archived:
        return const Color(0xFFFFA726);
      case ProjectStatus.terminated:
        return const Color(0xFFEF5350);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _color.withValues(alpha: 0.4)),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: _color,
        ),
      ),
    );
  }
}
