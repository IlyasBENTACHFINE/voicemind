enum TaskFilter { all, open, today, completed }

enum TaskSort { due, priority, created }

class TaskQuery {
  const TaskQuery({
    this.filter = TaskFilter.open,
    this.sort = TaskSort.due,
    this.query = '',
    this.category,
  });

  final TaskFilter filter;
  final TaskSort sort;
  final String query;
  final String? category;

  TaskQuery copyWith({
    TaskFilter? filter,
    TaskSort? sort,
    String? query,
    String? Function()? category,
  }) => TaskQuery(
    filter: filter ?? this.filter,
    sort: sort ?? this.sort,
    query: query ?? this.query,
    category: category != null ? category() : this.category,
  );

  @override
  bool operator ==(Object other) =>
      other is TaskQuery &&
      other.filter == filter &&
      other.sort == sort &&
      other.query == query &&
      other.category == category;

  @override
  int get hashCode => Object.hash(filter, sort, query, category);
}

/// Priority stored as int: 0 none, 1 low, 2 medium, 3 high.
abstract final class Priority {
  static const none = 0;
  static const low = 1;
  static const medium = 2;
  static const high = 3;
}
