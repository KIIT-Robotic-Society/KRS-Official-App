import 'package:flutter_test/flutter_test.dart';
import 'package:krs_app/models/project_model.dart';
import 'package:krs_app/models/task_model.dart';

void main() {
  group('Project Management Models & Status Tests (Screen 4)', () {
    test('ProjectModel status transitions and getters', () {
      final now = DateTime.now();
      final deadline = now.add(const Duration(days: 7));

      final project = ProjectModel(
        id: 'proj_123',
        name: 'Autonomous Rover',
        description: 'Obstacle avoidance robot',
        createdBy: 'user_admin',
        leadId: 'user_lead',
        memberIds: ['user_lead', 'user_m1', 'user_m2'],
        deadline: deadline,
        status: ProjectStatus.active,
        createdAt: now,
        updatedAt: now,
      );

      expect(project.id, 'proj_123');
      expect(project.name, 'Autonomous Rover');
      expect(project.isActive, isTrue);
      expect(project.isEditable, isTrue);
      expect(project.isCompleted, isFalse);
      expect(project.isArchived, isFalse);
      expect(project.isTerminated, isFalse);
      expect(project.memberIds.length, 3);

      // Status helper
      expect(projectStatusFromString('completed'), ProjectStatus.completed);
      expect(projectStatusFromString('archived'), ProjectStatus.archived);
      expect(projectStatusFromString('terminated'), ProjectStatus.terminated);
      expect(projectStatusFromString('unknown'), ProjectStatus.active);

      // copyWith status update
      final completed = project.copyWith(
        status: ProjectStatus.completed,
        completedAt: now,
      );
      expect(completed.isCompleted, isTrue);
      expect(completed.isEditable, isFalse);
    });

    test('TaskModel copyWith and completion toggling', () {
      final now = DateTime.now();
      final task = TaskModel(
        id: 'task_1',
        projectId: 'proj_123',
        title: 'Chassis CAD design',
        description: 'Create 3D model in Fusion 360',
        assignedTo: 'user_m1',
        deadline: now.add(const Duration(days: 3)),
        isCompleted: false,
        createdAt: now,
        updatedAt: now,
      );

      expect(task.title, 'Chassis CAD design');
      expect(task.isCompleted, isFalse);

      final completedTask = task.copyWith(
        isCompleted: true,
        completedAt: now,
      );
      expect(completedTask.isCompleted, isTrue);
      expect(completedTask.completedAt, equals(now));

      final unassigned = task.copyWith(clearAssignee: true);
      expect(unassigned.assignedTo, isNull);
    });
  });
}
