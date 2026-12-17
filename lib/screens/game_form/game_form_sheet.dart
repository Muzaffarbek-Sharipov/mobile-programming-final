import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../dashboard/wireframe_style.dart';

/// Create / Edit Game form. Not a route: a bottom sheet opened from the
/// Dashboard that pops `true` when the game is saved. See docs/PLAN.md §4.
///
/// ```dart
/// final saved = await GameFormSheet.show(context);            // create
/// final saved = await GameFormSheet.show(context, gameId: id); // edit
/// ```
class GameFormSheet extends ConsumerStatefulWidget {
  const GameFormSheet({super.key, this.gameId});

  /// `null` creates a new game, otherwise edits this one.
  final String? gameId;

  static Future<bool> show(BuildContext context, {String? gameId}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      backgroundColor: Wf.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Wf.radiusXl)),
      ),
      // the theme sits above the form so the pickers get it too
      builder: (_) => WfTheme(child: GameFormSheet(gameId: gameId)),
    );
    return saved ?? false;
  }

  @override
  ConsumerState<GameFormSheet> createState() => _GameFormSheetState();
}

class _GameFormSheetState extends ConsumerState<GameFormSheet> {
  static final _dateFormat = DateFormat('EEE, d MMM yyyy · HH:mm');

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _place = TextEditingController();
  final _rules = TextEditingController();
  final _teamLimit = TextEditingController();
  final _rounds = TextEditingController();

  late DateTime _start;
  late DateTime _deadline;
  Game? _editing;
  String? _error;
  var _saving = false;

  bool get _isEdit => widget.gameId != null;

  // dates and rounds are locked once the game has started
  bool get _started =>
      _editing != null && _editing!.status != GameStatus.upcoming;

