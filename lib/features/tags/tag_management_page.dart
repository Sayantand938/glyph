import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/widgets.dart';
import '../../ui/ui.dart';
import 'widgets/widgets.dart';

/// Tag management — a dedicated page for the tag library: add new tags,
/// rename, merge into another tag, delete, and clean up unused ones.
///
/// Reached from Settings ("Tags" row). Adding tags on the fly while
/// creating or editing notes is separate and unchanged: the note
/// editor's comma-separated tags field creates tags on save.
///
/// All mutations go through the [GlyphBackend] contract
/// (createTag / renameTag / mergeTags / deleteTag / deleteUnusedTags).
///
/// The row and merge-dialog widgets live in [widgets/].
class TagManagementPage extends StatefulWidget {
  const TagManagementPage({super.key, required this.backend});

  final GlyphBackend backend;

  @override
  State<TagManagementPage> createState() => _TagManagementPageState();
}

class _TagManagementPageState extends State<TagManagementPage> {
  final _nameController = TextEditingController();
  List<TagInfo> _tags = [];
  bool _loading = true;
  String? _error;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final list = await widget.backend.listTags();
      if (!mounted) return;
      setState(() {
        _tags = list.items;
        _loading = false;
        _error = null;
      });
    } on ApiFailure catch (f) {
      if (!mounted) return;
      setState(() {
        _error = f.message;
        _loading = false;
      });
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Adds a standalone tag from the input field. Duplicate and invalid
  /// names surface the backend's ApiFailure message as a snackbar.
  Future<void> _addTag() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _adding) return;
    setState(() => _adding = true);
    try {
      await widget.backend.createTag(name);
      _nameController.clear();
      await _load();
    } on ApiFailure catch (f) {
      if (mounted) _snack(f.message);
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _renameTag(TagInfo tag) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AppTextInputDialog(
        title: 'Rename tag',
        hint: 'Tag name',
        initialText: tag.name,
        confirmLabel: 'Rename',
      ),
    );
    if (name == null || name.trim() == tag.name) return;
    try {
      await widget.backend.renameTag(tag.id, name.trim());
      await _load();
    } on ApiFailure catch (f) {
      if (mounted) _snack(f.message);
    }
  }

  Future<void> _mergeTag(TagInfo tag) async {
    final others = _tags.where((t) => t.id != tag.id).toList();
    if (others.isEmpty) {
      _snack('No other tag to merge into');
      return;
    }
    final target = await showDialog<TagInfo>(
      context: context,
      builder: (context) => MergeTagDialog(source: tag, targets: others),
    );
    if (target == null) return;
    try {
      await widget.backend.mergeTags(tag.id, target.id);
      await _load();
    } on ApiFailure catch (f) {
      if (mounted) _snack(f.message);
    }
  }

  /// Deletes one tag after explicit confirmation. The tag is removed
  /// from every note carrying it; the notes themselves stay.
  Future<void> _deleteTag(TagInfo tag) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${tag.name}"?'),
        content: Text(
          'Removed from ${tag.noteCount} '
          'note${tag.noteCount == 1 ? '' : 's'}. The notes themselves '
          'are not deleted.',
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            onPressed: () => Navigator.of(context).pop(false),
          ),
          AppButton(
            label: 'Delete',
            primary: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.backend.deleteTag(tag.id);
      await _load();
    } on ApiFailure catch (f) {
      if (mounted) _snack(f.message);
    }
  }

  Future<void> _deleteUnused() async {
    try {
      final deleted = await widget.backend.deleteUnusedTags();
      _snack('$deleted unused tag${deleted == 1 ? '' : 's'} deleted');
      await _load();
    } on ApiFailure catch (f) {
      if (mounted) _snack(f.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPageShell(
      maxWidth: 720,
      wideVerticalPadding: 32,
      narrowVerticalPadding: 20,
      builder: (context, isWide) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(
            title: 'Tags',
            isWide: isWide,
            actions: [
              AppButton(
                label: 'Delete unused',
                onPressed: _loading ? null : _deleteUnused,
              ),
            ],
          ),
          SizedBox(height: isWide ? 28 : 20),
          Row(
            children: [
              Expanded(
                child: AppInput(
                  controller: _nameController,
                  hint: 'New tag name',
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addTag(),
                ),
              ),
              const SizedBox(width: 12),
              AppButton(
                label: 'Add',
                primary: true,
                onPressed: _adding ? null : _addTag,
              ),
            ],
          ),
          SizedBox(height: isWide ? 16 : 12),
          Expanded(child: _content()),
        ],
      ),
    );
  }

  Widget _content() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ErrorState(
        title: 'Could not load tags',
        message: _error!,
        onRetry: _load,
      );
    }
    if (_tags.isEmpty) {
      return const EmptyState(
        icon: Icons.label_outline,
        title: 'No tags yet',
        subtitle: 'Add one above, or type tags into a note — '
            'they are created on save.',
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      children: [
        AppCard(
          child: Column(
            children: [
              for (var i = 0; i < _tags.length; i++) ...[
                TagRow(
                  tag: _tags[i],
                  onRename: () => _renameTag(_tags[i]),
                  onMerge: () => _mergeTag(_tags[i]),
                  onDelete: () => _deleteTag(_tags[i]),
                ),
                if (i < _tags.length - 1)
                  Divider(height: 1, color: scheme.outlineVariant),
              ],
            ],
          ),
        ),
        // Room for the card's hard shadow at the viewport edge.
        const SizedBox(height: 8),
      ],
    );
  }
}
