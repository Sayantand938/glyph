import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/grid_background.dart';
import '../../ui/components/app_icon_button.dart';
import '../../ui/components/app_toggle.dart';
import 'widgets/note_editor_form.dart';

/// Note editor screen — a full pushed screen (not a modal) so the same
/// screen serves create and edit. Create mode (no [note]) shows an empty
/// form and pops with the created [Note]; edit mode prefills the form
/// from [note] and pops with the updated [Note].
///
/// The layout follows the add/edit note comp — square back button,
/// title and a segmented Edit/Preview toggle in the header, the form
/// sitting directly on the grid — ported to the app's neo-brutalist
/// language (ink borders, 4px radii, hard shadows) rather than the
/// comp's soft glass styling. This screen is pure chrome; the
/// strict-schema form lives in [NoteEditorForm]. The form pops the
/// route with the resulting [Note] on success, or null on cancel/back —
/// the caller shows the confirmation snackbar.
class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    required this.backend,
    required this.deckId,
    this.note,
  });

  final GlyphBackend backend;
  final int deckId;

  /// The note to edit. Null creates a new note.
  final Note? note;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  // Mirrors the form's submit state so the back button disables while
  // a creation is in flight.
  bool _submitting = false;

  /// Edit/Preview mode, toggled from the header segmented control.
  bool _previewMode = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: GridBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 600;
                final title = widget.note != null ? 'Edit note' : 'Add note';
                final titleStyle = (isWide
                        ? textTheme.headlineLarge
                        : textTheme.headlineMedium)
                    ?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    );
                final backButton = IgnorePointer(
                  ignoring: _submitting,
                  child: Opacity(
                    opacity: _submitting ? 0.5 : 1,
                    child: AppIconButton(
                      icon: Icons.arrow_back,
                      tooltip: 'Back',
                      bordered: false,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ),
                );
                final toggle = _buildModeToggle();
                final header = isWide
                    ? Row(
                        children: [
                          backButton,
                          const SizedBox(width: 16),
                          Text(title, style: titleStyle),
                          const Spacer(),
                          toggle,
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              backButton,
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(title, style: titleStyle),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          toggle,
                        ],
                      );

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 780),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // The header keeps the outer padding; the scroll
                        // view below spans the full width, so hover lifts
                        // and hard shadows paint into the slack instead
                        // of clipping at the viewport edge.
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            isWide ? 32 : 20,
                            isWide ? 28 : 16,
                            isWide ? 32 : 20,
                            0,
                          ),
                          child: header,
                        ),
                        SizedBox(height: isWide ? 28 : 20),
                        // The strict schema makes the form tall — it
                        // scrolls on short screens while the header
                        // stays fixed. Form and preview sit directly
                        // on the grid, each element carrying its own
                        // ink border and hard shadow. The content keeps
                        // the header's horizontal inset; the viewport's
                        // extra width is slack for lifts and shadows.
                        Expanded(
                          child: SingleChildScrollView(
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                isWide ? 32 : 20,
                                2,
                                isWide ? 32 : 20,
                                16,
                              ),
                              child: NoteEditorForm(
                                backend: widget.backend,
                                deckId: widget.deckId,
                                note: widget.note,
                                previewMode: _previewMode,
                                onSubmittingChanged: (value) =>
                                    setState(() => _submitting = value),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// The comp's segmented Edit/Preview control, delegated to the
  /// kit's [AppToggle] (active segment inverted to solid ink).
  Widget _buildModeToggle() {
    return AppToggle<bool>(
      options: const [
        AppToggleOption(label: 'Edit', value: false),
        AppToggleOption(label: 'Preview', value: true),
      ],
      selected: _previewMode,
      onChanged: (value) => setState(() => _previewMode = value),
    );
  }
}
