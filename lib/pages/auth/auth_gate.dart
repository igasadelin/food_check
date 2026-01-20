import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../root/root_page.dart';
import 'login_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          // user logat -> layout cu bottom nav
          return const RootPage();
        }

        return const LoginPage();
      },
    );
  }
}
