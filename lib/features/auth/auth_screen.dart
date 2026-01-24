import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isSignIn = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirm = _confirmController.text.trim();
    final auth = FirebaseAuth.instance;
    final firestore = FirebaseFirestore.instance;

    if (email.isEmpty || password.isEmpty) {
      _showError('Enter your email and password.');
      return;
    }
    if (!_isSignIn && password != confirm) {
      _showError('Passwords do not match.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      if (_isSignIn) {
        final userCredential = await auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        final uid = userCredential.user?.uid;
        if (uid == null) {
          _showError('Login failed. Please try again.');
          await auth.signOut();
          return;
        }
        final doc = await firestore.collection('users').doc(uid).get();
        if (!doc.exists) {
          _showError('User not registered in database');
          await auth.signOut();
        }
      } else {
        final userCredential = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        final uid = userCredential.user?.uid;
        if (uid == null) {
          _showError('Signup failed. Please try again.');
          await auth.signOut();
          return;
        }
        final balance = 1000 + Random().nextInt(100000 - 1000 + 1);
        await firestore.collection('users').doc(uid).set({
          'email': email,
          'balance': balance,
          'created_at': FieldValue.serverTimestamp(),
        });
      }
    } on FirebaseAuthException catch (error) {
      _showError(error.message ?? 'Authentication failed.');
    } catch (_) {
      _showError('Something went wrong. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Spendception',
                  style: theme.textTheme.headlineLarge,
                  textAlign: TextAlign.left,
                ),
                const SizedBox(height: 8),
                Text(
                  _isSignIn
                      ? 'Sign in to sync your spending insights across devices.'
                      : 'Create an account to start tracking with Spendception.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'you@example.com',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  textInputAction:
                      _isSignIn ? TextInputAction.done : TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                  ),
                ),
                if (!_isSignIn) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _confirmController,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Confirm password',
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isSignIn ? 'Sign in' : 'Create account'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () => setState(() => _isSignIn = !_isSignIn),
                  child: Text(
                    _isSignIn
                        ? 'New here? Create an account'
                        : 'Already have an account? Sign in',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
