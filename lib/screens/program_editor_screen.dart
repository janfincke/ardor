import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../blocs/blocs.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';
import '../theme.dart';

class ProgramEditorScreen extends StatefulWidget {
  final String? programId;

  const ProgramEditorScreen({super.key, this.programId});

  @override
  State<ProgramEditorScreen> createState() => _ProgramEditorScreenState();
}

class _ProgramEditorScreenState extends State<ProgramEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _uuid = const Uuid();
  final _programRepository = ProgramRepository();
  List<Exercise> _exercises = [];
  bool _isLoading = false;
  DateTime? _originalCreatedAt;

  bool get isEditing => widget.programId != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _loadProgram();
    }
  }

  Future<void> _loadProgram() async {
    setState(() => _isLoading = true);
    final program = await _programRepository.getById(widget.programId!);
    if (program != null && mounted) {
      _nameController.text = program.name;
      _exercises = List.from(program.exercises);
      _originalCreatedAt = program.createdAt;
    }
    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _showAddExerciseSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _ExerciseSheet(
        onAdd: (exercise) {
          setState(() {
            _exercises.add(exercise);
          });
        },
      ),
    );
  }

  void _showEditExerciseSheet(Exercise exercise, int index) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _ExerciseSheet(
        exercise: exercise,
        onAdd: (_) {},
        onSave: (updated) {
          setState(() {
            _exercises[index] = updated;
          });
        },
      ),
    );
  }

  Future<void> _saveProgram() async {
    if (!_formKey.currentState!.validate()) return;

    final bloc = context.read<ProgramBloc>();

    final program = Program(
      id: widget.programId ?? _uuid.v4(),
      name: _nameController.text.trim(),
      exercises: _exercises,
      createdAt: _originalCreatedAt ?? DateTime.now(),
    );

    if (isEditing) {
      bloc.add(UpdateProgram(program));
    } else {
      bloc.add(AddProgram(program));
    }

    if (mounted) context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Program' : 'New Program'),
        actions: [
          FilledButton(onPressed: _saveProgram, child: const Text('Save')),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(
                      AppTheme.contentHorizontalPadding,
                    ),
                    child: TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Program Name',
                        hintText: 'e.g., Push Day',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a program name';
                        }
                        return null;
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.contentHorizontalPadding,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Exercises (${_exercises.length})',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        TextButton.icon(
                          onPressed: _showAddExerciseSheet,
                          icon: const Icon(Icons.add),
                          label: const Text('Add'),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _exercises.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.fitness_center,
                                  size: 64,
                                  color: Colors.grey,
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'No exercises yet',
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 24),
                                ElevatedButton.icon(
                                  onPressed: _showAddExerciseSheet,
                                  icon: const Icon(Icons.add),
                                  label: const Text('Add Exercise'),
                                ),
                              ],
                            ),
                          )
                        : ReorderableListView.builder(
                            padding: const EdgeInsets.only(
                              left: AppTheme.contentHorizontalPadding,
                              right: AppTheme.contentHorizontalPadding,
                              top: 16,
                              bottom: AppTheme.contentHorizontalPadding,
                            ),
                            itemCount: _exercises.length,
                            onReorder: (oldIndex, newIndex) {
                              setState(() {
                                if (newIndex > oldIndex) newIndex--;
                                final item = _exercises.removeAt(oldIndex);
                                _exercises.insert(newIndex, item);
                              });
                            },
                            itemBuilder: (context, index) {
                              final exercise = _exercises[index];
                              return _ExerciseEditorTile(
                                key: Key(exercise.id),
                                exercise: exercise,
                                index: index,
                                onDelete: () {
                                  setState(() => _exercises.removeAt(index));
                                },
                                onEdit: () {
                                  _showEditExerciseSheet(exercise, index);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _ExerciseEditorTile extends StatelessWidget {
  final Exercise exercise;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final int index;

  const _ExerciseEditorTile({
    super.key,
    required this.exercise,
    required this.onDelete,
    required this.onEdit,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(exercise.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          title: Text(exercise.name),
          subtitle: Text('${exercise.sets.length} sets'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: onEdit,
                tooltip: 'Edit Sets',
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete,
              ),
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.drag_handle, color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExerciseSheet extends StatefulWidget {
  final Exercise? exercise;
  final Function(Exercise) onAdd;
  final Function(Exercise)? onSave;

  const _ExerciseSheet({this.exercise, required this.onAdd, this.onSave});

  @override
  State<_ExerciseSheet> createState() => _ExerciseSheetState();
}

class _ExerciseSheetState extends State<_ExerciseSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _uuid = const Uuid();
  late List<ExerciseSet> _sets;

  bool get isEditing => widget.exercise != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.exercise?.name ?? '');
    _sets = widget.exercise != null
        ? List.from(widget.exercise!.sets)
        : [const ExerciseSet(id: 'temp_1', reps: 10, weight: null)];
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _addSet() {
    setState(() {
      final lastSet = _sets.lastOrNull;
      _sets.add(
        ExerciseSet(
          id: _uuid.v4(),
          reps: lastSet?.reps ?? 10,
          weight: lastSet?.weight,
        ),
      );
    });
  }

  void _removeSet(int index) {
    if (_sets.length <= 1) return;
    setState(() {
      _sets.removeAt(index);
    });
  }

  void _updateSet(
    int index, {
    int? reps,
    double? weight,
    bool clearWeight = false,
  }) {
    final s = _sets[index];
    _sets[index] = ExerciseSet(
      id: s.id,
      reps: reps ?? s.reps,
      weight: clearWeight ? null : (weight ?? s.weight),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_sets.isEmpty) return;

    final exercise = Exercise(
      id: widget.exercise?.id ?? _uuid.v4(),
      name: _nameController.text.trim(),
      sets: _sets
          .map(
            (s) => ExerciseSet(id: _uuid.v4(), reps: s.reps, weight: s.weight),
          )
          .toList(),
    );

    if (isEditing) {
      widget.onSave?.call(exercise);
    } else {
      widget.onAdd(exercise);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isEditing ? 'Edit Exercise' : 'Add Exercise',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Exercise Name',
                    hintText: 'e.g., Bench Press',
                  ),
                  enabled: !isEditing,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter an exercise name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Sets',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    TextButton.icon(
                      onPressed: _addSet,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Set'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _sets.length,
                  itemBuilder: (context, index) {
                    final setItem = _sets[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: Text(
                              '${index + 1}.',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              initialValue: setItem.reps.toString(),
                              decoration: const InputDecoration(
                                labelText: 'Reps',
                              ),
                              keyboardType: TextInputType.number,
                              onChanged: (val) =>
                                  _updateSet(index, reps: int.tryParse(val)),
                              validator: (val) =>
                                  (val == null ||
                                      val.isEmpty ||
                                      int.tryParse(val) == null)
                                  ? 'Invalid'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              initialValue: setItem.weight?.toString() ?? '',
                              decoration: const InputDecoration(
                                labelText: 'Weight (kg)',
                                hintText: 'Opt',
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              onChanged: (val) => _updateSet(
                                index,
                                weight: double.tryParse(val),
                                clearWeight: val.isEmpty,
                              ),
                              validator: (val) =>
                                  (val != null &&
                                      val.isNotEmpty &&
                                      double.tryParse(val) == null)
                                  ? 'Invalid'
                                  : null,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: _sets.length > 1
                                ? () => _removeSet(index)
                                : null,
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _submit,
                  child: Text(isEditing ? 'Save' : 'Add Exercise'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
