import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/project_model.dart';
import '../models/task_model.dart';
import '../models/app_user_model.dart';

class ProjectService {
  static ProjectService _instance = ProjectService._internal();
  factory ProjectService() => _instance;
  ProjectService._internal({FirebaseFirestore? firestore}) : _customDb = firestore;
  ProjectService.custom({FirebaseFirestore? firestore}) : _customDb = firestore;

  /// Visible for testing: override singleton instance
  static set instance(ProjectService service) => _instance = service;
  static void reset() => _instance = ProjectService._internal();

  final FirebaseFirestore? _customDb;
  FirebaseFirestore get _db => _customDb ?? FirebaseFirestore.instance;

  // ─── Collection references ────────────────────────────────────────────────

  CollectionReference get _projects => _db.collection('projects');

  CollectionReference _tasks(String projectId) =>
      _projects.doc(projectId).collection('tasks');

  CollectionReference get _users => _db.collection('users');

  // ─── Project CRUD ─────────────────────────────────────────────────────────

  Stream<ProjectModel> watchProject(String projectId) {
    return _projects.doc(projectId).snapshots().map(
          (snap) => ProjectModel.fromDoc(snap),
        );
  }

  Future<ProjectModel> getProject(String projectId) async {
    final snap = await _projects.doc(projectId).get();
    return ProjectModel.fromDoc(snap);
  }

  /// Update basic project info: name, description
  Future<void> updateProjectInfo({
    required String projectId,
    required String name,
    required String description,
  }) async {
    await _projects.doc(projectId).update({
      'name': name.trim(),
      'description': description.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ─── Deadline ─────────────────────────────────────────────────────────────

  Future<void> updateDeadline({
    required String projectId,
    DateTime? deadline,
  }) async {
    await _projects.doc(projectId).update({
      'deadline': deadline != null ? Timestamp.fromDate(deadline) : null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ─── Members ──────────────────────────────────────────────────────────────

  Future<void> addMember({
    required String projectId,
    required String userId,
  }) async {
    await _projects.doc(projectId).update({
      'memberIds': FieldValue.arrayUnion([userId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeMember({
    required String projectId,
    required String userId,
  }) async {
    await _projects.doc(projectId).update({
      'memberIds': FieldValue.arrayRemove([userId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ─── Tasks ────────────────────────────────────────────────────────────────

  Stream<List<TaskModel>> watchTasks(String projectId) {
    return _tasks(projectId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => TaskModel.fromDoc(d, projectId))
            .toList());
  }

  Future<TaskModel> addTask({
    required String projectId,
    required String title,
    String description = '',
    String? assignedTo,
    DateTime? deadline,
  }) async {
    final now = DateTime.now();
    final ref = await _tasks(projectId).add({
      'title': title.trim(),
      'description': description.trim(),
      'assignedTo': assignedTo,
      'deadline': deadline != null ? Timestamp.fromDate(deadline) : null,
      'isCompleted': false,
      'completedAt': null,
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    });
    final snap = await ref.get();
    await _projects.doc(projectId).update({
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return TaskModel.fromDoc(snap, projectId);
  }

  Future<void> updateTask({
    required String projectId,
    required TaskModel task,
  }) async {
    await _tasks(projectId).doc(task.id).update(task.toMap());
    await _projects.doc(projectId).update({
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeTask({
    required String projectId,
    required String taskId,
  }) async {
    await _tasks(projectId).doc(taskId).delete();
    await _projects.doc(projectId).update({
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> toggleTaskComplete({
    required String projectId,
    required TaskModel task,
  }) async {
    final nowOrNull = task.isCompleted
        ? null
        : Timestamp.fromDate(DateTime.now());
    await _tasks(projectId).doc(task.id).update({
      'isCompleted': !task.isCompleted,
      'completedAt': nowOrNull,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ─── Status changes ───────────────────────────────────────────────────────

  Future<void> markProjectComplete(String projectId) async {
    await _projects.doc(projectId).update({
      'status': ProjectStatus.completed.value,
      'completedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> reopenProject(String projectId) async {
    await _projects.doc(projectId).update({
      'status': ProjectStatus.active.value,
      'completedAt': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> archiveProject(String projectId) async {
    await _projects.doc(projectId).update({
      'status': ProjectStatus.archived.value,
      'archivedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> terminateProject(String projectId) async {
    await _projects.doc(projectId).update({
      'status': ProjectStatus.terminated.value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ─── User helpers ─────────────────────────────────────────────────────────

  /// Fetch multiple users by uid
  Future<List<AppUserModel>> getUsersByIds(List<String> uids) async {
    if (uids.isEmpty) return [];
    final futures = uids
        .map((uid) => _users.doc(uid).get())
        .toList();
    final snaps = await Future.wait(futures);
    return snaps
        .where((s) => s.exists)
        .map((s) => AppUserModel.fromDoc(s))
        .toList();
  }

  /// Search users by name or email (uses prefix match on 'name' field).
  /// Falls back to a full collection scan if the index is not set up.
  Future<List<AppUserModel>> searchUsers(String query) async {
    if (query.trim().isEmpty) return [];
    final q = query.trim().toLowerCase();
    final snap = await _users
        .where('nameLower', isGreaterThanOrEqualTo: q)
        .where('nameLower', isLessThan: '${q}z')
        .limit(20)
        .get();
    if (snap.docs.isNotEmpty) {
      return snap.docs.map((d) => AppUserModel.fromDoc(d)).toList();
    }
    // Fallback: search by email prefix
    final emailSnap = await _users
        .where('email', isGreaterThanOrEqualTo: q)
        .where('email', isLessThan: '${q}z')
        .limit(20)
        .get();
    return emailSnap.docs.map((d) => AppUserModel.fromDoc(d)).toList();
  }

  /// Fetch all users (for member picker if search index isn't set up)
  Future<List<AppUserModel>> getAllUsers() async {
    final snap = await _users.limit(200).get();
    return snap.docs.map((d) => AppUserModel.fromDoc(d)).toList();
  }
}
