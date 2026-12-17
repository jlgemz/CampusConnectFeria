import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/student.dart';
import '../providers/student_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/loading_shimmer.dart';

class StudentListScreen extends ConsumerStatefulWidget {
  const StudentListScreen({super.key});

  @override
  ConsumerState<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends ConsumerState<StudentListScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadNextPageWhenNearEnd);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(studentListProvider.notifier).fetchStudents();
      }
    });
  }

  void _loadNextPageWhenNearEnd() {
    if (!_scrollController.hasClients) {
      return;
    }

    if (_scrollController.position.extentAfter < 240) {
      unawaited(ref.read(studentListProvider.notifier).loadMore());
    }
  }

  void _onSearchChanged(String value) {
    ref.read(studentSearchProvider.notifier).state = value;
    if (mounted) {
      setState(() {});
    }
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        unawaited(
          ref
              .read(studentListProvider.notifier)
              .fetchStudents(
                search: value.trim().isEmpty ? null : value.trim(),
              ),
        );
      }
    });
  }

  Future<void> _confirmDelete(Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete student?'),
        content: Text('Remove ${student.name} from the student list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    try {
      await ref.read(studentListProvider.notifier).deleteStudent(student.id);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Student deleted.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not delete student: $error'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(studentListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: SearchBar(
              controller: _searchController,
              hintText: 'Search name, email, course, or number',
              onChanged: _onSearchChanged,
              trailing: [
                if (_searchController.text.isNotEmpty)
                  IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _searchController.clear();
                      _onSearchChanged('');
                      setState(() {});
                    },
                    icon: const Icon(Icons.clear),
                  ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (state.isFromCache)
            MaterialBanner(
              content: const Text('Showing saved data. It may be out of date.'),
              leading: const Icon(Icons.cloud_off_outlined),
              actions: [
                TextButton(
                  onPressed: () => ref
                      .read(studentListProvider.notifier)
                      .fetchStudents(
                        search: _searchController.text.trim().isEmpty
                            ? null
                            : _searchController.text.trim(),
                      ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref
                  .read(studentListProvider.notifier)
                  .fetchStudents(
                    search: _searchController.text.trim().isEmpty
                        ? null
                        : _searchController.text.trim(),
                  ),
              child: _buildList(state),
            ),
          ),
          if (state.error != null && state.students.isNotEmpty)
            MaterialBanner(
              content: Text(state.error!),
              leading: const Icon(Icons.error_outline),
              actions: [
                TextButton(
                  onPressed: () => ref
                      .read(studentListProvider.notifier)
                      .fetchStudents(
                        search: _searchController.text.trim().isEmpty
                            ? null
                            : _searchController.text.trim(),
                      ),
                  child: const Text('Retry'),
                ),
              ],
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/students/new'),
        tooltip: 'Add student',
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add Student'),
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  Widget _buildList(StudentListState state) {
    if (state.isLoading && state.students.isEmpty) {
      return const LoadingShimmer();
    }

    if (state.error != null && state.students.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 360,
            child: EmptyState(
              icon: Icons.cloud_off,
              title: 'Could not load students',
              subtitle: state.error!,
              action: TextButton(
                onPressed: () =>
                    ref.read(studentListProvider.notifier).fetchStudents(),
                child: const Text('Retry'),
              ),
            ),
          ),
        ],
      );
    }

    if (state.students.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(
            height: 360,
            child: EmptyState(
              icon: Icons.school_outlined,
              title: 'No students yet',
              subtitle: 'Tap the add button to create the first student.',
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
      itemCount: state.students.length + (state.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == state.students.length) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final student = state.students[index];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              child: Text(student.name.substring(0, 1).toUpperCase()),
            ),
            title: Text(student.name),
            subtitle: Text(
              '${student.course} · Year ${student.yearLevel}\n${student.email}',
            ),
            isThreeLine: true,
            onTap: () => context.push('/students/${student.id}'),
            trailing: IconButton(
              tooltip: 'Delete ${student.name}',
              onPressed: () => _confirmDelete(student),
              icon: const Icon(Icons.delete_outline),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController
      ..removeListener(_loadNextPageWhenNearEnd)
      ..dispose();
    super.dispose();
  }
}
