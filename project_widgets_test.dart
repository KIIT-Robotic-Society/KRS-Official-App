import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krs_app/models/app_user_model.dart';
import 'package:krs_app/models/project_model.dart';
import 'package:krs_app/models/task_model.dart';
import 'package:krs_app/screens/projects/edit_project_screen.dart';
import 'package:krs_app/screens/projects/project_details_view.dart';
import 'package:krs_app/services/project_service.dart';
import 'package:krs_app/widgets/projects/krs_confirm_dialog.dart';
import 'package:krs_app/widgets/projects/member_management_sheet.dart';
import 'package:krs_app/widgets/projects/project_status_sheet.dart';
import 'package:krs_app/widgets/projects/task_management_sheet.dart';

// ─────────────────────────────────────────────────────────────────────────────
// In-Memory Fake Project Service for Tests (Zero Firebase Dependency)
// ─────────────────────────────────────────────────────────────────────────────

class FakeProjectService extends ProjectService {
  ProjectModel currentProject;
  List<TaskModel> currentTasks;
  List<AppUserModel> allUsers;

  final StreamController<ProjectModel> _projectStream =
      StreamController<ProjectModel>.broadcast();
  final StreamController<List<TaskModel>> _tasksStream =
      StreamController<List<TaskModel>>.broadcast();

  FakeProjectService({
    required this.currentProject,
    required this.currentTasks,
    required this.allUsers,
  }) : super.custom();

  void dispose() {
    _projectStream.close();
    _tasksStream.close();
  }

  void _emitProject() {
    if (!_projectStream.isClosed) {
      _projectStream.add(currentProject);
    }
  }

  void _emitTasks() {
    if (!_tasksStream.isClosed) {
      _tasksStream.add(List.from(currentTasks));
    }
  }

  @override
  Stream<ProjectModel> watchProject(String projectId) {
    scheduleMicrotask(_emitProject);
    return _projectStream.stream;
  }

  @override
  Future<ProjectModel> getProject(String projectId) async {
    return currentProject;
  }

  @override
  Future<void> updateProjectInfo({
    required String projectId,
    required String name,
    required String description,
  }) async {
    currentProject = currentProject.copyWith(
      name: name,
      description: description,
    );
    _emitProject();
  }

  @override
  Future<void> updateDeadline({
    required String projectId,
    DateTime? deadline,
  }) async {
    currentProject = currentProject.copyWith(
      deadline: deadline,
      clearDeadline: deadline == null,
    );
    _emitProject();
  }

  @override
  Future<void> addMember({
    required String projectId,
    required String userId,
  }) async {
    final list = List<String>.from(currentProject.memberIds);
    if (!list.contains(userId)) list.add(userId);
    currentProject = currentProject.copyWith(memberIds: list);
    _emitProject();
  }

  @override
  Future<void> removeMember({
    required String projectId,
    required String userId,
  }) async {
    final list = List<String>.from(currentProject.memberIds)..remove(userId);
    currentProject = currentProject.copyWith(memberIds: list);
    _emitProject();
  }

  @override
  Stream<List<TaskModel>> watchTasks(String projectId) {
    scheduleMicrotask(_emitTasks);
    return _tasksStream.stream;
  }

  @override
  Future<TaskModel> addTask({
    required String projectId,
    required String title,
    String description = '',
    String? assignedTo,
    DateTime? deadline,
  }) async {
    final now = DateTime.now();
    final newTask = TaskModel(
      id: 'task_${currentTasks.length + 1}',
      projectId: projectId,
      title: title,
      description: description,
      assignedTo: assignedTo,
      deadline: deadline,
      isCompleted: false,
      createdAt: now,
      updatedAt: now,
    );
    currentTasks.add(newTask);
    _emitTasks();
    return newTask;
  }

  @override
  Future<void> updateTask({
    required String projectId,
    required TaskModel task,
  }) async {
    final index = currentTasks.indexWhere((t) => t.id == task.id);
    if (index != -1) {
      currentTasks[index] = task;
      _emitTasks();
    }
  }

