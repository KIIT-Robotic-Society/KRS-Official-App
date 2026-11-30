import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import '../../models/project_model.dart';
import '../../models/task_model.dart';
import '../../models/app_user_model.dart';
import '../../services/project_service.dart';
import '../../widgets/projects/member_management_sheet.dart';
import '../../widgets/projects/task_management_sheet.dart';
import '../../widgets/projects/project_status_sheet.dart';
import '../../widgets/projects/krs_confirm_dialog.dart';

/// Screen 4: Edit Project Screen
///
/// Features:
/// • Edit Project Screen UI (continuation of the whole KRS App UI design system).
/// • Controls to Add/Remove Members and Add/Remove Tasks.
/// • Deadline update fields with calendar picker and countdown badge.
/// • Prominent options to Mark Project as Completed, Archive, or Terminate.
/// • Navigation & Logic: Saving updates redirects the user back to the Project Details View (Vaishnavi).
///
/// Usage from Project Details View (Screen 3):
/// ```dart
/// final updated = await Navigator.push<bool>(
///   context,
///   MaterialPageRoute(
///     builder: (_) => EditProjectScreen(projectId: project.id),
///   ),
/// );
/// if (updated == true) {
///   // Refreshes Project Details View
/// }
/// ```
class EditProjectScreen extends StatefulWidget {
  final String projectId;
  final VoidCallback? onProjectUpdated;
  final ProjectService? projectService;

  const EditProjectScreen({
    super.key,
    required this.projectId,
    this.onProjectUpdated,
    this.projectService,
  });

  @override
  State<EditProjectScreen> createState() => _EditProjectScreenState();
}

// Aliases for screen numbering
typedef Screen4 = EditProjectScreen;
typedef EditProjectScreen4 = EditProjectScreen;

class _EditProjectScreenState extends State<EditProjectScreen> {
  late final ProjectService _projectService;

