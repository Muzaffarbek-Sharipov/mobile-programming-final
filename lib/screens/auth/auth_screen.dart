import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/data.dart';
import '../../providers/providers.dart';
import '../dashboard/wireframe_style.dart';
import 'contact_field.dart';
import 'validators.dart';

const faculties = [
  'Computer Science',
  'Software Engineering',
  'Mathematics',
  'Physics',
  'Economics',
  'Business Administration',
  'Other',
];

enum _Mode { login, signup }

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _studentId = TextEditingController();
  final _contact = TextEditingController();
  final _password = TextEditingController();

  var _mode = _Mode.login;
  var _contactType = ContactType.telegram;
  String? _faculty;
  var _hidePassword = true;
  var _busy = false;

  bool get _signUp => _mode == _Mode.signup;

  @override
  void dispose() {
    _name.dispose();
    _studentId.dispose();
    _contact.dispose();
    _password.dispose();
    super.dispose();
  }

  void _setMode(_Mode mode) {
    // reset() clears the error messages but also the fields, keep what
    // was already typed
    final id = _studentId.text;
    final password = _password.text;
    setState(() => _mode = mode);
    _formKey.currentState?.reset();
    _studentId.text = id;
    _password.text = password;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);
    final auth = ref.read(authProvider.notifier);
    try {
      final user = _signUp
          ? await auth.signUp(
              name: _name.text,
              faculty: _faculty!,
              studentId: _studentId.text,
              contact: _contact.text,
              password: _password.text,
            )
          : await auth.signIn(_studentId.text.trim(), _password.text);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        user.isCoordinator ? AppRoutes.dashboard : AppRoutes.home,
        (_) => false,
      );
    } on RepositoryException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return WfTheme(
      child: Scaffold(
        // page colour below; the blue header scrolls with the form
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(gradient: Wf.heroGradient),
                child: Padding(
                  // room for the sheet's rounded top to overlap
                  padding: const EdgeInsets.only(bottom: 28),
                  child: _Hero(signUp: _signUp),
                ),
              ),
              // the form slides up over the blue header once, on open
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Wf.motion(context, const Duration(milliseconds: 560)),
                curve: Wf.curve,
                builder: (_, t, child) => Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, (1 - t) * 48 - 28),
                    child: child,
                  ),
                ),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Wf.page,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Builder(builder: _buildForm),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<_Mode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: _Mode.login, label: Text('Log in')),
              ButtonSegment(value: _Mode.signup, label: Text('Sign up')),
            ],
            selected: {_mode},
            onSelectionChanged: _busy ? null : (s) => _setMode(s.first),
          ),
          const SizedBox(height: 24),
          if (_signUp) ...[
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Full name'),
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: Validators.name,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _faculty,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Faculty'),
              items: [
                for (final f in faculties)
                  DropdownMenuItem(value: f, child: Text(f)),
              ],
              onChanged: (v) => setState(() => _faculty = v),
              validator: Validators.faculty,
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _studentId,
            decoration: const InputDecoration(
              labelText: 'Student ID',
              hintText: '240412',
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            textInputAction: TextInputAction.next,
            validator: Validators.studentId,
          ),
          const SizedBox(height: 12),
          if (_signUp) ...[
            ContactField(
              controller: _contact,
              type: _contactType,
              onTypeChanged: (t) => setState(() {
                _contactType = t;
                _contact.clear();
              }),
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _password,
            obscureText: _hidePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: _signUp ? 'At least 6 characters' : null,
              suffixIcon: IconButton(
                tooltip: _hidePassword ? 'Show password' : 'Hide password',
                icon: Icon(
                  _hidePassword ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () => setState(() => _hidePassword = !_hidePassword),
              ),
            ),
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _busy ? null : _submit(),
            validator: Validators.password,
          ),
          const SizedBox(height: 24),
          WfPressable(
            enabled: !_busy,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_signUp ? 'Create account' : 'Log in'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.signUp});

  final bool signUp;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ClipRect(
      child: Stack(
        children: [
          // the tile pattern in the corner, as if seen up close
          const Positioned(
            right: -70,
            top: -40,
            child: WfPattern(size: 300, opacity: 0.1),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
              // same column as the form below, so they line up on wide screens
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 420,
                    minWidth: 420,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WfLogo(size: 52),
                      const SizedBox(height: 20),
                      Text(
                        'Zakovat Club',
                        style: text.headlineLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      AnimatedSwitcher(
                        duration: Wf.motion(context, Wf.smooth),
                        child: Text(
                          signUp
                              ? 'Set up your profile once, use it for every game.'
                              : 'Log in with your student ID.',
                          key: ValueKey(signUp),
                          style: text.bodyLarge?.copyWith(
                            color: const Color(0xFFC9D5F5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
