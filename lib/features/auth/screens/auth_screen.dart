import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/features/auth/screens/reset_password_screen.dart';
import 'package:medico/features/doctor/screens/doctor_application_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.isSignUp = false, this.apply = false});

  final bool isSignUp, apply;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late bool _isSignUp;

  bool _hidePassword = true;
  bool _isLoading = false;

  User? _authenticatedUser;
  String? _profileName;

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.isSignUp;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _switchMode() {
    if (_isLoading || _authenticatedUser != null) return;

    FocusScope.of(context).unfocus();
    _formKey.currentState?.reset();
    _passwordController.clear();

    setState(() {
      _isSignUp = !_isSignUp;
      _hidePassword = true;
    });
  }

  String? _validName(String? value) {
    final name = value?.trim() ?? '';

    if (name.isEmpty || name.length > 100) {
      return null;
    }

    return name;
  }

  Future<String?> _askForName() async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    try {
      return await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Complete your profile'),
            content: Form(
              key: formKey,
              child: TextFormField(
                controller: controller,
                autofocus: true,
                maxLength: 100,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  hintText: 'Enter your name',
                ),
                validator: (value) {
                  return _validName(value) == null
                      ? 'Enter a name between 1 and 100 characters.'
                      : null;
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  if (formKey.currentState?.validate() ?? false) {
                    Navigator.pop(dialogContext, controller.text.trim());
                  }
                },
                child: const Text('Save name'),
              ),
            ],
          );
        },
      );
    } finally {
      // Allow the dialog to finish closing before disposing its controller.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.dispose();
      });
    }
  }

  Future<bool> _saveProfile(User user) async {
    final reference = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);

    // Use the server so an offline cache miss cannot overwrite a profile.
    final snapshot = await reference.get(
      const GetOptions(source: Source.server),
    );

    final existingName = _validName(
      snapshot.data()?['name'] is String
          ? snapshot.data()!['name'] as String
          : null,
    );

    String? name =
        existingName ??
        _validName(_profileName) ??
        _validName(user.displayName);

    if (name == null) {
      if (!mounted) return false;
      name = await _askForName();

      if (name == null) return false;
    }

    _profileName = name;
    final savedName = name;

    await FirebaseFirestore.instance.runTransaction<void>((transaction) async {
      final current = await transaction.get(reference);

      if (!current.exists) {
        transaction.set(reference, {
          'name': savedName,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        final currentName = current.data()?['name'];
        final hasName =
            currentName is String && _validName(currentName) != null;

        // Keep an existing profile name instead of overwriting it on login.
        if (!hasName) {
          transaction.update(reference, {
            'name': savedName,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
    });

    // Keep the existing Home screen displayName in sync where possible.
    if (user.displayName?.trim() != savedName) {
      try {
        await user.updateDisplayName(savedName);
      } catch (_) {
        _showMessage(
          'Your profile was saved. The Home greeting may update '
          'on your next sign-in.',
        );
      }
    }

    return true;
  }

  Future<void> _submit() async {
    if (_isLoading) return;

    if (_authenticatedUser == null &&
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      User? user = _authenticatedUser;

      if (user == null) {
        final email = _emailController.text.trim();
        final password = _passwordController.text;

        final UserCredential credential;

        if (_isSignUp) {
          _profileName = _nameController.text.trim();

          credential = await FirebaseAuth.instance
              .createUserWithEmailAndPassword(email: email, password: password);
        } else {
          credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
        }

        user = credential.user;

        if (user == null) {
          throw StateError('No authenticated user was returned.');
        }

        _authenticatedUser = user;
        _passwordController.clear();

        if (mounted) setState(() {});
      }

      final saved = await _saveProfile(user);

      if (!mounted) return;

      if (!saved) {
        _showMessage(
          'You are signed in. Tap Retry profile setup to save your name.',
        );
        return;
      }

      final nav = Navigator.of(context);
      final showApplication = widget.apply && _isSignUp;
      nav.popUntil((route) => route.isFirst);
      if (showApplication) {
        nav.push(
          MaterialPageRoute(builder: (_) => const DoctorApplicationScreen()),
        );
      }
    } on FirebaseAuthException catch (error) {
      final message = switch (error.code) {
        'email-already-in-use' =>
          'This email is already registered. Please sign in.',
        'invalid-email' => 'Please enter a valid email address.',
        'weak-password' => 'Please choose a stronger password.',
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Email or password is incorrect.',
        'user-disabled' => 'This account has been disabled.',
        'network-request-failed' =>
          'Check your internet connection and try again.',
        'too-many-requests' => 'Too many attempts. Please wait and try again.',
        'operation-not-allowed' => 'Email sign-in is temporarily unavailable.',
        _ => 'Authentication failed. Please try again.',
      };

      _showMessage(message);
    } on FirebaseException catch (error) {
      _showMessage(
        error.code == 'permission-denied'
            ? 'You are signed in, but profile access was denied. '
                  'Please contact the clinic if this continues.'
            : 'You are signed in, but your profile could not be saved '
                  '(${error.code}). Check your connection and retry.',
      );
    } catch (_) {
      _showMessage(
        _authenticatedUser == null
            ? 'Something went wrong. Please try again.'
            : 'You are signed in. Tap Retry profile setup to continue.',
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _cancelSetup() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      setState(() {
        _authenticatedUser = null;
        _profileName = null;
      });
    } catch (_) {
      _showMessage('Could not sign out. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  InputDecoration _decoration(
    String label,
    IconData icon, {
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: label,
      hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
      prefixIcon: MedicoIcon(
        icon == Icons.lock_outline
            ? MedicoGlyph.shieldMuted
            : MedicoGlyph.personMuted,
        size: 20,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.teal, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingUp = _authenticatedUser != null;
    final fieldsEnabled = !_isLoading && !settingUp;

    return PopScope(
      canPop: !_isLoading && !settingUp,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !_isLoading && !settingUp,
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Image.asset(
                          'assets/images/medico-logo.png',
                          width: 142,
                          height: 53,
                          fit: BoxFit.contain,
                        ),
                      ),
                      if (!_isSignUp)
                        Center(
                          child: Image.asset(
                            'assets/images/medical-kit-3d.png',
                            height: 155,
                            excludeFromSemantics: true,
                          ),
                        ),
                      const SizedBox(height: 32),
                      Text(
                        settingUp
                            ? 'Complete your profile'
                            : _isSignUp
                            ? 'Let’s get you started'
                            : 'Welcome back',
                        style: const TextStyle(
                          fontSize: 30,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        settingUp
                            ? 'You are signed in. Save your name '
                                  'to finish setting up your profile.'
                            : _isSignUp
                            ? widget.apply
                                  ? 'Create your account to apply as a doctor.'
                                  : 'Create your account to book trusted care.'
                            : 'Sign in to continue your care journey.',
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.6,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 32),
                      if (!settingUp) ...[
                        if (_isSignUp) ...[
                          const _FieldLabel('Full name'),
                          TextFormField(
                            key: const ValueKey('name'),
                            controller: _nameController,
                            enabled: fieldsEnabled,
                            maxLength: 100,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.name],
                            decoration: _decoration(
                              'Your full name',
                              Icons.person_outline,
                            ),
                            validator: (value) {
                              return _validName(value) == null
                                  ? 'Enter a name between 1 and 100 characters.'
                                  : null;
                            },
                          ),
                          const SizedBox(height: 18),
                        ],
                        const _FieldLabel('Email address'),
                        TextFormField(
                          key: const ValueKey('email'),
                          controller: _emailController,
                          enabled: fieldsEnabled,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          enableSuggestions: false,
                          autofillHints: const [AutofillHints.email],
                          decoration: _decoration(
                            'you@example.com',
                            Icons.mail_outline,
                          ),
                          validator: (value) {
                            final email = value?.trim() ?? '';

                            if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(email)) {
                              return 'Please enter a valid email address.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 18),
                        const _FieldLabel('Password'),
                        TextFormField(
                          key: const ValueKey('password'),
                          controller: _passwordController,
                          enabled: fieldsEnabled,
                          obscureText: _hidePassword,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: _isSignUp
                              ? TextInputAction.next
                              : TextInputAction.done,
                          onFieldSubmitted: _isSignUp ? null : (_) => _submit(),
                          decoration: _decoration(
                            _isSignUp
                                ? 'Create a password'
                                : 'Enter your password',
                            Icons.lock_outline,
                            suffixIcon: IconButton(
                              tooltip: _hidePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              onPressed: fieldsEnabled
                                  ? () {
                                      setState(() {
                                        _hidePassword = !_hidePassword;
                                      });
                                    }
                                  : null,
                              icon: _hidePassword
                                  ? const MedicoIcon(MedicoGlyph.eye)
                                  : const Icon(Icons.visibility_off_outlined),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your password.';
                            }

                            if (_isSignUp && value.length < 8) {
                              return 'Use at least 8 characters.';
                            }

                            return null;
                          },
                        ),
                        if (_isSignUp) ...[
                          const SizedBox(height: 18),
                          const _FieldLabel('Confirm password'),
                          TextFormField(
                            key: const ValueKey('confirmPassword'),
                            enabled: fieldsEnabled,
                            obscureText: true,
                            autocorrect: false,
                            enableSuggestions: false,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: _decoration(
                              'Re-enter your password',
                              Icons.lock_outline,
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please confirm your password.';
                              }
                              return value == _passwordController.text
                                  ? null
                                  : 'Passwords do not match.';
                            },
                          ),
                        ] else
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const ResetPasswordScreen(),
                                      ),
                                    ),
                              child: const Text('Forgot password?'),
                            ),
                          ),
                        const SizedBox(height: 20),
                      ],
                      ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            : Text(
                                settingUp
                                    ? 'Retry profile setup'
                                    : _isSignUp
                                    ? 'Create account'
                                    : 'Sign in',
                              ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: settingUp
                            ? TextButton(
                                onPressed: _isLoading ? null : _cancelSetup,
                                child: const Text('Sign out'),
                              )
                            : Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    _isSignUp
                                        ? 'Already have an account?'
                                        : 'New to Medico?',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _isLoading ? null : _switchMode,
                                    child: Text(
                                      _isSignUp ? 'Sign in' : 'Create account',
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    ),
  );
}