  @override
  void initState() {
    super.initState();
    _projectService = widget.projectService ?? ProjectService();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ProjectModel>(
      stream: _projectService.watchProject(widget.projectId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const _LoadingScaffold();
        }
        if (snap.hasError || !snap.hasData) {
          return _ErrorScaffold(message: snap.error?.toString());
        }
        final project = snap.data!;
        return _ProjectEditView(
          project: project,
          projectService: _projectService,
          onProjectUpdated: widget.onProjectUpdated,
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Main Edit View (Screen 4)
// ─────────────────────────────────────────────────────────────────────────────

class _ProjectEditView extends StatefulWidget {
  final ProjectModel project;
  final ProjectService projectService;
  final VoidCallback? onProjectUpdated;

  const _ProjectEditView({
    required this.project,
    required this.projectService,
    this.onProjectUpdated,
  });

  @override
  State<_ProjectEditView> createState() => _ProjectEditViewState();
}

class _ProjectEditViewState extends State<_ProjectEditView>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _descCtrl;
  bool _isSaving = false;
  DateTime? _selectedDeadline;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _nameCtrl = TextEditingController(text: widget.project.name);
    _descCtrl = TextEditingController(text: widget.project.description);
    _selectedDeadline = widget.project.deadline;
  }

  @override
  void didUpdateWidget(_ProjectEditView old) {
    super.didUpdateWidget(old);
    if (old.project.deadline != widget.project.deadline && !_isSaving) {
      setState(() => _selectedDeadline = widget.project.deadline);
    }
  }

  @override
  void dispose() {
    _tab.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  // ── Navigation & Saving Logic ──────────────────────────────────────────────

  /// Saves project info and deadline, then redirects back to Project Details View.
  Future<void> _saveUpdatesAndRedirect() async {
    if (!widget.project.isEditable) {
      Fluttertoast.showToast(
        msg: 'Project is ${widget.project.status.label.toLowerCase()}. Editing is disabled.',
        backgroundColor: Colors.orange,
        toastLength: Toast.LENGTH_SHORT,
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      _tab.animateTo(0); // Switch to Details tab to fix validation errors
      return;
    }

    setState(() => _isSaving = true);
    try {
      // 1. Update project basic info
      await widget.projectService.updateProjectInfo(
        projectId: widget.project.id,
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
      );

      // 2. Update deadline if changed
      if (_selectedDeadline != widget.project.deadline) {
        await widget.projectService.updateDeadline(
          projectId: widget.project.id,
          deadline: _selectedDeadline,
        );
      }

      if (mounted) {
        Fluttertoast.showToast(
          msg: "Project updates saved successfully!",
          backgroundColor: const Color(0xFF4CAF50),
          toastLength: Toast.LENGTH_LONG,
        );

        widget.onProjectUpdated?.call();

        // 3. Navigation: Redirect the user back to the Project Details View (Vaishnavi)
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        Fluttertoast.showToast(
          msg: "Failed to save updates: $e",
          backgroundColor: Colors.red,
          toastLength: Toast.LENGTH_LONG,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ── Deadline Helpers ───────────────────────────────────────────────────────

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDeadline ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 730)),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFE5A122),
            onPrimary: Colors.black,
            surface: Color(0xFF06132A),
            onSurface: Colors.white,
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFE5A122)),
          ),
        ),
        child: child!,
      ),
    );

    if (picked == null) return;
    setState(() => _selectedDeadline = picked);

    // Save immediate feedback or with overall save
    try {
      await widget.projectService.updateDeadline(
        projectId: widget.project.id,
        deadline: picked,
      );
      if (mounted) {
        Fluttertoast.showToast(
          msg: "Deadline updated",
          backgroundColor: const Color(0xFFE5A122),
          textColor: Colors.black,
          toastLength: Toast.LENGTH_SHORT,
        );
      }
    } catch (e) {
      if (mounted) {
        Fluttertoast.showToast(
          msg: "Failed to update deadline: $e",
          backgroundColor: Colors.red,
          toastLength: Toast.LENGTH_SHORT,
        );
      }
    }
  }

  Future<void> _clearDeadline() async {
    final confirm = await KrsConfirmDialog.show(
      context,
      title: 'Remove deadline?',
      message: 'The project deadline will be cleared.',
      confirmLabel: 'Remove',
      isDestructive: false,
    );
    if (confirm != true) return;

    try {
      await widget.projectService.updateDeadline(
        projectId: widget.project.id,
        deadline: null,
      );
      if (mounted) {
        setState(() => _selectedDeadline = null);
        Fluttertoast.showToast(
          msg: "Deadline removed",
          backgroundColor: const Color(0xFFE5A122),
          textColor: Colors.black,
          toastLength: Toast.LENGTH_SHORT,
        );
      }
    } catch (e) {
      if (mounted) {
        Fluttertoast.showToast(
          msg: "Failed: $e",
          backgroundColor: Colors.red,
          toastLength: Toast.LENGTH_SHORT,
        );
      }
    }
  }

  // ── Lifecycle Action Handlers ──────────────────────────────────────────────

  Future<void> _handleMarkComplete() async {
    final confirm = await KrsConfirmDialog.show(
      context,
      title: 'Mark as Complete?',
      message:
          'This project will be marked as complete. Members will no longer make changes unless reopened.',
      confirmLabel: 'Mark Complete',
      icon: Icons.task_alt_rounded,
      iconColor: const Color(0xFF4CAF50),
      isDestructive: false,
    );
    if (confirm != true) return;

    try {
      await widget.projectService.markProjectComplete(widget.project.id);
      if (mounted) {
        Fluttertoast.showToast(
          msg: 'Project marked as Completed!',
          backgroundColor: const Color(0xFF4CAF50),
          toastLength: Toast.LENGTH_LONG,
        );
        widget.onProjectUpdated?.call();
      }
    } catch (e) {
      if (mounted) {
        Fluttertoast.showToast(
          msg: 'Error: $e',
          backgroundColor: Colors.red,
          toastLength: Toast.LENGTH_LONG,
        );
      }
    }
  }

  Future<void> _handleArchive() async {
    final confirm = await KrsConfirmDialog.show(
      context,
      title: 'Archive Project?',
      message:
          'The project will be archived and hidden from active lists. All data and tasks are safely preserved.',
      confirmLabel: 'Archive',
      icon: Icons.archive_rounded,
      iconColor: const Color(0xFFFFA726),
      isDestructive: false,
    );
    if (confirm != true) return;

    try {
      await widget.projectService.archiveProject(widget.project.id);
      if (mounted) {
        Fluttertoast.showToast(
          msg: 'Project archived!',
          backgroundColor: const Color(0xFFFFA726),
          toastLength: Toast.LENGTH_LONG,
        );
        widget.onProjectUpdated?.call();
      }
    } catch (e) {
      if (mounted) {
        Fluttertoast.showToast(
          msg: 'Error: $e',
          backgroundColor: Colors.red,
          toastLength: Toast.LENGTH_LONG,
        );
      }
    }
  }

  Future<void> _handleTerminate() async {
    final confirm = await KrsConfirmDialog.show(
      context,
      title: 'Terminate Project?',
      message:
          'This permanently ends and terminates the project. Activities will cease. Historical records are preserved.',
      confirmLabel: 'Terminate',
      icon: Icons.cancel_rounded,
      iconColor: const Color(0xFFEF5350),
      isDestructive: true,
    );
    if (confirm != true) return;

    try {
      await widget.projectService.terminateProject(widget.project.id);
      if (mounted) {
        Fluttertoast.showToast(
          msg: 'Project terminated.',
          backgroundColor: const Color(0xFFEF5350),
          toastLength: Toast.LENGTH_LONG,
        );
        widget.onProjectUpdated?.call();
      }
    } catch (e) {
      if (mounted) {
        Fluttertoast.showToast(
          msg: 'Error: $e',
          backgroundColor: Colors.red,
          toastLength: Toast.LENGTH_LONG,
        );
      }
    }
  }

  Future<void> _handleReopen() async {
    final confirm = await KrsConfirmDialog.show(
      context,
      title: 'Reopen Project?',
      message: 'Restore project to Active status to allow editing and task updates.',
      confirmLabel: 'Reopen',
      icon: Icons.restart_alt_rounded,
      iconColor: const Color(0xFFE5A122),
      isDestructive: false,
    );
    if (confirm != true) return;

    try {
      await widget.projectService.reopenProject(widget.project.id);
      if (mounted) {
        Fluttertoast.showToast(
          msg: 'Project reopened and set to Active!',
          backgroundColor: const Color(0xFFE5A122),
          textColor: Colors.black,
          toastLength: Toast.LENGTH_LONG,
        );
        widget.onProjectUpdated?.call();
      }
    } catch (e) {
      if (mounted) {
        Fluttertoast.showToast(
          msg: 'Error: $e',
          backgroundColor: Colors.red,
          toastLength: Toast.LENGTH_LONG,
        );
      }
    }
  }

  void _showStatusBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ProjectStatusSheet(
        project: widget.project,
        projectService: widget.projectService,
        onDone: () {
          Navigator.of(context).pop(); // dismiss sheet
          widget.onProjectUpdated?.call();
        },
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final project = widget.project;
    final canEdit = project.isEditable;
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;

    return Scaffold(
      backgroundColor: const Color(0xFF06132A),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight + 52),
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
              onPressed: () => Navigator.of(context).pop(false),
              tooltip: 'Back to Project Details',
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'EDIT PROJECT',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          color: const Color(0xFFE5A122),
                          fontSize: isTablet ? 21 : 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _StatusChip(status: project.status),
                  ],
                ),
                Text(
                  'SCREEN 4 • PROJECT MANAGEMENT',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    color: Colors.grey[400],
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            actions: [
              // Quick Save & Return Button in AppBar
              if (canEdit)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveUpdatesAndRedirect,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              color: Colors.black,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.save_rounded, size: 15, color: Colors.black),
                    label: const Text('Save & Return'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE5A122),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                      textStyle: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              // More Actions
              IconButton(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onPressed: _showStatusBottomSheet,
                tooltip: 'Lifecycle Options',
              ),
            ],
            bottom: TabBar(
              controller: _tab,
              labelStyle: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              unselectedLabelStyle: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
              ),
              labelColor: const Color(0xFFE5A122),
              unselectedLabelColor: Colors.grey[400],
              indicatorColor: const Color(0xFFE5A122),
              indicatorWeight: 3,
              tabs: const [
                Tab(text: 'Details'),
                Tab(text: 'Team'),
                Tab(text: 'Tasks'),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          // Tab 1: Details & Lifecycle Actions
          _DetailsTab(
            project: project,
            formKey: _formKey,
            nameCtrl: _nameCtrl,
            descCtrl: _descCtrl,
            selectedDeadline: _selectedDeadline,
            isSaving: _isSaving,
            canEdit: canEdit,
            onSaveUpdates: _saveUpdatesAndRedirect,
            onPickDeadline: _pickDeadline,
            onClearDeadline: _clearDeadline,
            onMarkComplete: _handleMarkComplete,
            onArchive: _handleArchive,
            onTerminate: _handleTerminate,
            onReopen: _handleReopen,
          ),
          // Tab 2: Members
          _MembersTab(
            project: project,
            projectService: widget.projectService,
            canEdit: canEdit,
          ),
          // Tab 3: Tasks
          _TasksTab(
            project: project,
            projectService: widget.projectService,
            canEdit: canEdit,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 1: Details, Deadline & Project Status Lifecycle
// ─────────────────────────────────────────────────────────────────────────────

class _DetailsTab extends StatelessWidget {
  final ProjectModel project;
  final GlobalKey<FormState> formKey;
  final TextEditingController nameCtrl;
  final TextEditingController descCtrl;
  final DateTime? selectedDeadline;
  final bool isSaving;
  final bool canEdit;
  final VoidCallback onSaveUpdates;
  final VoidCallback onPickDeadline;
  final VoidCallback onClearDeadline;
  final VoidCallback onMarkComplete;
  final VoidCallback onArchive;
  final VoidCallback onTerminate;
  final VoidCallback onReopen;

  const _DetailsTab({
    required this.project,
    required this.formKey,
    required this.nameCtrl,
    required this.descCtrl,
    required this.selectedDeadline,
    required this.isSaving,
    required this.canEdit,
    required this.onSaveUpdates,
    required this.onPickDeadline,
    required this.onClearDeadline,
    required this.onMarkComplete,
    required this.onArchive,
    required this.onTerminate,
    required this.onReopen,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!canEdit) _ReadOnlyBanner(status: project.status),

          // ── Section: Project Information ───────────────────────────────────
          _SectionHeader(title: 'Project Information', icon: Icons.edit_note_rounded),
          const SizedBox(height: 12),
          Form(
            key: formKey,
            child: Column(
              children: [
                _KrsTextField(
                  controller: nameCtrl,
                  label: 'Project Title *',
                  hint: 'Enter project title',
                  enabled: canEdit,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Project title is required' : null,
                ),
                const SizedBox(height: 14),
                _KrsTextField(
                  controller: descCtrl,
                  label: 'Description',
                  hint: 'Describe the project objectives and roadmap...',
                  maxLines: 4,
                  enabled: canEdit,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Section: Deadline Update Fields ────────────────────────────────
          _SectionHeader(title: 'Target Deadline', icon: Icons.calendar_today_rounded),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF101E36),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFE5A122).withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5A122).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        selectedDeadline != null
                            ? Icons.event_available_rounded
                            : Icons.event_busy_rounded,
                        color: const Color(0xFFE5A122),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedDeadline != null
                                ? DateFormat('MMMM d, yyyy').format(selectedDeadline!)
                                : 'No deadline scheduled',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: selectedDeadline != null
                                  ? Colors.white
                                  : Colors.grey[500],
                            ),
                          ),
                          if (selectedDeadline != null) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _deadlineColor(selectedDeadline!)
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: _deadlineColor(selectedDeadline!)
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: Text(
                                _deadlineLabel(selectedDeadline!),
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _deadlineColor(selectedDeadline!),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (canEdit)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (selectedDeadline != null)
                            IconButton(
                              icon: Icon(Icons.clear, color: Colors.grey[400], size: 20),
                              onPressed: onClearDeadline,
                              tooltip: 'Clear Deadline',
                            ),
                          ElevatedButton.icon(
                            onPressed: onPickDeadline,
                            icon: const Icon(Icons.edit_calendar_rounded, size: 16),
                            label: Text(selectedDeadline == null ? 'Set' : 'Change'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE5A122),
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 1,
                              textStyle: const TextStyle(
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),

          // ── Section: Options to Mark Completed, Archive, or Terminate ──────
          _SectionHeader(title: 'Project Status & Lifecycle', icon: Icons.tune_rounded),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF101E36),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFE5A122).withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Current State:',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                    _StatusChip(status: project.status),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(color: Color(0xFF233253), height: 1),
                const SizedBox(height: 14),

                // Mark as Completed option
                if (project.status == ProjectStatus.active)
                  _LifecycleActionCard(
                    title: 'Mark as Completed',
                    description: 'Finish project deliverables and mark all objectives as met.',
                    icon: Icons.task_alt_rounded,
                    accentColor: const Color(0xFF4CAF50),
                    onTap: onMarkComplete,
                  ),

                // Reopen option
                if (project.status == ProjectStatus.completed ||
                    project.status == ProjectStatus.archived)
                  _LifecycleActionCard(
                    title: 'Reopen Project',
                    description: 'Set project back to Active status to allow further editing.',
                    icon: Icons.restart_alt_rounded,
                    accentColor: const Color(0xFFE5A122),
                    onTap: onReopen,
                  ),

                // Archive option
                if (project.status == ProjectStatus.active ||
                    project.status == ProjectStatus.completed) ...[
                  const SizedBox(height: 10),
                  _LifecycleActionCard(
                    title: 'Archive Project',
                    description: 'Hide project from active boards while keeping historical data intact.',
                    icon: Icons.archive_rounded,
                    accentColor: const Color(0xFFFFA726),
                    onTap: onArchive,
                  ),
                ],

                // Terminate option
                if (project.status != ProjectStatus.terminated) ...[
                  const SizedBox(height: 10),
                  _LifecycleActionCard(
                    title: 'Terminate Project',
                    description: 'Permanently close project. Cannot be reversed.',
                    icon: Icons.cancel_rounded,
                    accentColor: const Color(0xFFEF5350),
                    isDestructive: true,
                    onTap: onTerminate,
                  ),
                ],

                if (project.status == ProjectStatus.terminated)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF5350).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFEF5350).withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.lock_rounded, color: Color(0xFFEF5350), size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'This project has been terminated and is permanently closed.',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              color: Color(0xFFEF5350),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // ── Primary Save Updates Button ────────────────────────────────────
          if (canEdit)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isSaving ? null : onSaveUpdates,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE5A122),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 3,
                ),
                child: isSaving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.save_rounded, size: 20, color: Colors.black),
                          SizedBox(width: 8),
                          Text(
                            'Save Project Updates',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          const SizedBox(height: 36),
        ],
      ),
    );
  }

  String _deadlineLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final days = target.difference(today).inDays;
    if (days < 0) return 'Overdue by ${-days} ${days == -1 ? 'day' : 'days'}';
    if (days == 0) return 'Due today';
    if (days == 1) return '1 day left';
    return '$days days left';
  }

  Color _deadlineColor(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final days = target.difference(today).inDays;
    if (days < 0) return const Color(0xFFEF5350);
    if (days <= 3) return const Color(0xFFFFA726);
    return const Color(0xFF4CAF50);
  }
}

