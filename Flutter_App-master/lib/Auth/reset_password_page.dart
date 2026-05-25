import 'package:flutter/material.dart';

class ResetPasswordPage extends StatefulWidget {
  final String email;

  const ResetPasswordPage({super.key, required this.email});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final passwordController = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    passwordController.dispose();
    super.dispose();
  }

  void resetPassword() async {
    final password = passwordController.text.trim();
    if (password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Enter your new password")));
      return;
    }

    setState(() => loading = true);

    // هنا تعمل تحديث الباسورد في قاعدة بياناتك
    // مثال:
    // await updatePasswordInDB(widget.email, password);

    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Password reset successfully")));

    setState(() => loading = false);

    Navigator.popUntil(context, (route) => route.isFirst); // ترجع للـ login
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Reset Password")),
      body: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          children: [
            const SizedBox(height: 50),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: "New Password",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : resetPassword,
                child: loading
                    ? const CircularProgressIndicator(
                  color: Colors.white,
                )
                    : const Text("Reset Password"),
              ),
            )
          ],
        ),
      ),
    );
  }
}
