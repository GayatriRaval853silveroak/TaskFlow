import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(const TaskFlowApp());
}

// ─────────────────────────────────────────────
// App Entry
// ─────────────────────────────────────────────

class TaskFlowApp extends StatelessWidget {
  const TaskFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TaskFlow - Smart Task Manager',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.light,
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          surfaceTintColor: Colors.transparent,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      home: const TaskHomeScreen(),
    );
  }
}

// ─────────────────────────────────────────────
// Task Model
// ─────────────────────────────────────────────

class Task {
  final String id;
  String title;
  String description;
  bool isCompleted;
  final DateTime createdAt;

  Task({
    required this.id,
    required this.title,
    required this.description,
    this.isCompleted = false,
    required this.createdAt,
  });

  Task copyWith({String? title, String? description, bool? isCompleted}) {
    return Task(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt,
    );
  }
}

// ─────────────────────────────────────────────
// Home Screen
// ─────────────────────────────────────────────

class TaskHomeScreen extends StatefulWidget {
  const TaskHomeScreen({super.key});

  @override
  State<TaskHomeScreen> createState() => _TaskHomeScreenState();
}

class _TaskHomeScreenState extends State<TaskHomeScreen> {
  final List<Task> _tasks = [];
  String _searchQuery = '';
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  // ── Derived ──────────────────────────────────

  List<Task> get _filteredTasks {
    if (_searchQuery.trim().isEmpty) return List.unmodifiable(_tasks);
    final q = _searchQuery.toLowerCase();
    return _tasks
        .where(
          (t) =>
              t.title.toLowerCase().contains(q) ||
              t.description.toLowerCase().contains(q),
        )
        .toList();
  }

  int get _completedCount => _tasks.where((t) => t.isCompleted).length;

  // ── CRUD Operations ──────────────────────────

  void _addTask(String title, String description) {
    setState(() {
      _tasks.insert(
        0,
        Task(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title,
          description: description,
          createdAt: DateTime.now(),
        ),
      );
    });
  }

  void _updateTask(Task task, String newTitle, String newDescription) {
    setState(() {
      final index = _tasks.indexWhere((t) => t.id == task.id);
      if (index != -1) {
        _tasks[index].title = newTitle;
        _tasks[index].description = newDescription;
      }
    });
  }

  void _toggleTask(Task task) {
    setState(() {
      final index = _tasks.indexWhere((t) => t.id == task.id);
      if (index != -1) {
        _tasks[index].isCompleted = !_tasks[index].isCompleted;
      }
    });
  }

  void _confirmDeleteTask(Task task) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Task?'),
        content: Text('Are you sure you want to delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              _deleteTask(task);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _deleteTask(Task task) {
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index == -1) return;