// ── Lifecycle Action Card ────────────────────────────────────────────────────

class _LifecycleActionCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;
  final bool isDestructive;

  const _LifecycleActionCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF06132A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: accentColor.withValues(alpha: isDestructive ? 0.35 : 0.25),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: accentColor, size: 20),
            ),
            const SizedBox(width: 12),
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
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: Colors.grey[400],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: accentColor.withValues(alpha: 0.8),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 2: Members (Add/Remove Controls)
// ─────────────────────────────────────────────────────────────────────────────

class _MembersTab extends StatelessWidget {
  final ProjectModel project;
  final ProjectService projectService;
  final bool canEdit;

  const _MembersTab({
    required this.project,
    required this.projectService,
    required this.canEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (!canEdit)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: _ReadOnlyBanner(status: project.status),
          ),
        if (canEdit)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openAddMemberSheet(context),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text('Add Member'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE5A122),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  textStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          child: project.memberIds.isEmpty
              ? _EmptyState(
                  icon: Icons.group_off_rounded,
                  message: 'No project members yet',
                  sub: canEdit ? 'Tap "Add Member" to assign contributors' : null,
                )
              : FutureBuilder<List<AppUserModel>>(
                  future: projectService.getUsersByIds(project.memberIds),
                  builder: (ctx, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Color(0xFFE5A122)),
                      );
                    }
                    final members = snap.data ?? [];
                    return ListView.separated(
                      padding: const EdgeInsets.all(18),
                      itemCount: members.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (ctx, i) {
                        final m = members[i];
                        final isLead = m.uid == project.leadId;
                        return _MemberTile(
                          member: m,
                          isLead: isLead,
                          canRemove: canEdit && !isLead,
                          onRemove: () => _confirmRemoveMember(context, m),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _openAddMemberSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MemberManagementSheet(
        project: project,
        projectService: projectService,
      ),
    );
  }

  Future<void> _confirmRemoveMember(
    BuildContext context,
    AppUserModel member,
  ) async {
    final confirm = await KrsConfirmDialog.show(
      context,
      title: 'Remove Member?',
      message: '${member.name} will be removed from this project.',
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (confirm != true) return;

    try {
      await projectService.removeMember(
        projectId: project.id,
        userId: member.uid,
      );
      if (context.mounted) {
        Fluttertoast.showToast(
          msg: '${member.name} removed from project',
          backgroundColor: const Color(0xFFE5A122),
          textColor: Colors.black,
        );
      }
    } catch (e) {
      if (context.mounted) {
        Fluttertoast.showToast(
          msg: 'Failed to remove: $e',
          backgroundColor: Colors.red,
        );
      }
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 3: Tasks (Add/Remove/Edit/Toggle Controls)
// ─────────────────────────────────────────────────────────────────────────────

class _TasksTab extends StatelessWidget {
  final ProjectModel project;
  final ProjectService projectService;
  final bool canEdit;

  const _TasksTab({
    required this.project,
    required this.projectService,
    required this.canEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (!canEdit)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: _ReadOnlyBanner(status: project.status),
          ),
        if (canEdit)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openAddTaskSheet(context),
                icon: const Icon(Icons.add_task_rounded, size: 18),
                label: const Text('Add Task'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE5A122),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  textStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          child: FutureBuilder<List<AppUserModel>>(
            future: projectService.getUsersByIds(project.memberIds),
            builder: (ctx, userSnap) {
              final userMap = {
                for (final u in (userSnap.data ?? const <AppUserModel>[])) u.uid: u.name,
              };
              return StreamBuilder<List<TaskModel>>(
                stream: projectService.watchTasks(project.id),
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: Color(0xFFE5A122)),
                    );
                  }
                  final tasks = snap.data ?? [];
                  if (tasks.isEmpty) {
                    return _EmptyState(
                      icon: Icons.checklist_rounded,
                      message: 'No tasks scheduled yet',
                      sub: canEdit ? 'Tap "Add Task" to create deliverable items' : null,
                    );
                  }

                  final pending = tasks.where((t) => !t.isCompleted).toList();
                  final done = tasks.where((t) => t.isCompleted).toList();

                  return ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      if (pending.isNotEmpty) ...[
                        _SectionHeader(
                          title: 'Pending Tasks (${pending.length})',
                          icon: Icons.pending_actions_rounded,
                        ),
                        const SizedBox(height: 10),
                        ...pending.map((t) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _TaskTile(
                                task: t,
                                canEdit: canEdit,
                                projectId: project.id,
                                projectService: projectService,
                                memberIds: project.memberIds,
                                assigneeName: t.assignedTo != null ? userMap[t.assignedTo] : null,
                              ),
                            )),
                        const SizedBox(height: 14),
                      ],
                      if (done.isNotEmpty) ...[
                        _SectionHeader(
                          title: 'Completed Tasks (${done.length})',
                          icon: Icons.task_alt_rounded,
                        ),
                        const SizedBox(height: 10),
                        ...done.map((t) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _TaskTile(
                                task: t,
                                canEdit: canEdit,
                                projectId: project.id,
                                projectService: projectService,
                                memberIds: project.memberIds,
                                assigneeName: t.assignedTo != null ? userMap[t.assignedTo] : null,
                              ),
                            )),
                      ],
                      const SizedBox(height: 36),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _openAddTaskSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskManagementSheet(
        projectId: project.id,
        projectService: projectService,
        memberIds: project.memberIds,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Member Tile
// ─────────────────────────────────────────────────────────────────────────────

class _MemberTile extends StatelessWidget {
  final AppUserModel member;
  final bool isLead;
  final bool canRemove;
  final VoidCallback onRemove;

  const _MemberTile({
    required this.member,
    required this.isLead,
    required this.canRemove,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF101E36),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLead
              ? const Color(0xFFE5A122).withValues(alpha: 0.5)
              : const Color(0xFFE5A122).withValues(alpha: 0.2),
          width: isLead ? 1.5 : 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: const Color(0xFFE5A122).withValues(alpha: 0.2),
          backgroundImage: member.photoUrl != null ? NetworkImage(member.photoUrl!) : null,
          child: member.photoUrl == null
              ? Text(
                  member.initials,
                  style: const TextStyle(
                    color: Color(0xFFE5A122),
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                  ),
                )
              : null,
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                member.name,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isLead) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5A122).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFE5A122)),
                ),
                child: const Text(
                  'Project Lead',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFE5A122),
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          member.rollNumber ?? member.email,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            color: Colors.grey[400],
          ),
          overflow: TextOverflow.ellipsis,
        ),
        trailing: canRemove
            ? IconButton(
                icon: const Icon(
                  Icons.remove_circle_outline_rounded,
                  color: Color(0xFFEF5350),
                ),
                onPressed: onRemove,
                tooltip: 'Remove member',
              )
            : null,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Task Tile (with Toggle & Delete)
// ─────────────────────────────────────────────────────────────────────────────

class _TaskTile extends StatelessWidget {
  final TaskModel task;
  final bool canEdit;
  final String projectId;
  final ProjectService projectService;
  final List<String> memberIds;
  final String? assigneeName;

