import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../auth/contact_field.dart';
import '../../widgets/state_views.dart';
import '../dashboard/wireframe_style.dart';
import '../team/initials_avatar.dart';
import 'danger_button.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    return WfTheme(
      child: Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: switch (auth) {
          AsyncData(value: final AppUser user) => _ProfileBody(user: user),
          AsyncError() => const EmptyState(
            icon: Icons.cloud_off_rounded,
            art: WfArtwork.offline,
            message: "Couldn't load your profile",
          ),
          AsyncData() => const _SignedOut(),
          _ => const Center(child: CircularProgressIndicator.adaptive()),
        },
      ),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  const _ProfileBody({required this.user});

  final AppUser user;

  Future<void> _logOut(BuildContext context, WidgetRef ref) async {
    final navigator = Navigator.of(context);
    await ref.read(authProvider.notifier).signOut();
    navigator.pushNamedAndRemoveUntil(AppRoutes.auth, (_) => false);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final team = ref.watch(myTeamProvider);
    const divider = Divider(indent: Wf.s4 + 40 + Wf.s4, endIndent: Wf.s4);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(Wf.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WfReveal(
            child: WfHero(
              padding: const EdgeInsets.fromLTRB(Wf.s5, Wf.s6, Wf.s5, Wf.s6),
              child: Column(
                children: [
                  // soft white halo around the avatar
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(Wf.s1 + 2),
                      child: InitialsAvatar(user.name, size: 72),
                    ),
                  ),
                  const SizedBox(height: Wf.s4),
                  Text(
                    user.name,
                    textAlign: TextAlign.center,
                    style: text.headlineSmall?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: Wf.s2),
                  WfBadge(
                    user.isCoordinator ? 'Coordinator' : 'Student',
                    // a white pill reads on the dark card for both roles
                    onGrey: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Wf.s5),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Wf.s1),
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.badge_rounded,
                    label: 'Student ID',
                    value: user.studentId,
                  ),
                  divider,
                  _InfoRow(
                    icon: Icons.school_rounded,
                    label: 'Faculty',
                    value: user.faculty,
                  ),
                  divider,
                  _InfoRow(
                    icon: ContactType.of(user.contact) == ContactType.phone
                        ? Icons.phone_rounded
                        : Icons.alternate_email_rounded,
                    label: 'Contact',
                    value: user.contact,
                    trailing: IconButton(
                      tooltip: 'Edit contact',
                      color: Wf.muted,
                      icon: const Icon(Icons.edit_rounded),
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => WfTheme(
                          child: _EditContactSheet(contact: user.contact),
                        ),
                      ),
                    ),
                  ),
                  if (!user.isCoordinator) ...[
                    divider,
                    _InfoRow(
                      icon: Icons.groups_rounded,
                      label: 'Team',
                      value: team?.name ?? 'No team yet',
                      trailing: const Padding(
                        padding: EdgeInsets.only(right: Wf.s3),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          color: Wf.muted,
                        ),
                      ),
                      onTap: () => Navigator.pushNamed(context, AppRoutes.team),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: Wf.s8),
          DangerButton('Log out', onPressed: () => _logOut(context, ref)),
          const SizedBox(height: Wf.s2),
        ],
      ),
    );
  }
}

/// Icon tile, a small grey label and the value under it.
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: EdgeInsets.only(
        left: Wf.s4,
        right: trailing == null ? Wf.s4 : Wf.s1,
      ),
      minVerticalPadding: Wf.s3,
      leading: WfIconTile(icon),
      title: Text(label),
      titleTextStyle: text.bodySmall?.copyWith(color: Wf.muted),
      subtitle: Text(value),
      subtitleTextStyle: text.titleMedium?.copyWith(color: Wf.ink),
      trailing: trailing,
      onTap: onTap,
    );
  }
}

class _EditContactSheet extends ConsumerStatefulWidget {
  const _EditContactSheet({required this.contact});

  final String contact;

  @override
  ConsumerState<_EditContactSheet> createState() => _EditContactSheetState();
}

class _EditContactSheetState extends ConsumerState<_EditContactSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _contact = TextEditingController(text: widget.contact);
  late var _type = ContactType.of(widget.contact);
  var _busy = false;

  @override
  void dispose() {
    _contact.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref.read(authProvider.notifier).updateContact(_contact.text);
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Contact updated')));
    } on RepositoryException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // keep the field above the keyboard
      padding: EdgeInsets.fromLTRB(
        Wf.s5,
        0,
        Wf.s5,
        Wf.s5 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Edit contact', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Wf.s4),
            ContactField(
              controller: _contact,
              type: _type,
              onTypeChanged: (t) => setState(() {
                _type = t;
                _contact.clear();
              }),
            ),
            const SizedBox(height: Wf.s5),
            WfPressable(
              enabled: !_busy,
              child: FilledButton(
                onPressed: _busy ? null : _save,
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignedOut extends StatelessWidget {
  const _SignedOut();

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.person_rounded,
      message: "You're not logged in",
      action: WfPressable(
        child: FilledButton(
          onPressed: () => Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.auth,
            (_) => false,
          ),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: Wf.s8),
          ),
          child: const Text('Log in'),
        ),
      ),
    );
  }
}
