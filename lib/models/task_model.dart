import 'package:cloud_firestore/cloud_firestore.dart';

class TaskModel {
  final String id;
  final String projectId;
  final String title;
  final String description;
  final String? assignedTo; // userId
  final DateTime? deadline;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  TaskModel({
    required this.id,
    required this.projectId,
    required this.title,
    this.description = '',
    this.assignedTo,
    this.deadline,
    this.isCompleted = false,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TaskModel.fromMap(String id, String projectId, Map<String, dynamic> data) {
    return TaskModel(
      id: id,
      projectId: projectId,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      assignedTo: data['assignedTo'],
      deadline: (data['deadline'] as Timestamp?)?.toDate(),
      isCompleted: data['isCompleted'] ?? false,
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory TaskModel.fromDoc(DocumentSnapshot doc, String projectId) {
    return TaskModel.fromMap(doc.id, projectId, doc.data() as Map<String, dynamic>);
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'assignedTo': assignedTo,
      'deadline': deadline != null ? Timestamp.fromDate(deadline!) : null,
      'isCompleted': isCompleted,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  TaskModel copyWith({
    String? title,
    String? description,
    String? assignedTo,
    bool clearAssignee = false,
    DateTime? deadline,
    bool clearDeadline = false,
    bool? isCompleted,
    DateTime? completedAt,
  }) {
    return TaskModel(
      id: id,
      projectId: projectId,
      title: title ?? this.title,
      description: description ?? this.description,
      assignedTo: clearAssignee ? null : (assignedTo ?? this.assignedTo),
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
