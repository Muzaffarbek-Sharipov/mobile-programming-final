import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../auth/contact_field.dart';
import '../dashboard/wireframe_style.dart';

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
          AsyncError() => const Center(
            child: Text("Couldn't load your profile"),
          ),
          AsyncData() => const _SignedOut(),
          _ => const Center(child: CircularProgressIndicator()),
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
    final initials = user.name
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0])
        .join()
        .toUpperCase();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Wf.fill,
                  foregroundColor: Wf.ink,
                  child: Text(initials, style: text.titleMedium),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      WfBadge(
                        user.isCoordinator ? 'Coordinator' : 'Student',
                        dark: user.isCoordinator,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Student ID'),
                subtitle: Text(user.studentId),
              ),
              ListTile(
                leading: const Icon(Icons.school_outlined),
                title: const Text('Faculty'),
                subtitle: Text(user.faculty),
              ),
              ListTile(
                leading: const Icon(Icons.alternate_email),
                title: const Text('Contact'),
                subtitle: Text(user.contact),
                trailing: IconButton(
                  tooltip: 'Edit contact',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => WfTheme(
                      child: _EditContactSheet(contact: user.contact),
                    ),
                  ),
                ),
              ),
              if (!user.isCoordinator)
                ListTile(
                  leading: const Icon(Icons.groups_outlined),
                  title: const Text('Team'),
                  subtitle: Text(team?.name ?? 'No team yet'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pushNamed(context, AppRoutes.team),
                ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        WfButton(
          'Log out',
          icon: Icons.logout,
          onPressed: () => _logOut(context, ref),
        ),
      ],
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
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Edit contact', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            ContactField(
              controller: _contact,
              type: _type,
              onTypeChanged: (t) => setState(() {
                _type = t;
                _contact.clear();
              }),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: const Text('Save'),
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("You're not logged in"),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.auth,
                (_) => false,
              ),
              child: const Text('Log in'),
            ),
          ],
        ),
      ),
    );
  }
}