  @override
  Future<void> removeTask({
    required String projectId,
    required String taskId,
  }) async {
    currentTasks.removeWhere((t) => t.id == taskId);
    _emitTasks();
  }

  @override
  Future<void> toggleTaskComplete({
    required String projectId,
    required TaskModel task,
  }) async {
    final index = currentTasks.indexWhere((t) => t.id == task.id);
    if (index != -1) {
      currentTasks[index] = task.copyWith(
        isCompleted: !task.isCompleted,
        completedAt: !task.isCompleted ? DateTime.now() : null,
      );
      _emitTasks();
    }
  }

  @override
  Future<void> markProjectComplete(String projectId) async {
    currentProject = currentProject.copyWith(
      status: ProjectStatus.completed,
      completedAt: DateTime.now(),
    );
    _emitProject();
  }

  @override
  Future<void> reopenProject(String projectId) async {
    currentProject = currentProject.copyWith(
      status: ProjectStatus.active,
    );
    _emitProject();
  }

  @override
  Future<void> archiveProject(String projectId) async {
    currentProject = currentProject.copyWith(
      status: ProjectStatus.archived,
      archivedAt: DateTime.now(),
    );
    _emitProject();
  }

  @override
  Future<void> terminateProject(String projectId) async {
    currentProject = currentProject.copyWith(
      status: ProjectStatus.terminated,
    );
    _emitProject();
  }

  @override
  Future<List<AppUserModel>> getUsersByIds(List<String> uids) async {
    final set = uids.toSet();
    return allUsers.where((u) => set.contains(u.uid)).toList();
  }

  @override
  Future<List<AppUserModel>> getAllUsers() async {
    return List.from(allUsers);
  }