  const _TaskTile({
    required this.task,
    required this.canEdit,
    required this.projectId,
    required this.projectService,
    required this.memberIds,
    this.assigneeName,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF101E36),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: task.isCompleted
              ? const Color(0xFF4CAF50).withValues(alpha: 0.4)
              : const Color(0xFFE5A122).withValues(alpha: 0.2),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: GestureDetector(
          onTap: canEdit
              ? () => projectService.toggleTaskComplete(projectId: projectId, task: task)
              : null,
          child: Icon(
            task.isCompleted
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: task.isCompleted
                ? const Color(0xFF4CAF50)
                : const Color(0xFFE5A122),
            size: 26,
          ),
        ),
        title: Text(
          task.title,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            color: task.isCompleted ? Colors.grey[500] : Colors.white,
            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (task.description.isNotEmpty)
              Text(
                task.description,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: Colors.grey[400],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (assigneeName != null || task.deadline != null) ...[
              const SizedBox(height: 4),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (assigneeName != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 13,
                          color: const Color(0xFFE5A122).withValues(alpha: 0.9),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          assigneeName!,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            color: Colors.grey[300],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  if (task.deadline != null)
                    Text(
                      'Due ${DateFormat('MMM d, yyyy').format(task.deadline!)}',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: _deadlineColor(task.deadline!),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
        trailing: canEdit
            ? PopupMenuButton<String>(
                color: const Color(0xFF0B172E),
                icon: Icon(Icons.more_vert, color: Colors.grey[400], size: 20),
                onSelected: (action) => _onMenuAction(context, action),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(children: [
                      Icon(Icons.edit_rounded, color: Color(0xFFE5A122), size: 18),
                      SizedBox(width: 10),
                      Text('Edit Task',
                          style: TextStyle(fontFamily: 'Poppins', color: Colors.white)),
                    ]),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(children: [
                      Icon(Icons.delete_outline_rounded, color: Color(0xFFEF5350), size: 18),
                      SizedBox(width: 10),
                      Text('Delete Task',
                          style: TextStyle(
                              fontFamily: 'Poppins', color: Color(0xFFEF5350))),
                    ]),
                  ),
                ],
              )
            : null,
      ),
    );
  }

  Color _deadlineColor(DateTime d) {
    final diff = d.difference(DateTime.now());
    if (diff.isNegative) return const Color(0xFFEF5350);
    if (diff.inDays <= 3) return const Color(0xFFFFA726);
    return Colors.grey[400]!;
  }

  void _onMenuAction(BuildContext context, String action) {
    if (action == 'edit') {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => TaskManagementSheet(
          projectId: projectId,
          projectService: projectService,
          existingTask: task,
          memberIds: memberIds,
        ),
      );
    } else if (action == 'delete') {
      KrsConfirmDialog.show(
        context,
        title: 'Delete Task?',
        message: '"${task.title}" will be permanently removed.',
        confirmLabel: 'Delete',
        isDestructive: true,
      ).then((confirmed) {
        if (confirmed == true) {
          projectService.removeTask(projectId: projectId, taskId: task.id);
          Fluttertoast.showToast(
            msg: 'Task deleted',
            backgroundColor: const Color(0xFFEF5350),
          );
        }
      });
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared UI Components
// ─────────────────────────────────────────────────────────────────────────────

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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _color.withValues(alpha: 0.5)),
      ),
      child: Text(
        status.label.toUpperCase(),
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: _color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFFE5A122).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, color: const Color(0xFFE5A122), size: 16),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            color: Colors.white,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}

