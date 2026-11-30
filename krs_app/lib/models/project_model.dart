import 'package:cloud_firestore/cloud_firestore.dart';

enum ProjectStatus { active, completed, archived, terminated }

extension ProjectStatusExtension on ProjectStatus {
  String get label {
    switch (this) {
      case ProjectStatus.active:
        return 'Active';
      case ProjectStatus.completed:
        return 'Completed';
      case ProjectStatus.archived:
        return 'Archived';
      case ProjectStatus.terminated:
        return 'Terminated';
    }
  }

  String get value {
    return name; // 'active', 'completed', 'archived', 'terminated'
  }
}

ProjectStatus projectStatusFromString(String? s) {
  switch (s) {
    case 'completed':
      return ProjectStatus.completed;
    case 'archived':
      return ProjectStatus.archived;
    case 'terminated':
      return ProjectStatus.terminated;
    default:
      return ProjectStatus.active;
  }
}

class ProjectModel {
  final String id;
  final String name;
  final String description;
  final String createdBy;  // userId of creator
  final String leadId;     // userId of project lead
  final List<String> memberIds;
  final DateTime? deadline;
  final ProjectStatus status;
  final DateTime? completedAt;
  final DateTime? archivedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  ProjectModel({
    required this.id,
    required this.name,
    required this.description,
    required this.createdBy,
    required this.leadId,
    required this.memberIds,
    this.deadline,
    required this.status,
    this.completedAt,
    this.archivedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isActive => status == ProjectStatus.active;
  bool get isCompleted => status == ProjectStatus.completed;
  bool get isArchived => status == ProjectStatus.archived;
  bool get isTerminated => status == ProjectStatus.terminated;
  bool get isEditable => status == ProjectStatus.active;

  factory ProjectModel.fromMap(String id, Map<String, dynamic> data) {
    return ProjectModel(
      id: id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      createdBy: data['createdBy'] ?? '',
      leadId: data['leadId'] ?? '',
      memberIds: List<String>.from(data['memberIds'] ?? []),
      deadline: (data['deadline'] as Timestamp?)?.toDate(),
      status: projectStatusFromString(data['status']),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      archivedAt: (data['archivedAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory ProjectModel.fromDoc(DocumentSnapshot doc) {
    return ProjectModel.fromMap(doc.id, doc.data() as Map<String, dynamic>);
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'createdBy': createdBy,
      'leadId': leadId,
      'memberIds': memberIds,
      'deadline': deadline != null ? Timestamp.fromDate(deadline!) : null,
      'status': status.value,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'archivedAt': archivedAt != null ? Timestamp.fromDate(archivedAt!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  ProjectModel copyWith({
    String? name,
    String? description,
    String? leadId,
    List<String>? memberIds,
    DateTime? deadline,
    bool clearDeadline = false,
    ProjectStatus? status,
    DateTime? completedAt,
    DateTime? archivedAt,
  }) {
    return ProjectModel(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      createdBy: createdBy,
      leadId: leadId ?? this.leadId,
      memberIds: memberIds ?? this.memberIds,
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      status: status ?? this.status,
      completedAt: completedAt ?? this.completedAt,
      archivedAt: archivedAt ?? this.archivedAt,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