  @override
  Future<List<AppUserModel>> searchUsers(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    return allUsers.where((u) =>
        u.name.toLowerCase().contains(q) || u.email.toLowerCase().contains(q)
    ).toList();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Test Setup Helpers
// ─────────────────────────────────────────────────────────────────────────────

void setLargeSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget wrapWithApp(Widget child) {
  return MaterialApp(
    theme: ThemeData(
      fontFamily: 'Poppins',
      scaffoldBackgroundColor: const Color(0xFF040E1E),
    ),
    home: child,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Mock fluttertoast platform channel
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('PonnamKarthik/fluttertoast'),
    (MethodCall methodCall) async => true,
  );

  late FakeProjectService fakeService;
  late ProjectModel sampleProject;
  late List<TaskModel> sampleTasks;
  late List<AppUserModel> sampleUsers;

  setUp(() {
    final now = DateTime.now();
    sampleProject = ProjectModel(
      id: 'proj_101',
      name: 'Autonomous Rover',
      description: 'Obstacle avoidance robotic rover prototype',
      createdBy: 'u_admin',
      leadId: 'u_lead',
      memberIds: ['u_lead', 'u_m1', 'u_m2'],
      deadline: now.add(const Duration(days: 10)),
      status: ProjectStatus.active,
      createdAt: now,
      updatedAt: now,
    );

    sampleTasks = [
      TaskModel(
        id: 't_1',
        projectId: 'proj_101',
        title: 'Chassis CAD design',
        description: 'Design 3D printable rover chassis',
        assignedTo: 'u_m1',
        deadline: now.add(const Duration(days: 3)),
        isCompleted: true,
        createdAt: now,
        updatedAt: now,
      ),
      TaskModel(
        id: 't_2',
        projectId: 'proj_101',
        title: 'LiDAR Navigation firmware',
        description: 'Implement obstacle avoidance in ROS',
        assignedTo: 'u_lead',
        deadline: now.add(const Duration(days: 7)),
        isCompleted: false,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    sampleUsers = [
      AppUserModel(uid: 'u_admin', name: 'Admin User', email: 'admin@krs.org'),
      AppUserModel(uid: 'u_lead', name: 'Rohan Sharma', email: 'rohan@krs.org'),
      AppUserModel(uid: 'u_m1', name: 'Aarav Patel', email: 'aarav@krs.org'),
      AppUserModel(uid: 'u_m2', name: 'Priya Verma', email: 'priya@krs.org'),
      AppUserModel(uid: 'u_new', name: 'Kabir Das', email: 'kabir@krs.org'),
    ];

    fakeService = FakeProjectService(
      currentProject: sampleProject,
      currentTasks: sampleTasks,
      allUsers: sampleUsers,
    );
  });

  tearDown(() {
    fakeService.dispose();
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Screen 3: Project Details View (Vaishnavi)
  // ═══════════════════════════════════════════════════════════════════════════

  group('Screen 3: ProjectDetailsView Widget Tests', () {
    testWidgets('renders project header, status badge, members, and tasks',
        (tester) async {
      setLargeSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          ProjectDetailsView(
            projectId: 'proj_101',
            projectService: fakeService,
          ),
        ),
      );

      // Allow microtask stream emissions
      await tester.pumpAndSettle();

      // Header and title
      expect(find.text('Autonomous Rover'), findsWidgets);
      expect(find.text('SCREEN 3 • PROJECT DETAILS VIEW'), findsOneWidget);
      expect(find.text('ACTIVE'), findsOneWidget);
      expect(find.text('Obstacle avoidance robotic rover prototype'), findsOneWidget);
      expect(find.text('3 Members'), findsOneWidget);

      // Members section
      expect(find.text('Team Members'), findsOneWidget);
      expect(find.text('Rohan Sharma'), findsOneWidget);
      expect(find.text('Lead'), findsOneWidget);

      // Tasks progress
      expect(find.text('Tasks & Deliverables'), findsOneWidget);
      expect(find.text('Progress (1/2)'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);

      // Task list items
      expect(find.text('Chassis CAD design'), findsOneWidget);
      expect(find.text('LiDAR Navigation firmware'), findsOneWidget);

      // Edit Project CTA button
      expect(find.text('Edit Project (Screen 4)'), findsOneWidget);
    });

    testWidgets('tapping Edit button navigates to Screen 4 (EditProjectScreen)',
        (tester) async {
      setLargeSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          ProjectDetailsView(
            projectId: 'proj_101',
            projectService: fakeService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Edit Project button
      final editButton = find.text('Edit Project (Screen 4)');
      await tester.ensureVisible(editButton);
      await tester.tap(editButton);
      await tester.pumpAndSettle();

      // Verify Screen 4 is now displayed
      expect(find.text('SCREEN 4 • PROJECT MANAGEMENT'), findsOneWidget);
      expect(find.text('Save & Return'), findsOneWidget);
      expect(find.text('Details'), findsOneWidget);
      expect(find.text('Team'), findsOneWidget);
      expect(find.text('Tasks'), findsOneWidget);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Screen 4: Edit Project Screen (Full Functionality)
  // ═══════════════════════════════════════════════════════════════════════════

  group('Screen 4: EditProjectScreen Widget Tests', () {
    testWidgets('renders Details tab with prefilled values, countdown badge, and status cards',
        (tester) async {
      setLargeSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          EditProjectScreen(
            projectId: 'proj_101',
            projectService: fakeService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Appbar & screen indicator
      expect(find.text('SCREEN 4 • PROJECT MANAGEMENT'), findsOneWidget);
      expect(find.text('Save & Return'), findsOneWidget);

      // Prepopulated text fields
      expect(find.text('Autonomous Rover'), findsWidgets);
      expect(find.text('Obstacle avoidance robotic rover prototype'), findsOneWidget);

      // Deadline card & countdown badge
      expect(find.text('Target Deadline'), findsOneWidget);
      expect(find.textContaining('days left'), findsOneWidget);

      // Status action buttons
      expect(find.text('Mark as Completed'), findsOneWidget);
      expect(find.text('Archive Project'), findsOneWidget);
      expect(find.text('Terminate Project'), findsOneWidget);
    });

    testWidgets('form validation fails if project name is empty',
        (tester) async {
      setLargeSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          EditProjectScreen(
            projectId: 'proj_101',
            projectService: fakeService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find the Name field and clear it
      final nameField = find.widgetWithText(TextFormField, 'Autonomous Rover');
      await tester.enterText(nameField, '   ');
      await tester.pump();

      // Tap Save & Return
      await tester.tap(find.text('Save & Return'));
      await tester.pumpAndSettle();

      // Validation error message
      expect(find.text('Project title is required'), findsOneWidget);
    });

    testWidgets('saves project name and description and redirects back with true',
        (tester) async {
      setLargeSurface(tester);

      bool? returnedValue;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                returnedValue = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditProjectScreen(
                      projectId: 'proj_101',
                      projectService: fakeService,
                    ),
                  ),
                );
              },
              child: const Text('Open Edit Screen'),
            ),
          ),
        ),
      );

      // Open screen
      await tester.tap(find.text('Open Edit Screen'));
      await tester.pumpAndSettle();

      // Modify project title
      final nameField = find.widgetWithText(TextFormField, 'Autonomous Rover');
      await tester.enterText(nameField, 'Mars Explorer Rover');
      await tester.pump();

      // Tap Save & Return
      await tester.tap(find.text('Save & Return'));
      await tester.pumpAndSettle();

      // Verified saved state in fake service
      expect(fakeService.currentProject.name, 'Mars Explorer Rover');
      // Verified popped back to root with true
      expect(returnedValue, isTrue);
      expect(find.text('Open Edit Screen'), findsOneWidget);
    });

    testWidgets('Team tab: lists members, opens MemberManagementSheet, and adds member',
        (tester) async {
      setLargeSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          EditProjectScreen(
            projectId: 'proj_101',
            projectService: fakeService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Team tab
      await tester.tap(find.text('Team'));
      await tester.pumpAndSettle();

      // Existing members
      expect(find.text('Rohan Sharma'), findsOneWidget);
      expect(find.text('Project Lead'), findsOneWidget);
      expect(find.text('Aarav Patel'), findsOneWidget);
      expect(find.text('Priya Verma'), findsOneWidget);

      // Tap Add Member button
      final addMemberBtn = find.text('Add Member');
      await tester.ensureVisible(addMemberBtn);
      await tester.tap(addMemberBtn);
      await tester.pumpAndSettle();

      // MemberManagementSheet is opened
      expect(find.text('Add Project Member'), findsOneWidget);
      expect(find.text('Kabir Das'), findsOneWidget);

      // Tap Add on Kabir Das
      final kabirTile = find.ancestor(
        of: find.text('Kabir Das'),
        matching: find.byType(ListTile),
      );
      final addKabirBtn = find.descendant(
        of: kabirTile,
        matching: find.widgetWithText(ElevatedButton, 'Add'),
      );
      await tester.tap(addKabirBtn);
      await tester.pumpAndSettle();

      // Verified member is added to project in fake service
      expect(fakeService.currentProject.memberIds.contains('u_new'), isTrue);
    });

    testWidgets('Tasks tab: toggles completion, adds task, and deletes task',
        (tester) async {
      setLargeSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          EditProjectScreen(
            projectId: 'proj_101',
            projectService: fakeService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Tasks tab
      await tester.tap(find.text('Tasks'));
      await tester.pumpAndSettle();

      // Verify tasks list
      expect(find.text('Chassis CAD design'), findsOneWidget);
      expect(find.text('LiDAR Navigation firmware'), findsOneWidget);

      // Toggle LiDAR task to completed
      final uncheckedCheckbox = find.byIcon(Icons.radio_button_unchecked_rounded);
      expect(uncheckedCheckbox, findsOneWidget);
      await tester.tap(uncheckedCheckbox);
      await tester.pumpAndSettle();

      // Verify task toggled in fake service
      final lidar = fakeService.currentTasks.firstWhere((t) => t.id == 't_2');
      expect(lidar.isCompleted, isTrue);

      // Tap Add Task button
      final addTaskBtn = find.text('Add Task');
      await tester.ensureVisible(addTaskBtn);
      await tester.tap(addTaskBtn);
      await tester.pumpAndSettle();

      // TaskManagementSheet is opened
      expect(find.text('Create New Task'), findsOneWidget);

      // Enter task title
      final titleField = find.widgetWithText(TextFormField, 'Task Title');
      await tester.enterText(titleField, 'Motor Controller PCB');
      await tester.pump();

      // Tap Create Task
      final submitBtn = find.widgetWithText(ElevatedButton, 'Create Task');
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Verify task added to fake service
      expect(fakeService.currentTasks.any((t) => t.title == 'Motor Controller PCB'), isTrue);

      // Delete the newly added task via PopupMenu -> Delete Task -> Confirm
      final newTaskTile = find.ancestor(
        of: find.text('Motor Controller PCB'),
        matching: find.byType(ListTile),
      );
      final moreButton = find.descendant(
        of: newTaskTile,
        matching: find.byIcon(Icons.more_vert),
      );
      await tester.ensureVisible(moreButton);
      await tester.tap(moreButton);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete Task'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Task?'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(fakeService.currentTasks.any((t) => t.title == 'Motor Controller PCB'), isFalse);
    });

    testWidgets('Team tab: removes non-lead member after confirmation',
        (tester) async {
      setLargeSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          EditProjectScreen(
            projectId: 'proj_101',
            projectService: fakeService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Team'));
      await tester.pumpAndSettle();

      // Remove icon buttons exist only for non-lead members (Aarav, Priya -> 2 buttons)
      final removeBtns = find.byIcon(Icons.remove_circle_outline_rounded);
      expect(removeBtns, findsNWidgets(2));

      await tester.tap(removeBtns.first);
      await tester.pumpAndSettle();

      expect(find.text('Remove Member?'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Remove'));
      await tester.pumpAndSettle();

      expect(fakeService.currentProject.memberIds.length, 2);
    });

    testWidgets('Details tab: clears deadline and supports archive/reopen/terminate',
        (tester) async {
      setLargeSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          EditProjectScreen(
            projectId: 'proj_101',
            projectService: fakeService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Clear deadline
      await tester.tap(find.byTooltip('Clear Deadline'));
      await tester.pumpAndSettle();
      expect(find.text('Remove deadline?'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Remove'));
      await tester.pumpAndSettle();

      expect(fakeService.currentProject.deadline, isNull);
      expect(find.text('No deadline scheduled'), findsOneWidget);

      // Archive project
      final archiveBtn = find.text('Archive Project');
      await tester.ensureVisible(archiveBtn);
      await tester.tap(archiveBtn);
      await tester.pumpAndSettle();
      expect(find.text('Archive Project?'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Archive'));
      await tester.pumpAndSettle();

      expect(fakeService.currentProject.isArchived, isTrue);
      expect(
        find.text('This project is archived. Direct editing is restricted.'),
        findsOneWidget,
      );

      // Reopen project
      final reopenBtn = find.text('Reopen Project');
      await tester.ensureVisible(reopenBtn);
      await tester.tap(reopenBtn);
      await tester.pumpAndSettle();
      expect(find.text('Reopen Project?'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Reopen'));
      await tester.pumpAndSettle();

      expect(fakeService.currentProject.isActive, isTrue);

      // Terminate project
      final terminateBtn = find.text('Terminate Project');
      await tester.ensureVisible(terminateBtn);
      await tester.tap(terminateBtn);
      await tester.pumpAndSettle();
      expect(find.text('Terminate Project?'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Terminate'));
      await tester.pumpAndSettle();

      expect(fakeService.currentProject.isTerminated, isTrue);
      expect(
        find.text('This project has been terminated and is permanently closed.'),
        findsOneWidget,
      );
    });

    testWidgets('ProjectDetailsView hides edit controls when canEdit is false',
        (tester) async {
      setLargeSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          ProjectDetailsView(
            projectId: 'proj_101',
            projectService: fakeService,
            canEdit: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Autonomous Rover'), findsWidgets);
      expect(find.text('Edit Project (Screen 4)'), findsNothing);
      expect(find.text('Manage'), findsNothing);
      expect(find.text('Edit Tasks'), findsNothing);
    });

    testWidgets('Status change: mark completed triggers restriction banner',
        (tester) async {
      setLargeSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          EditProjectScreen(
            projectId: 'proj_101',
            projectService: fakeService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Mark as Completed button
      final completeBtn = find.text('Mark as Completed');
      await tester.ensureVisible(completeBtn);
      await tester.tap(completeBtn);
      await tester.pumpAndSettle();

      // Confirmation dialog is shown
      expect(find.text('Mark as Complete?'), findsOneWidget);
      expect(find.text('Mark Complete'), findsOneWidget);

      // Tap Confirm
      await tester.tap(find.text('Mark Complete'));
      await tester.pumpAndSettle();

      // Project status is now completed
      expect(fakeService.currentProject.isCompleted, isTrue);

      // Restriction banner is shown
      expect(
        find.text('This project is completed. Direct editing is restricted.'),
        findsOneWidget,
      );
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Dialogs & BottomSheets Component Tests
  // ═══════════════════════════════════════════════════════════════════════════

  group('Project Dialogs & BottomSheets Widget Tests', () {
    testWidgets('KrsConfirmDialog confirms with true and cancels with false',
        (tester) async {
      bool? result;

      await tester.pumpWidget(
        wrapWithApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () async {
                result = await KrsConfirmDialog.show(
                  ctx,
                  title: 'Delete Item?',
                  message: 'This cannot be undone.',
                  confirmLabel: 'Delete',
                  isDestructive: true,
                );
              },
              child: const Text('Show Dialog'),
            ),
          ),
        ),
      );

      // Open dialog
      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Item?'), findsOneWidget);
      expect(find.text('This cannot be undone.'), findsOneWidget);

      // Cancel button
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isFalse);

      // Reopen and confirm
      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets('TaskManagementSheet validates empty title',
        (tester) async {
      setLargeSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          Scaffold(
            body: TaskManagementSheet(
              projectId: 'proj_101',
              projectService: fakeService,
              memberIds: const ['u_lead', 'u_m1'],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Submit with empty title
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create Task'));
      await tester.pumpAndSettle();

      expect(find.text('Task title cannot be empty'), findsOneWidget);
    });

    testWidgets('MemberManagementSheet filters members by search query',
        (tester) async {
      setLargeSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          Scaffold(
            body: MemberManagementSheet(
              project: sampleProject,
              projectService: fakeService,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Kabir Das is available (not yet a member)
      expect(find.text('Kabir Das'), findsOneWidget);

      // Enter search query that matches Kabir
      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'kabir');
      await tester.pumpAndSettle();

      expect(find.text('Kabir Das'), findsOneWidget);

      // Enter search query that has no match
      await tester.enterText(searchField, 'xyz_not_found');
      await tester.pumpAndSettle();

      expect(find.text('No available members found.'), findsOneWidget);
    });

    testWidgets('ProjectStatusSheet displays all 4 status change actions',
        (tester) async {
      setLargeSurface(tester);

      await tester.pumpWidget(
        wrapWithApp(
          Scaffold(
            body: ProjectStatusSheet(
              project: sampleProject,
              projectService: fakeService,
              onDone: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Project Status & Lifecycle'), findsOneWidget);
      expect(find.text('Mark as Completed'), findsOneWidget);
      expect(find.text('Reopen Project'), findsOneWidget);
      expect(find.text('Archive Project'), findsOneWidget);
      expect(find.text('Terminate Project'), findsOneWidget);
    });
  });
}
