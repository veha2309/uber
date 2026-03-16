import "package:flutter/material.dart";
import "package:firebase_auth/firebase_auth.dart";
import "package:uber/GlobalComponents/uber_app_bar.dart";
import "package:uber/Screens/Authentication/signin_screen.dart";
import "package:uber/Screens/Authentication/sessions_manager.dart";
import "package:uber/Screens/HomeScreen/home_screen.dart";

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  int _currentStep = 0;
  bool _loading = false;

  final _emailKey = GlobalKey<FormState>();
  final _personalKey = GlobalKey<FormState>();
  final _passwordKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _showPassword = false;
  bool _showConfirmPassword = false;

  @override
  void dispose() {
    _emailController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // Future<void> _next() async {
  //   final keys = [_emailKey, _personalKey, _passwordKey];
  //   if (!keys[_currentStep].currentState!.validate()) return;

  //   if (_currentStep < 2) {
  //     setState(() => _currentStep++);
  //   } else {
  //     await _submit();
  //   }
  // }

Future<void> _next() async {
  final keys = [_emailKey, _personalKey, _passwordKey];

  if (!keys[_currentStep].currentState!.validate()) return;

  // STEP 1 → CHECK EMAIL
  if (_currentStep == 0) {
    setState(() => _loading = true);

    try {
      final methods = await FirebaseAuth.instance
          .fetchSignInMethodsForEmail(_emailController.text.trim());

      if (methods.isNotEmpty) {
        setState(() {
          _loading = false;
          _currentStep = 0;
        });

        _showEmailExistsDialog();
        return;
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error checking email")),
      );
    }

    setState(() => _loading = false);
  }

  if (_currentStep < 2) {
    setState(() => _currentStep++);
  } else {
    await _submit();
  }
}
  void _back() {
    if (_currentStep > 0) setState(() => _currentStep--);
  }

  void _showEmailExistsDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text("Email already in use",
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text(
            "This email is already registered. Use a different email or sign in instead."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: Colors.black),
            child: const Text("Use another email"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const SignInScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text("Sign in"),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      await credential.user?.updateDisplayName(
          "${_firstNameController.text.trim()} ${_lastNameController.text.trim()}"
              .trim());

      await SessionsManager.saveSession(
          "firebase_token", credential.user?.uid ?? "");

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => false, // Clears the navigation stack preventing issues
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      if (e.code == 'email-already-in-use') {
        setState(() => _currentStep = 0);
        _showEmailExistsDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "Registration failed")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("An error occurred: $e")),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _fieldDecoration(String label, {Widget? suffix}) =>
      InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(10))),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: Colors.black, width: 2),
        ),
        floatingLabelStyle: const TextStyle(color: Colors.black),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        suffixIcon: suffix,
      );

  Widget _stepLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Text(text,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      );

  Widget _buildProgressIndicator() => Padding(
        padding: const EdgeInsets.only(bottom: 28),
        child: Row(
          children: List.generate(3, (i) {
            final isActive = i <= _currentStep;
            return Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                height: 4,
                decoration: BoxDecoration(
                  color: isActive ? Colors.black : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }),
        ),
      );

  Widget _buildEmailStep() => Form(
        key: _emailKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _stepLabel("What's your email?"),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: _fieldDecoration("Email"),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return "Email is required";
                if (!v.contains("@")) return "Enter a valid email";
                return null;
              },
            ),
          ],
        ),
      );

  Widget _buildPersonalStep() => Form(
        key: _personalKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _stepLabel("Personal details"),
            TextFormField(
              controller: _firstNameController,
              textCapitalization: TextCapitalization.words,
              decoration: _fieldDecoration("First name *"),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? "First name is required" : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _lastNameController,
              textCapitalization: TextCapitalization.words,
              decoration: _fieldDecoration("Last name (optional)"),
            ),
          ],
        ),
      );

  Widget _buildPasswordStep() => Form(
        key: _passwordKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _stepLabel("Create a password"),
            TextFormField(
              controller: _passwordController,
              obscureText: !_showPassword,
              decoration: _fieldDecoration(
                "Password",
                suffix: IconButton(
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Icon(
                      _showPassword ? Icons.visibility_off : Icons.visibility,
                      key: ValueKey(_showPassword),
                      color: Colors.grey,
                    ),
                  ),
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return "Password is required";
                if (v.length < 6) return "Minimum 6 characters";
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirmPasswordController,
              obscureText: !_showConfirmPassword,
              decoration: _fieldDecoration(
                "Confirm password",
                suffix: IconButton(
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Icon(
                      _showConfirmPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      key: ValueKey(_showConfirmPassword),
                      color: Colors.grey,
                    ),
                  ),
                  onPressed: () => setState(
                      () => _showConfirmPassword = !_showConfirmPassword),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return "Please confirm your password";
                if (v != _passwordController.text) return "Passwords do not match";
                return null;
              },
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final steps = [
      _buildEmailStep(),
      _buildPersonalStep(),
      _buildPasswordStep()
    ];
    final isLast = _currentStep == 2;

    return Scaffold(
      appBar: UberAppBar(),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildProgressIndicator(),
              Expanded(
                  child: SingleChildScrollView(child: steps[_currentStep])),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loading ? null : _next,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.black54,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  textStyle: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(isLast ? "Create account" : "Next"),
              ),
              const SizedBox(height: 8),
              if (_currentStep > 0)
                TextButton(
                  onPressed: _back,
                  style: TextButton.styleFrom(foregroundColor: Colors.black),
                  child: const Text("Back"),
                ),
              if (_currentStep == 0)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Already have an account?",
                        style: TextStyle(color: Colors.grey)),
                    TextButton(
                      onPressed: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SignInScreen()),
                      ),
                      style:
                          TextButton.styleFrom(foregroundColor: Colors.black),
                      child: const Text("Login",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
