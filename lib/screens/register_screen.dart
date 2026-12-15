import '../services/register_service.dart';
import 'login_screen.dart';

import 'package:flutter/material.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() =>
      _RegisterScreenState();
}

class _RegisterScreenState
    extends State<RegisterScreen> {

  final TextEditingController
      nameController =
          TextEditingController();

  final TextEditingController
      phoneController =
          TextEditingController();

  final TextEditingController
      emailController =
          TextEditingController();

  final TextEditingController
      addressController =
          TextEditingController();

  final TextEditingController
      passwordController =
          TextEditingController();

  bool obscurePassword = true;

  bool isLoading = false;

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    addressController.dispose();
    passwordController.dispose();
    super.dispose();
  }

Future<void> register() async {

  if (nameController.text.trim().isEmpty ||
      phoneController.text.trim().isEmpty ||
      emailController.text.trim().isEmpty ||
      addressController.text.trim().isEmpty ||
      passwordController.text.trim().isEmpty) {

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'All fields are required',
        ),
      ),
    );

    return;
  }

  setState(() {
    isLoading = true;
  });

  final success =
      await RegisterService().register(
    fullName: nameController.text.trim(),
    phoneNumber:
        phoneController.text.trim(),
    email: emailController.text.trim(),
    homeAddress:
        addressController.text.trim(),
    password:
        passwordController.text.trim(),
  );

  setState(() {
    isLoading = false;
  });

  if (!mounted) return;

  if (success) {

    ScaffoldMessenger.of(context)
        .showSnackBar(
      const SnackBar(
        content: Text(
          'Registration successful',
        ),
      ),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const LoginScreen(),
      ),
    );

  } else {

    ScaffoldMessenger.of(context)
        .showSnackBar(
      const SnackBar(
        content: Text(
          'Registration failed',
        ),
      ),
    );
  }
}

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Passenger Registration',
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [

            TextField(
              controller: nameController,
              decoration:
                  const InputDecoration(
                labelText: 'Full Name',
                border:
                    OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller:
                  phoneController,
              decoration:
                  const InputDecoration(
                labelText:
                    'Phone Number',
                border:
                    OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller:
                  emailController,
              decoration:
                  const InputDecoration(
                labelText: 'Email',
                border:
                    OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller:
                  addressController,
              decoration:
                  const InputDecoration(
                labelText:
                    'Home Address',
                border:
                    OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller:
                  passwordController,
              obscureText:
                  obscurePassword,
              decoration:
                  InputDecoration(
                labelText: 'Password',
                border:
                    const OutlineInputBorder(),
                suffixIcon:
                    IconButton(
                  icon: Icon(
                    obscurePassword
                        ? Icons.visibility
                        : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() {
                      obscurePassword =
                          !obscurePassword;
                    });
                  },
                ),
              ),
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
  onPressed:
      isLoading
          ? null
          : register,
  child: isLoading
      ? const CircularProgressIndicator()
      : const Text(
          'REGISTER',
        ),
),
            ),
          ],
        ),
      ),
    );
  }
}