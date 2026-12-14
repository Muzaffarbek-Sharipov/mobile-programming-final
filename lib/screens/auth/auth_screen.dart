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
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Builder(builder: _buildForm),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Zakovat Club',
            style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            _signUp
                ? 'Set up your profile once, use it for every game.'
                : 'Log in with your student ID.',
            style: text.bodyMedium?.copyWith(color: Wf.muted),
          ),
          const SizedBox(height: 24),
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
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_signUp ? 'Create account' : 'Log in'),
          ),
        ],
      ),
    );
  }
}
