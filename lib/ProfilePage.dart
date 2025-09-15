import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfilePage extends StatefulWidget
{
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
{
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  User? user;

  @override
  void initState()
  {
    super.initState();
    user = FirebaseAuth.instance.currentUser;
    if (user?.displayName != null && user!.displayName!.contains(" ")) {
      final parts = user!.displayName!.split(" ");
      _firstNameController.text = parts[0];
      _lastNameController.text = parts.sublist(1).join(" ");
    } else {
      _firstNameController.text = user?.displayName ?? '';
      _lastNameController.text = '';
    }
    _emailController.text = user?.email ?? '';
  }

  Future<String?> _promptPassword() async
  {
    final passwordController = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Re-enter password'),
        content: TextField(
          controller: passwordController,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(passwordController.text),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    return password;
  }

  Future<void> _reauthenticate() async
  {
    final password = await _promptPassword();
    if (password == null || password.isEmpty) {
      throw FirebaseAuthException(
        code: 'cancelled',
        message: 'User cancelled reauthentication',
      );
    }
    final credential = EmailAuthProvider.credential(
      email: user!.email!,
      password: password,
    );
    await user!.reauthenticateWithCredential(credential);
  }

  Future<void> _updateProfile() async
  {
    try
    {
      if (user != null)
      {
        final fullName =
            "${_firstNameController.text.trim()} ${_lastNameController.text.trim()}";
        await user!.updateDisplayName(fullName);

        if (_emailController.text.trim() != user!.email)
        {
          try
          {
            await user!.updateEmail(_emailController.text.trim());
          } on FirebaseAuthException catch (e)
          {
            if (e.code == 'requires-recent-login')
            {
              await _reauthenticate();
              await user!.updateEmail(_emailController.text.trim());
            } else {
              rethrow;
            }
          }
        }

        await user!.reload();
        user = FirebaseAuth.instance.currentUser;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully')),
        );
        setState(() {});
      }
    } on FirebaseAuthException catch (e)
    {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Error updating profile')),
      );
    }
  }

  Future<void> _changePassword() async
  {
    try
    {
      if (user != null && user!.email != null)
      {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: user!.email!);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password reset email sent')),
        );
      }
    } on FirebaseAuthException catch (e)
    {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Error sending reset email')),
      );
    }
  }

  Future<void> _deleteAccount() async
  {
    if (user == null || user!.email == null) return;

    try
    {
      await user!.delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account deleted successfully')),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e)
    {
      if (e.code == "requires-recent-login")
      {
        try
        {
          await _reauthenticate();
          await user!.delete();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Account deleted successfully')),
          );
          Navigator.of(context).popUntil((route) => route.isFirst);
        } on FirebaseAuthException catch (e)
        {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message ?? 'Error deleting account')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Error deleting account')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context)
  {
    return Scaffold(
      appBar: AppBar(title: const Text("My Profile")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _firstNameController,
              decoration: const InputDecoration(labelText: 'First Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _lastNameController,
              decoration: const InputDecoration(labelText: 'Last Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _updateProfile,
              child: const Text("Save"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _changePassword,
              child: const Text("Change Password"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _deleteAccount,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text("Delete Account"),
            ),
          ],
        ),
      ),
    );
  }
}