class _KrsTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final int maxLines;
  final bool enabled;
  final String? Function(String?)? validator;

  const _KrsTextField({
    required this.controller,
    required this.label,
    this.hint,
    this.maxLines = 1,
    this.enabled = true,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      enabled: enabled,
      validator: validator,
      style: const TextStyle(fontFamily: 'Poppins', color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(
          fontFamily: 'Poppins',
          color: Color(0xFFE5A122),
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(
          fontFamily: 'Poppins',
          color: Colors.grey[500],
          fontSize: 13,
        ),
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
          borderSide: const BorderSide(color: Color(0xFFE5A122), width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[800]!),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? sub;
  const _EmptyState({required this.icon, required this.message, this.sub});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Colors.grey[700]),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
              ),
              textAlign: TextAlign.center,
            ),
            if (sub != null) ...[
              const SizedBox(height: 6),
              Text(
                sub!,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: Colors.grey[400],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReadOnlyBanner extends StatelessWidget {
  final ProjectStatus status;
  const _ReadOnlyBanner({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFA726).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFFFA726).withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline_rounded, color: Color(0xFFFFA726), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'This project is ${status.label.toLowerCase()}. Direct editing is restricted.',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFFFFA726),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingScaffold extends StatelessWidget {
  const _LoadingScaffold();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF06132A),
      body: Center(
        child: CircularProgressIndicator(color: Color(0xFFE5A122)),
      ),
    );
  }
}

class _ErrorScaffold extends StatelessWidget {
  final String? message;
  const _ErrorScaffold({this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06132A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B172E),
        foregroundColor: Colors.white,
        title: const Text('Error', style: TextStyle(fontFamily: 'Poppins')),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message ?? 'Failed to load project',
            style: TextStyle(fontFamily: 'Poppins', color: Colors.grey[400]),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
