import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../auth/validators.dart';
import '../dashboard/wireframe_style.dart';

const maxTeamSize = 6;

class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key, this.fromRegistration = false});

  // Opened from Game Details: pop the new team back so registration goes on.
  final bool fromRegistration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(myTeamProvider);

    return WfTheme(
      child: Scaffold(
        appBar: AppBar(title: const Text('Team')),
        body: team == null
            ? _CreateTeamForm(fromRegistration: fromRegistration)
            : _TeamSummary(team: team),
      ),
    );
  }
}

class _CreateTeamForm extends ConsumerStatefulWidget {
  const _CreateTeamForm({required this.fromRegistration});

  final bool fromRegistration;

  @override
  ConsumerState<_CreateTeamForm> createState() => _CreateTeamFormState();
}

class _CreateTeamFormState extends ConsumerState<_CreateTeamForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _studentId = TextEditingController();
  final _invites = <String>[];
  String? _idError;
  var _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _studentId.dispose();
    super.dispose();
  }

  String? _checkInvite(String id) {
    final error = Validators.studentId(id);
    if (error != null) return error;
    if (_invites.contains(id)) return 'Already added';
    if (id == ref.read(authProvider).value?.studentId) {
      return "That's you, you're in the team already";
    }
    // the captain takes one spot
    if (_invites.length >= maxTeamSize - 1) {
      return 'A team has at most $maxTeamSize players';
    }
    return null;
  }

  void _addInvite() {
    final id = _studentId.text.trim();
    final error = _checkInvite(id);
    setState(() {
      _idError = error;
      if (error == null) {
        _invites.add(id);
        _studentId.clear();
      }
    });
  }

  Future<void> _create() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final team = await ref
          .read(teamsProvider.notifier)
          .createTeam(_name.text.trim(), List.of(_invites));
      if (!mounted) return;
      if (widget.fromRegistration) {
        Navigator.pop(context, team);
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text('Team "${team.name}" created')),
        );
      }
    } on RepositoryException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.fromRegistration
                        ? 'You need a team to register'
                        : "You're not in a team yet",
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Create it once and use it for every game. You will be '
                    'the captain. Teammates get an invite and join with '
                    'one tap.',
                    style: text.bodyMedium?.copyWith(color: Wf.muted),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Create team', style: text.titleMedium),
          const SizedBox(height: 12),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Team name'),
            textCapitalization: TextCapitalization.words,
            maxLength: 30,
            validator: Validators.teamName,
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _studentId,
            decoration: InputDecoration(
              labelText: "Teammate's student ID",
              hintText: '240412',
              errorText: _idError,
              suffixIcon: IconButton(
                tooltip: 'Add teammate',
                icon: const Icon(Icons.person_add_alt),
                onPressed: _addInvite,
              ),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            onChanged: (_) {
              if (_idError != null) setState(() => _idError = null);
            },
            onSubmitted: (_) => _addInvite(),
          ),
          const SizedBox(height: 12),
          Text(
            'Players: ${_invites.length + 1} / $maxTeamSize (you + invites)',
            style: text.bodySmall?.copyWith(color: Wf.muted),
          ),
          if (_invites.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final id in _invites)
                  InputChip(
                    label: Text(id),
                    onDeleted: _busy
                        ? null
                        : () => setState(() => _invites.remove(id)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : _create,
            child: _busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Create team'),
          ),
        ],
      ),
    );
  }
}

class _TeamSummary extends StatelessWidget {
  const _TeamSummary({required this.team});

  final Team team;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final invited = team.invitedIds.length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  team.name,
                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${team.memberIds.length} members'
                  '${invited > 0 ? ' · $invited invited' : ''}',
                  style: text.bodyMedium?.copyWith(color: Wf.muted),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
