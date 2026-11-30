import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/task_model.dart';
import '../../models/app_user_model.dart';
import '../../services/project_service.dart';

/// Bottom sheet for adding a new task OR editing an existing one.
/// Styled according to the KRS App design system.
class TaskManagementSheet extends StatefulWidget {
  final String projectId;
  final ProjectService projectService;
  final TaskModel? existingTask;
  final List<String> memberIds;

  const TaskManagementSheet({
    super.key,
    required this.projectId,
    required this.projectService,
    this.existingTask,
    required this.memberIds,
  });

  @override
  State<TaskManagementSheet> createState() => _TaskManagementSheetState();
}

class _TaskManagementSheetState extends State<TaskManagementSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  DateTime? _deadline;
  String? _assignedTo;
  bool _saving = false;

  List<AppUserModel> _members = [];
  bool _loadingMembers = true;

  bool get _isEdit => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final t = widget.existingTask;
    _titleCtrl = TextEditingController(text: t?.title ?? '');
    _descCtrl = TextEditingController(text: t?.description ?? '');
    _deadline = t?.deadline;
    _assignedTo = t?.assignedTo;
    _loadMembers();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    try {
      final members = await widget.projectService.getUsersByIds(widget.memberIds);
      if (mounted) {
        setState(() {
          _members = members;
          if (_assignedTo != null &&
              !members.any((m) => m.uid == _assignedTo)) {
            _assignedTo = null;
          }
          _loadingMembers = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingMembers = false);
    }
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? now,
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
    if (picked != null) setState(() => _deadline = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (_isEdit) {
        final updated = widget.existingTask!.copyWith(
          title: _titleCtrl.text,
          description: _descCtrl.text,
          assignedTo: _assignedTo,
          clearAssignee: _assignedTo == null,
          deadline: _deadline,
          clearDeadline: _deadline == null,
        );
        await widget.projectService.updateTask(
          projectId: widget.projectId,
          task: updated,
        );
      } else {
        await widget.projectService.addTask(
          projectId: widget.projectId,
          title: _titleCtrl.text,
          description: _descCtrl.text,
          assignedTo: _assignedTo,
          deadline: _deadline,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed: $e', style: const TextStyle(fontFamily: 'Poppins')),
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
        decoration: const BoxDecoration(
          color: Color(0xFF06132A),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle
                const SizedBox(height: 12),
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
                const SizedBox(height: 16),
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5A122).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        _isEdit ? Icons.edit_note_rounded : Icons.add_task_rounded,
                        color: const Color(0xFFE5A122),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _isEdit ? 'Edit Task' : 'Create New Task',
                        style: const TextStyle(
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
                const SizedBox(height: 20),

                // Title
                _label('Task Title *'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _titleCtrl,
                  autofocus: !_isEdit,
                  style: const TextStyle(fontFamily: 'Poppins', color: Colors.white),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty)
                          ? 'Task title cannot be empty'
                          : null,
                  decoration: _inputDeco(
                    'e.g. Design hardware schematic',
                    label: 'Task Title',
                  ),
                ),
                const SizedBox(height: 14),

                // Description
                _label('Description'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 3,
                  style: const TextStyle(fontFamily: 'Poppins', color: Colors.white),
                  decoration: _inputDeco('Optional task notes or instructions...'),
                ),
                const SizedBox(height: 14),

                // Deadline
                _label('Due Date (Deadline)'),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: _pickDeadline,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF101E36),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFE5A122).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _deadline != null
                              ? Icons.event_available_rounded
                              : Icons.calendar_today_rounded,
                          color: const Color(0xFFE5A122),
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _deadline != null
                                ? DateFormat('MMMM d, yyyy').format(_deadline!)
                                : 'Select task deadline (optional)',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              color: _deadline != null ? Colors.white : Colors.grey[500],
                              fontSize: 14,
                            ),
                          ),
                        ),
                        if (_deadline != null)
                          GestureDetector(
                            onTap: () => setState(() => _deadline = null),
                            child: Icon(Icons.clear, color: Colors.grey[400], size: 18),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Assignee
                _label('Assign To'),
                const SizedBox(height: 6),
                _loadingMembers
                    ? const Center(
                        child: CircularProgressIndicator(color: Color(0xFFE5A122)),
                      )
                    : _members.isEmpty
                        ? Text(
                            'No members available to assign in this project',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              color: Colors.grey[500],
                              fontSize: 13,
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF101E36),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE5A122).withValues(alpha: 0.3),
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String?>(
                                value: _assignedTo,
                                isExpanded: true,
                                dropdownColor: const Color(0xFF101E36),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  color: Colors.white,
                                ),
                                hint: Text(
                                  'Unassigned',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    color: Colors.grey[500],
                                  ),
                                ),
                                items: [
                                  DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text(
                                      'Unassigned',
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        color: Colors.grey[400],
                                      ),
                                    ),
                                  ),
                                  ..._members.map((m) => DropdownMenuItem<String?>(
                                        value: m.uid,
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 14,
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
                                                        fontFamily: 'Poppins',
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    )
                                                  : null,
                                            ),
                                            const SizedBox(width: 10),
                                            Text(
                                              m.name,
                                              style: const TextStyle(
                                                fontFamily: 'Poppins',
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )),
                                ],
                                onChanged: (v) => setState(() => _assignedTo = v),
                              ),
                            ),
                          ),
                const SizedBox(height: 24),

                // Save button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE5A122),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.black,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            _isEdit ? 'Update Task' : 'Create Task',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFFE5A122),
        ),
      );

  InputDecoration _inputDeco(String hint, {String? label}) => InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.never,
        labelStyle: TextStyle(
          fontFamily: 'Poppins',
          color: Colors.grey[500],
          fontSize: 14,
        ),
        hintText: hint,
        hintStyle: TextStyle(
          fontFamily: 'Poppins',
          color: Colors.grey[500],
          fontSize: 14,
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFEF5350)),
        ),
      );
}
