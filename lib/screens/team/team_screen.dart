import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../auth/validators.dart';
import '../dashboard/wireframe_style.dart';
import 'invite_card.dart';
import 'student_id_field.dart';
import 'my_invites_provider.dart';
import 'team_seats.dart';
import 'team_view.dart';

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
            ? _CreateTeamForm(
                fromRegistration: fromRegistration,
                invites: ref.watch(myInvitesProvider),
              )
            : TeamView(team: team),
      ),
    );
  }
}

class _CreateTeamForm extends ConsumerStatefulWidget {
  const _CreateTeamForm({
    required this.fromRegistration,
    required this.invites,
  });

  final bool fromRegistration;
  final List<Team> invites;

  @override
  ConsumerState<_CreateTeamForm> createState() => _CreateTeamFormState();
}

class _CreateTeamFormState extends ConsumerState<_CreateTeamForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _studentId = TextEditingController();
  final _invites = <String>[];
  final _names = <String, String>{}; // student ID → name, for the chips
  String? _idError;
  var _checking = false;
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
    if (_invites.length >= Team.maxSize - 1) {
      return 'A team has at most ${Team.maxSize} players';
    }
    return null;
  }

  Future<void> _addInvite() async {
    final id = _studentId.text.trim();
    var error = _checkInvite(id);
    if (error == null) {
      setState(() => _checking = true);
      try {
        final user = await ref.read(teamsProvider.notifier).lookUpInvitee(id);
        _names[id] = user.name;
      } on RepositoryException catch (e) {
        error = e.message;
      }
      if (!mounted) return;
    }
    setState(() {
      _checking = false;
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

    // an invite to accept is the main thing then, creating comes second
    final hasInvites = widget.invites.isNotEmpty;

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Wf.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: Wf.s2),
            const Center(child: WfArt(WfArtwork.team, height: 132)),
            const SizedBox(height: Wf.s4),
            Text(
              widget.fromRegistration
                  ? 'You need a team to register'
                  : "You're not in a team yet",
              textAlign: TextAlign.center,
              style: text.titleLarge,
            ),
            const SizedBox(height: Wf.s2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Wf.s2),
              child: Text(
                'Create it once and use it for every game. You will be '
                'the captain. Teammates get an invite and join with '
                'one tap.',
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: Wf.muted),
              ),
            ),
            const SizedBox(height: Wf.s4),
            for (final team in widget.invites) ...[
              InviteCard(
                key: ValueKey(team.id),
                team: team,
                fromRegistration: widget.fromRegistration,
              ),
              const SizedBox(height: Wf.s3),
            ],
            const WfSectionLabel('Create team'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Wf.s4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(labelText: 'Team name'),
                      textCapitalization: TextCapitalization.words,
                      maxLength: 30,
                      validator: Validators.teamName,
                    ),
                    const SizedBox(height: Wf.s1),
                    StudentIdField(
                      controller: _studentId,
                      error: _idError,
                      busy: _checking,
                      onAdd: _addInvite,
                      onChanged: (_) {
                        if (_idError != null) setState(() => _idError = null);
                      },
                    ),
                    const SizedBox(height: Wf.s4),
                    TeamSeats(taken: 1, pending: _invites.length),
                    const SizedBox(height: Wf.s2),
                    Text(
                      'Players: ${_invites.length + 1} / ${Team.maxSize} '
                      '(you + invites)',
                      style: text.bodySmall?.copyWith(color: Wf.muted),
                    ),
                    AnimatedSize(
                      duration: Wf.motion(context, Wf.smooth),
                      curve: Wf.curve,
                      alignment: Alignment.topCenter,
                      child: _invites.isEmpty
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.only(top: Wf.s3),
                              child: Wrap(
                                spacing: Wf.s2,
                                runSpacing: Wf.s2,
                                children: [
                                  for (final id in _invites)
                                    InputChip(
                                      label: Text(
                                        _names[id] == null
                                            ? id
                                            : '${_names[id]} · $id',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      onDeleted: _busy
                                          ? null
                                          : () => setState(
                                              () => _invites.remove(id),
                                            ),
                                    ),
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Wf.s6),
            WfPressable(
              enabled: !_busy,
              child: FilledButton(
                onPressed: _busy ? null : _create,
                style: hasInvites
                    ? FilledButton.styleFrom(
                        backgroundColor: Wf.fill,
                        foregroundColor: Wf.ink,
                      )
                    : null,
                child: _busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Create team'),
              ),
            ),
            const SizedBox(height: Wf.s2),
          ],
        ),
      ),
    );
  }
}
