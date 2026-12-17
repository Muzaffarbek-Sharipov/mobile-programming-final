import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/wireframe_style.dart';

/// "Add question" bottom sheet (wireframe C4): round, question and answer,
/// all required. Saves through `questionsProvider.addQuestion`.
///
/// "Save & add more" keeps the sheet open with the same round.
/// Returns how many questions were saved.
class AddQuestionSheet extends ConsumerStatefulWidget {
  const AddQuestionSheet({super.key, required this.game, this.round = 1});

  final Game game;

  /// Round picked when the sheet opens.
  final int round;

  static Future<int> show(BuildContext context, Game game, {int round = 1}) {
    return showModalBottomSheet<int>(
      context: context,
      backgroundColor: Wf.card,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => WfTheme(
        child: AddQuestionSheet(game: game, round: round),
      ),
    ).then((saved) => saved ?? 0);
  }

  @override
  ConsumerState<AddQuestionSheet> createState() => _AddQuestionSheetState();
}

class _AddQuestionSheetState extends ConsumerState<AddQuestionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _question = TextEditingController();
  final _answer = TextEditingController();
  final _questionFocus = FocusNode();

  late int _round = widget.round.clamp(1, widget.game.roundCount);
  int _saved = 0;
  bool _saving = false;

  // After the first failed Save, errors update while typing.
  bool _submitted = false;
  String? _error;

  @override
  void dispose() {
    _question.dispose();
    _answer.dispose();
    _questionFocus.dispose();
    super.dispose();
  }

  static String? _required(String? value, String message) =>
      (value == null || value.trim().isEmpty) ? message : null;

  Future<void> _save({required bool another}) async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) {
      setState(() => _submitted = true);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(questionsProvider.notifier)
          .addQuestion(
            Question(
              id: '',
              gameId: widget.game.id,
              round: _round,
              text: _question.text.trim(),
              answer: _answer.text.trim(),
            ),
          );
      _saved++;
      if (!mounted) return;
      if (another) {
        _question.clear();
        _answer.clear();
        _formKey.currentState!.reset();
        _submitted = false;
        _questionFocus.requestFocus();
        setState(() => _saving = false);
      } else {
        Navigator.pop(context, _saved);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e is RepositoryException
            ? e.message
            : 'Something went wrong, try again';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final game = widget.game;
    Widget label(String s) => Padding(
      padding: const EdgeInsets.only(bottom: Wf.s2, top: Wf.s4),
      child: Text(s, style: text.titleSmall),
    );

    return PopScope(
      // Swiping the sheet away still reports what was saved.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _saved);
      },
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Wf.s2, 0, Wf.s5, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context, _saved),
                    ),
                    const SizedBox(width: Wf.s1),
                    Expanded(
                      child: Text(
                        'Add question',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleLarge,
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: Wf.motion(context, Wf.smooth),
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: animation,
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: _saved == 0
                          ? const SizedBox.shrink()
                          : Container(
                              key: ValueKey(_saved),
                              padding: const EdgeInsets.symmetric(
                                horizontal: Wf.s3,
                                vertical: Wf.s1,
                              ),
                              decoration: BoxDecoration(
                                color: Wf.turquoiseSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$_saved saved',
                                style: text.labelLarge?.copyWith(color: Wf.ink),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(Wf.s5, 0, Wf.s5, Wf.s4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                label('Game'),
                                // Read-only, so it sits on the tinted fill.
                                InputDecorator(
                                  decoration: const InputDecoration(
                                    fillColor: Wf.fillLight,
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.all(
                                        Radius.circular(Wf.radiusMd),
                                      ),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  child: Text(
                                    game.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.bodyLarge?.copyWith(
                                      color: Wf.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: Wf.s3),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                label('Round'),
                                DropdownButtonFormField<int>(
                                  initialValue: _round,
                                  isExpanded: true,
                                  borderRadius: BorderRadius.circular(
                                    Wf.radiusMd,
                                  ),
                                  icon: const Icon(
                                    Icons.expand_more_rounded,
                                    color: Wf.muted,
                                  ),
                                  items: [
                                    for (var r = 1; r <= game.roundCount; r++)
                                      DropdownMenuItem(
                                        value: r,
                                        child: Text(
                                          'Round $r',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: _saving
                                      ? null
                                      : (r) => setState(() => _round = r!),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      label('Question'),
                      TextFormField(
                        controller: _question,
                        focusNode: _questionFocus,
                        autofocus: true,
                        enabled: !_saving,
                        minLines: 3,
                        maxLines: 6,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Type the question',
                        ),
                        validator: (v) => _required(v, 'Enter the question'),
                      ),
                      label('Answer'),
                      TextFormField(
                        controller: _answer,
                        enabled: !_saving,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Correct answer',
                        ),
                        validator: (v) => _required(v, 'Enter the answer'),
                        onFieldSubmitted: (_) => _save(another: false),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: Wf.s3),
                        Container(
                          padding: const EdgeInsets.all(Wf.s3),
                          decoration: BoxDecoration(
                            color: Wf.dangerSoft,
                            borderRadius: BorderRadius.circular(Wf.radiusMd),
                          ),
                          child: Text(
                            _error!,
                            style: text.bodyMedium?.copyWith(color: Wf.danger),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              WfBottomBar(
                child: WfButtonRow(
                  children: [
                    WfButton(
                      'Save & add more',
                      onPressed: _saving ? null : () => _save(another: true),
                    ),
                    WfButton(
                      _saving ? 'Saving…' : 'Save',
                      primary: true,
                      onPressed: _saving ? null : () => _save(another: false),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