  @override
  void initState() {
    super.initState();
    final id = widget.gameId;
    final game = id == null
        ? null
        : ref.read(gamesProvider).value?.where((g) => g.id == id).firstOrNull;

    if (game != null) {
      _editing = game;
      _title.text = game.title;
      _place.text = game.place;
      _rules.text = game.rules;
      _teamLimit.text = '${game.teamLimit}';
      _rounds.text = '${game.roundCount}';
      _start = game.startTime;
      _deadline = game.regDeadline;
    } else {
      // a week from now at 16:00, registration closes the evening before
      final now = DateTime.now();
      _start = DateTime(now.year, now.month, now.day + 7, 16);
      _deadline = DateTime(now.year, now.month, now.day + 6, 23);
      _teamLimit.text = '12';
      _rounds.text = '3';
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _rules.dispose();
    _teamLimit.dispose();
    _rounds.dispose();
    super.dispose();
  }

  String? _required(String? v, String message) =>
      (v == null || v.trim().isEmpty) ? message : null;

  String? _checkLimit(String? v) {
    final n = int.tryParse(v?.trim() ?? '');
    if (n == null) return 'Enter a number';
    if (n < 2 || n > 50) return 'Between 2 and 50';
    final registered = _editing?.registeredTeamIds.length ?? 0;
    if (n < registered) return '$registered teams already registered';
    return null;
  }

  String? _checkRounds(String? v) {
    final n = int.tryParse(v?.trim() ?? '');
    if (n == null) return 'Enter a number';
    if (n < 1 || n > 10) return 'Between 1 and 10';
    return null;
  }

  String? _checkStart(DateTime? v) {
    if (_started || v == null) return null;
    if (v == _editing?.startTime) return null; // unchanged, see checkGame
    if (!v.isAfter(DateTime.now())) return 'Pick a time in the future';
    return null;
  }

  String? _checkDeadline(DateTime? v) {
    if (_started || v == null) return null;
    if (!v.isBefore(_start)) return 'Must be before the start';
    return null;
  }

  Future<DateTime?> _pick(DateTime initial) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    final game = Game(
      id: _editing?.id ?? '',
      title: _title.text.trim(),
      place: _place.text.trim(),
      rules: _rules.text.trim(),
      startTime: _start,
      regDeadline: _deadline,
      teamLimit: int.parse(_teamLimit.text.trim()),
      roundCount: int.parse(_rounds.text.trim()),
    );

    setState(() => _saving = true);
    final games = ref.read(gamesProvider.notifier);
    try {
      if (_isEdit) {
        await games.updateGame(game);
      } else {
        await games.createGame(game);
      }
      if (mounted) Navigator.pop(context, true);
    } on RepositoryException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    if (_isEdit && _editing == null) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(Wf.s4, 0, Wf.s4, Wf.s8),
        child: WfNote('This game no longer exists.'),
      );
    }

    // Title on top, fields scroll, the save button stays pinned at the bottom
    // (and above the keyboard).
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Wf.s5, 0, Wf.s5, Wf.s1),
              child: Text(
                _isEdit ? 'Edit game' : 'New game',
                style: text.headlineSmall,
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(Wf.s4, 0, Wf.s4, Wf.s5),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _fields(text),
                ),
              ),
            ),
            WfBottomBar(
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        foregroundColor: Wf.ink,
                      ),
                      onPressed: _saving
                          ? null
                          : () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: Wf.s3),
                  Expanded(
                    flex: 2,
                    child: WfPressable(
                      enabled: !_saving,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator.adaptive(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                _isEdit ? 'Save changes' : 'Publish game',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _fields(TextTheme text) {
    return [
      if (_started) ...[
        const SizedBox(height: Wf.s3),
        const WfNote(
          'The game has started, so dates and rounds are locked.',
          icon: Icons.lock_rounded,
        ),
      ],
      const WfSectionLabel('Details'),
      TextFormField(
        controller: _title,
        decoration: const InputDecoration(labelText: 'Title'),
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        maxLength: 60,
        validator: (v) => _required(v, 'Enter a title'),
      ),
      TextFormField(
        controller: _place,
        decoration: const InputDecoration(
          labelText: 'Place',
          hintText: 'Main hall, room 101',
        ),
        textInputAction: TextInputAction.next,
        validator: (v) => _required(v, 'Enter a place'),
      ),
      const SizedBox(height: Wf.s3),
      TextFormField(
        controller: _rules,
        decoration: const InputDecoration(
          labelText: 'Rules (optional)',
          alignLabelWithHint: true,
        ),
        minLines: 2,
        maxLines: 5,
      ),
      const WfSectionLabel('Schedule'),
      _DateTimeField(
        key: const ValueKey('start'),
        label: 'Start',
        value: _start,
        format: _dateFormat,
        enabled: !_started && !_saving,
        validator: _checkStart,
        onTap: () async {
          final picked = await _pick(_start);
          if (picked == null) return;
          setState(() {
            _start = picked;
            // keep the deadline sensible if the start moved before it
            if (!_deadline.isBefore(_start)) {
              _deadline = _start.subtract(const Duration(hours: 1));
            }
          });
        },
      ),
      const SizedBox(height: Wf.s3),
      _DateTimeField(
        key: const ValueKey('deadline'),
        label: 'Registration closes',
        value: _deadline,
        format: _dateFormat,
        enabled: !_started && !_saving,
        validator: _checkDeadline,
        onTap: () async {
          final picked = await _pick(_deadline);
          if (picked != null) setState(() => _deadline = picked);
        },
      ),
      const WfSectionLabel('Format'),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _NumberField(
              controller: _teamLimit,
              label: 'Team limit',
              validator: _checkLimit,
            ),
          ),
          const SizedBox(width: Wf.s3),
          Expanded(
            child: _NumberField(
              controller: _rounds,
              label: 'Rounds',
              enabled: !_started,
              validator: _checkRounds,
            ),
          ),
        ],
      ),
      if (_error case final error?) ...[
        const SizedBox(height: Wf.s4),
        Container(
          padding: const EdgeInsets.all(Wf.s3),
          decoration: BoxDecoration(
            color: Wf.dangerSoft,
            borderRadius: BorderRadius.circular(Wf.radiusMd),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 20,
                color: Wf.danger,
              ),
              const SizedBox(width: Wf.s2),
              Expanded(
                child: Text(
                  error,
                  style: text.bodyMedium?.copyWith(color: Wf.danger),
                ),
              ),
            ],
          ),
        ),
      ],
    ];
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.validator,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      decoration: InputDecoration(labelText: label),
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(2),
      ],
      validator: validator,
    );
  }
}

// Looks like a text field, opens the date + time pickers on tap. A FormField
// so the error shows under it like the others.
class _DateTimeField extends StatelessWidget {
  const _DateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.format,
    required this.onTap,
    required this.validator,
    this.enabled = true,
  });

  final String label;
  final DateTime value;
  final DateFormat format;
  final VoidCallback onTap;
  final FormFieldValidator<DateTime> validator;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return FormField<DateTime>(
      // new key when the value changes so the field picks it up
      key: ValueKey(value),
      initialValue: value,
      validator: validator,
      builder: (field) => InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(Wf.radiusMd),
        child: InputDecorator(
          isEmpty: false,
          decoration: InputDecoration(
            labelText: label,
            enabled: enabled,
            errorText: field.errorText,
            suffixIcon: Icon(
              Icons.event_rounded,
              color: enabled ? Wf.lapis : Wf.muted,
            ),
          ),
          child: Text(
            format.format(value),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: enabled ? Wf.ink : Wf.muted),
          ),
        ),
      ),
    );
  }
}