    setState(() => _tasks.removeAt(index));

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('"${task.title}" deleted'),
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              setState(() {
                _tasks.insert(index.clamp(0, _tasks.length), task);
              });
            },
          ),
        ),
      );
  }

  // ── Dialogs ──────────────────────────────────

  void _openAddTaskDialog() {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => _TaskDialog(
        title: 'Add New Task',
        titleController: titleController,
        descController: descController,
        formKey: formKey,
        confirmLabel: 'Add',
        autoFocusTitle: true,
        onConfirm: () {
          if (formKey.currentState!.validate()) {
            _addTask(titleController.text.trim(), descController.text.trim());
            Navigator.pop(ctx);
          }
        },
      ),
    );
  }

  void _openEditTaskDialog(Task task) {
    final titleController = TextEditingController(text: task.title);
    final descController = TextEditingController(text: task.description);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => _TaskDialog(
        title: 'Edit Task',
        titleController: titleController,
        descController: descController,
        formKey: formKey,
        confirmLabel: 'Save',
        autoFocusTitle: false,
        onConfirm: () {
          if (formKey.currentState!.validate()) {
            _updateTask(
              task,
              titleController.text.trim(),
              descController.text.trim(),
            );
            Navigator.pop(ctx);
          }
        },
      ),
    );
  }

  // ── Search ───────────────────────────────────

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        _searchQuery = '';
      }
    });
  }

  // ── Build ─────────────────────────────────────

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final filtered = _filteredTasks;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        centerTitle: true,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search tasks…',
                  border: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              )
            : const Text(
                'TaskFlow',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            tooltip: _isSearching ? 'Close search' : 'Search',
            onPressed: _toggleSearch,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_tasks.isNotEmpty) _buildStatsBar(colorScheme),
          Expanded(
            child: filtered.isEmpty
                ? _buildEmptyState(colorScheme)
                : _buildTaskList(filtered, colorScheme),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddTaskDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Task'),
      ),
    );
  }

  // ── Sub-widgets ───────────────────────────────

  Widget _buildStatsBar(ColorScheme cs) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withOpacity(0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _statChip(Icons.list_alt, 'Total', '${_tasks.length}', cs),
          _statChip(Icons.check_circle_outline, 'Done', '$_completedCount', cs),
          _statChip(
            Icons.radio_button_unchecked,
            'Pending',
            '${_tasks.length - _completedCount}',
            cs,
          ),
        ],
      ),
    );
  }

  Widget _statChip(IconData icon, String label, String value, ColorScheme cs) {
    return Row(
      children: [
        Icon(icon, size: 16, color: cs.primary),
        const SizedBox(width: 4),
        Text(
          '$label: ',
          style: TextStyle(fontSize: 13, color: cs.onSurface.withOpacity(0.6)),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: cs.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(ColorScheme cs) {
    final isFiltering = _searchQuery.trim().isNotEmpty;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              color: cs.primaryContainer.withOpacity(0.35),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isFiltering ? Icons.search_off : Icons.checklist_rounded,
              size: 52,
              color: cs.primary.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            isFiltering ? 'No matching tasks.' : 'No tasks yet!',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: cs.onSurface.withOpacity(0.75),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isFiltering
                ? 'Try a different search term.'
                : 'Tap "Add Task" to get started.',
            style: TextStyle(
              fontSize: 14,
              color: cs.onSurface.withOpacity(0.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskList(List<Task> tasks, ColorScheme cs) {
    return AnimatedList(
      key: ValueKey(tasks.length),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      initialItemCount: tasks.length,
      itemBuilder: (ctx, index, animation) {
        return _AnimatedTaskTile(
          task: tasks[index],
          animation: animation,
          onTap: () => _openEditTaskDialog(tasks[index]),
          onToggle: () => _toggleTask(tasks[index]),
          onDelete: () => _confirmDeleteTask(tasks[index]),
          colorScheme: cs,
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// Reusable Task Dialog
// ─────────────────────────────────────────────

class _TaskDialog extends StatelessWidget {
  final String title;
  final TextEditingController titleController;
  final TextEditingController descController;
  final GlobalKey<FormState> formKey;
  final String confirmLabel;
  final bool autoFocusTitle;
  final VoidCallback onConfirm;

  const _TaskDialog({
    required this.title,
    required this.titleController,
    required this.descController,
    required this.formKey,
    required this.confirmLabel,
    required this.autoFocusTitle,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: titleController,
              autofocus: autoFocusTitle,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Task Title *',
                prefixIcon: Icon(Icons.title),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Title cannot be empty'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: descController,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                prefixIcon: Icon(Icons.notes),
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: onConfirm, child: Text(confirmLabel)),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Animated Task Tile
// ─────────────────────────────────────────────

class _AnimatedTaskTile extends StatelessWidget {
  final Task task;
  final Animation<double> animation;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final ColorScheme colorScheme;

  const _AnimatedTaskTile({
    required this.task,
    required this.animation,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
    required this.colorScheme,
  });

  String _formatDate(DateTime dt) =>
      DateFormat('MMM d, yyyy • h:mm a').format(dt);

  @override
  Widget build(BuildContext context) {
    return SizeTransition(
      sizeFactor: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
      child: FadeTransition(
        opacity: animation,
        child: Dismissible(
          key: Key(task.id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) async {
            onDelete();
            return false;
          },
          background: Container(
            alignment: Alignment.centerRight,
            margin: const EdgeInsets.symmetric(vertical: 5),
            padding: const EdgeInsets.only(right: 24),
            decoration: BoxDecoration(
              color: Colors.red.shade400,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.delete_outline, color: Colors.white, size: 26),
                SizedBox(height: 4),
                Text(
                  'Delete',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ],
            ),
          ),
          child: Card(
            margin: const EdgeInsets.symmetric(vertical: 5),
            color: task.isCompleted
                ? colorScheme.surfaceContainerHighest.withOpacity(0.55)
                : colorScheme.surface,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Checkbox
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: GestureDetector(
                        onTap: onToggle,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: task.isCompleted
                                ? colorScheme.primary
                                : Colors.transparent,
                            border: Border.all(
                              color: task.isCompleted
                                  ? colorScheme.primary
                                  : colorScheme.outline,
                              width: 2,
                            ),
                          ),
                          child: task.isCompleted
                              ? const Icon(
                                  Icons.check,
                                  size: 14,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  task.title,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: task.isCompleted
                                        ? colorScheme.onSurface.withOpacity(
                                            0.45,
                                          )
                                        : colorScheme.onSurface,
                                    decoration: task.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                    decorationColor: colorScheme.onSurface
                                        .withOpacity(0.45),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.edit_outlined,
                                size: 14,
                                color: colorScheme.onSurface.withOpacity(0.3),
                              ),
                            ],
                          ),
                          if (task.description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              task.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: task.isCompleted
                                    ? colorScheme.onSurface.withOpacity(0.35)
                                    : colorScheme.onSurface.withOpacity(0.65),
                                decoration: task.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: colorScheme.onSurface
                                    .withOpacity(0.35),
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.access_time_rounded,
                                size: 12,
                                color: colorScheme.onSurface.withOpacity(0.38),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _formatDate(task.createdAt),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colorScheme.onSurface.withOpacity(
                                    0.38,
                                  ),
                                ),
                              ),
                              if (task.isCompleted) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary.withOpacity(
                                      0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'Completed',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
