import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/session_service.dart';
import 'package:medico/features/admin/screens/admin_dashboard_screen.dart';
import 'package:medico/features/auth/screens/welcome_screen.dart';
import 'package:medico/features/doctor/screens/doctor_dashboard_screen.dart';
import 'package:medico/features/patient/screens/patient_home_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Stream<User?> _userStream = FirebaseAuth.instance.userChanges();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _userStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Unable to load your session. Restart the app.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          return const WelcomeScreen();
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('suspended')
              .doc(user.uid)
              .snapshots(),
          builder: (context, status) {
            if (status.hasError || status.data?.exists == true) {
              return Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        status.hasError
                            ? 'Account check unavailable'
                            : 'Account suspended. Contact the clinic.',
                      ),
                      TextButton(
                        onPressed: signOut,
                        child: const Text('Sign out'),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (!status.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return FutureBuilder<IdTokenResult>(
              future: user.getIdTokenResult(),
              builder: (_, token) {
                if (token.hasError) {
                  return const Scaffold(
                    body: Center(
                      child: TextButton(
                        onPressed: signOut,
                        child: Text('Session unavailable. Sign out'),
                      ),
                    ),
                  );
                }
                if (!token.hasData) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                if (token.data!.claims?['admin'] == true) {
                  return const AdminDashboardScreen();
                }
                return _AccountRouter(key: ValueKey(user.uid), user: user);
              },
            );
          },
        );
      },
    );
  }
}

class _AccountRouter extends StatefulWidget {
  const _AccountRouter({super.key, required this.user});

  final User user;

  @override
  State<_AccountRouter> createState() => _AccountRouterState();
}

class _AccountRouterState extends State<_AccountRouter> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _doctorStream;
  bool _signingOut = false;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  void _loadRole() {
    _doctorStream = FirebaseFirestore.instance
        .collection('doctors')
        .where('userId', isEqualTo: widget.user.uid)
        .limit(2)
        .snapshots();
  }

  Future<void> _signOut() async {
    if (_signingOut) return;

    setState(() => _signingOut = true);

    try {
      await signOut();
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not sign out. Please try again.')),
      );
    } finally {
      if (mounted) {
        setState(() => _signingOut = false);
      }
    }
  }

  Widget _errorPage(String message) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 44),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => setState(_loadRole),
                child: const Text('Try again'),
              ),
              TextButton(
                onPressed: _signingOut ? null : _signOut,
                child: Text(_signingOut ? 'Signing out…' : 'Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _doctorStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorPage(
            'We could not open your account. '
            'Check your connection and try again.',
          );
        }

        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final doctors = snapshot.data!.docs;

        if (doctors.length > 1) {
          return _errorPage(
            'This account is linked to more than one doctor profile. '
            'Please contact the clinic to resolve this.',
          );
        }

        if (doctors.isEmpty) {
          return PatientHomeScreen(
            key: ValueKey(widget.user.uid),
            user: widget.user,
          );
        }

        final document = doctors.first;
        final data = document.data();
        final name = data['name'];

        return DoctorDashboardScreen(
          key: ValueKey(document.id),
          doctorId: document.id,
          doctorName: name is String && name.trim().isNotEmpty
              ? name.trim()
              : 'Doctor',
          isDemo: data['isDemo'] == true,
        );
      },
    );
  }
}
