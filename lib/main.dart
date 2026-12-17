import 'dart:convert';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';

import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

ThemeData appTheme(bool dark) {
  final scheme = ColorScheme.fromSeed(
    seedColor: Colors.deepPurple,
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? null : const Color(0xFFF6F3FF),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.deepPurple,
      foregroundColor: Colors.white,
      centerTitle: true,
    ),
    cardTheme: CardThemeData(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? null : Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}

Future<String?> pickPhotoBase64() async {
  final picked = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 300,
    maxHeight: 300,
    imageQuality: 60,
  );
  if (picked == null) return null;
  return base64Encode(await picked.readAsBytes());
}

Widget studentAvatar(Map<String, dynamic> data, double radius) {
  final name = (data['name'] ?? '').toString();
  final photo = (data['photo'] ?? '').toString();
  if (photo.isNotEmpty)
    return CircleAvatar(
      radius: radius,
      backgroundImage: MemoryImage(base64Decode(photo)),
    );
  return CircleAvatar(
    radius: radius,
    backgroundColor: Colors.deepPurple,
    child: Text(
      name.isEmpty ? '?' : name[0].toUpperCase(),
      style: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: radius * 0.8,
      ),
    ),
  );
}

String formatDate(DateTime? date) =>
    date == null ? 'Not set' : '${date.day}/${date.month}/${date.year}';

bool isAdminUser() =>
    FirebaseAuth.instance.currentUser?.email == 'brightfuture@gmail.com';

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool darkMode = false;
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Bright Future School',
      theme: appTheme(false),
      darkTheme: appTheme(true),
      themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
      home: SplashPage(
        darkMode: darkMode,
        onToggleTheme: () => setState(() => darkMode = !darkMode),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  final bool darkMode;
  final VoidCallback onToggleTheme;
  const AuthGate({
    super.key,
    required this.darkMode,
    required this.onToggleTheme,
  });
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        if (snapshot.hasData) {
          return FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance
                .collection('users')
                .doc(snapshot.data!.uid)
                .get(),
            builder: (context, roleSnapshot) {
              if (roleSnapshot.connectionState == ConnectionState.waiting)
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              final data = roleSnapshot.data?.data() as Map<String, dynamic>?;
              if (data?['role'] == 'Admin')
                return HomePage(
                  darkMode: darkMode,
                  onToggleTheme: onToggleTheme,
                );
              return UserHomePage(
                darkMode: darkMode,
                onToggleTheme: onToggleTheme,
              );
            },
          );
        }
        return const LoginPage();
      },
    );
  }
}

class SplashPage extends StatefulWidget {
  final bool darkMode;
  final VoidCallback onToggleTheme;
  const SplashPage({
    super.key,
    required this.darkMode,
    required this.onToggleTheme,
  });
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    goNext();
  }

  Future<void> goNext() async {
    await Future.delayed(const Duration(seconds: 2));
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool('seenOnboarding') ?? false;
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => seen
            ? AuthGate(
                darkMode: widget.darkMode,
                onToggleTheme: widget.onToggleTheme,
              )
            : OnboardingPage(
                darkMode: widget.darkMode,
                onToggleTheme: widget.onToggleTheme,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.deepPurple,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 55,
              backgroundColor: Colors.white,
              child: Icon(Icons.school, size: 60, color: Colors.deepPurple),
            ),
            SizedBox(height: 20),
            Text(
              'Bright Future School',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Learn Today, Lead Tomorrow!',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            SizedBox(height: 30),
            CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class OnboardingPage extends StatefulWidget {
  final bool darkMode;
  final VoidCallback onToggleTheme;
  const OnboardingPage({
    super.key,
    required this.darkMode,
    required this.onToggleTheme,
  });
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final controller = PageController();
  int page = 0;
  final pages = const [
    (Icons.school, 'Welcome', 'Manage all your students in one place'),
    (Icons.currency_rupee, 'Track Fees', 'Easily check paid and pending fees'),
    (Icons.chat, 'WhatsApp Reminder', 'Send fee reminders in one click'),
  ];
  Future<void> finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seenOnboarding', true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => AuthGate(
          darkMode: widget.darkMode,
          onToggleTheme: widget.onToggleTheme,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SizedBox(
          width: 500,
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: finish, child: const Text('Skip')),
              ),
              Expanded(
                child: PageView.builder(
                  controller: controller,
                  itemCount: pages.length,
                  onPageChanged: (v) => setState(() => page = v),
                  itemBuilder: (context, index) {
                    final item = pages[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 60,
                          backgroundColor: Colors.deepPurple,
                          child: Icon(item.$1, size: 60, color: Colors.white),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          item.$2,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(item.$3, style: const TextStyle(fontSize: 16)),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  pages.length,
                  (index) => Container(
                    margin: const EdgeInsets.all(4),
                    width: page == index ? 24 : 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: page == index
                          ? Colors.deepPurple
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  if (page == pages.length - 1) {
                    finish();
                  } else {
                    controller.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  }
                },
                child: Text(page == pages.length - 1 ? 'Get Started' : 'Next'),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool isLogin = true;
  bool isLoading = false;
  String error = '';
  String role = 'User';
  final formKey = GlobalKey<FormState>();
  void showMsg(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() {
      isLoading = true;
      error = '';
    });
    if (role == 'Admin' &&
        emailController.text.trim() != 'brightfuture@gmail.com') {
      setState(() {
        error = 'Only admin can login as Admin';
        isLoading = false;
      });
      return;
    }
    try {
      if (isLogin) {
        final result = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: emailController.text.trim(),
          password: passwordController.text.trim(),
        );
        await FirebaseFirestore.instance
            .collection('users')
            .doc(result.user!.uid)
            .set({
              'email': emailController.text.trim(),
              'role': role,
            }, SetOptions(merge: true));
      } else {
        final result = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
              email: emailController.text.trim(),
              password: passwordController.text.trim(),
            );
        await FirebaseFirestore.instance
            .collection('users')
            .doc(result.user!.uid)
            .set({'email': emailController.text.trim(), 'role': role});
      }
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? 'Something went wrong');
    }
    if (mounted) setState(() => isLoading = false);
  }

  Future<void> forgotPassword() async {
    final email = emailController.text.trim();
    if (email.isEmpty) {
      showMsg('Please enter your email first');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      showMsg('Password reset link sent to your email');
    } on FirebaseAuthException catch (e) {
      showMsg(e.message ?? 'Please check your email');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bright Future School')),
      body: Center(
        child: SizedBox(
          width: 420,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircleAvatar(
                      radius: 36,
                      backgroundColor: Colors.deepPurple,
                      child: Icon(Icons.school, size: 38, color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isLogin ? 'Welcome Back' : 'Create Account',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty)
                          return 'Please enter email';
                        if (!value.contains('@') || !value.contains('.'))
                          return 'Please enter valid email';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        prefixIcon: Icon(Icons.lock),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty)
                          return 'Please enter password';
                        if (value.length < 6)
                          return 'Password must be at least 6 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: role,
                      decoration: const InputDecoration(
                        labelText: 'Login As',
                        prefixIcon: Icon(Icons.admin_panel_settings),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Admin', child: Text('Admin')),
                        DropdownMenuItem(value: 'User', child: Text('User')),
                      ],
                      onChanged: (v) => setState(() => role = v ?? 'User'),
                    ),
                    if (error.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(error, style: const TextStyle(color: Colors.red)),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : submit,
                        child: Text(
                          isLoading
                              ? 'Please wait...'
                              : isLogin
                              ? 'Login'
                              : 'Register',
                        ),
                      ),
                    ),
                    if (isLogin)
                      TextButton(
                        onPressed: forgotPassword,
                        child: const Text('Forgot Password?'),
                      ),
                    TextButton(
                      onPressed: () => setState(() => isLogin = !isLogin),
                      child: Text(
                        isLogin
                            ? 'New user? Register'
                            : 'Already have account? Login',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  final bool darkMode;
  final VoidCallback onToggleTheme;
  const HomePage({
    super.key,
    required this.darkMode,
    required this.onToggleTheme,
  });
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final nameController = TextEditingController();
  final courseController = TextEditingController();
  final phoneController = TextEditingController();
  final feesController = TextEditingController();
  bool feesPaid = false;
  DateTime? dueDate;
  String search = '';
  String courseFilter = 'All';
  String feesFilter = 'All';
  String photoBase64 = '';
  void showMsg(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  bool isOverdue(Map<String, dynamic> data) {
    if (data['feesPaid'] ?? false) return false;
    final due = DateTime.tryParse('${data['dueDate']}');
    if (due == null) return false;
    final today = DateTime.now();
    return due.isBefore(DateTime(today.year, today.month, today.day));
  }

  Future<void> pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: dueDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => dueDate = picked);
  }

  bool validForm(String name, String course, String phone) {
    if (name.isEmpty || course.isEmpty) {
      showMsg('Name and Course are required');
      return false;
    }
    if (phone.isNotEmpty && phone.length != 10) {
      showMsg('Phone number must be 10 digits');
      return false;
    }
    return true;
  }

  Future<void> addStudent() async {
    final name = nameController.text.trim();
    final course = courseController.text.trim();
    final phone = phoneController.text.trim();
    if (!validForm(name, course, phone)) return;
    await FirebaseFirestore.instance.collection('students').add({
      'name': name,
      'course': course,
      'phone': phone,
      'fees': feesController.text.trim(),
      'feesPaid': feesPaid,
      'dueDate': dueDate?.toIso8601String() ?? '',
      'attendance': 'Absent',
      'photo': photoBase64,
      'createdAt': FieldValue.serverTimestamp(),
    });
    nameController.clear();
    courseController.clear();
    phoneController.clear();
    feesController.clear();
    setState(() {
      feesPaid = false;
      dueDate = null;
      photoBase64 = '';
    });
    showMsg('Student added successfully');
  }

  Future<void> whatsappReminder(Map<String, dynamic> data) async {
    final phone = (data['phone'] ?? '').toString();
    if (phone.length != 10) {
      showMsg('Please add a valid 10-digit phone number');
      return;
    }
    final due = DateTime.tryParse('${data['dueDate']}');
    final message =
        'Hello ${data['name']}, your fee of ${data['fees']} is pending.${due == null ? '' : ' Last date: ${formatDate(due)}.'} Please pay it soon. Thank you.';
    await launchUrl(
      Uri.parse('https://wa.me/91$phone?text=${Uri.encodeComponent(message)}'),
      mode: LaunchMode.externalApplication,
    );
  }

  void showChangePassword() {
    final current = TextEditingController();
    final newPass = TextEditingController();
    final rePass = TextEditingController();
    String error = '';
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Change Password'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: current,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current Password',
                    prefixIcon: Icon(Icons.lock),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPass,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New Password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: rePass,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Re-enter New Password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                ),
                if (error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(error, style: const TextStyle(color: Colors.red)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (current.text.isEmpty ||
                    newPass.text.isEmpty ||
                    rePass.text.isEmpty) {
                  setDialogState(() => error = 'Please fill all fields');
                  return;
                }
                if (newPass.text.length < 6) {
                  setDialogState(
                    () => error = 'New password must be at least 6 characters',
                  );
                  return;
                }
                if (newPass.text != rePass.text) {
                  setDialogState(() => error = 'New passwords do not match');
                  return;
                }
                try {
                  final user = FirebaseAuth.instance.currentUser!;
                  await user.reauthenticateWithCredential(
                    EmailAuthProvider.credential(
                      email: user.email!,
                      password: current.text,
                    ),
                  );
                  await user.updatePassword(newPass.text);
                  if (context.mounted) Navigator.pop(context);
                  showMsg('Password changed successfully');
                } on FirebaseAuthException catch (e) {
                  setDialogState(
                    () => error =
                        e.code == 'wrong-password' ||
                            e.code == 'invalid-credential'
                        ? 'Current password is incorrect'
                        : e.message ?? 'Password could not be changed',
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void editStudent(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final name = TextEditingController(text: data['name'] ?? '');
    final course = TextEditingController(text: data['course'] ?? '');
    final phone = TextEditingController(text: data['phone'] ?? '');
    final fees = TextEditingController(text: data['fees'] ?? '');
    bool paid = data['feesPaid'] ?? false;
    DateTime? editDue = DateTime.tryParse('${data['dueDate']}');
    String editPhoto = (data['photo'] ?? '').toString();
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Student'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () async {
                    final picked = await pickPhotoBase64();
                    if (picked != null)
                      setDialogState(() => editPhoto = picked);
                  },
                  child: editPhoto.isEmpty
                      ? const CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.deepPurple,
                          child: Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 34,
                          ),
                        )
                      : CircleAvatar(
                          radius: 40,
                          backgroundImage: MemoryImage(base64Decode(editPhoto)),
                        ),
                ),
                const SizedBox(height: 6),
                const Text('Tap to change photo'),
                const SizedBox(height: 12),
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Student Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: course,
                  decoration: const InputDecoration(labelText: 'Course'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: fees,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Fees'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_month),
                  label: Text('Last Date: ${formatDate(editDue)}'),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: editDue ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setDialogState(() => editDue = picked);
                  },
                ),
                SwitchListTile(
                  title: const Text('Fees Paid'),
                  value: paid,
                  onChanged: (v) => setDialogState(() => paid = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!validForm(
                  name.text.trim(),
                  course.text.trim(),
                  phone.text.trim(),
                ))
                  return;
                await doc.reference.update({
                  'name': name.text.trim(),
                  'course': course.text.trim(),
                  'phone': phone.text.trim(),
                  'fees': fees.text.trim(),
                  'feesPaid': paid,
                  'dueDate': editDue?.toIso8601String() ?? '',
                  'photo': editPhoto,
                });
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void confirmDelete(DocumentSnapshot doc, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Student?'),
        content: Text('Are you sure you want to delete $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await doc.reference.delete();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void showDetails(Map<String, dynamic> data) {
    final name = (data['name'] ?? '').toString();
    final due = DateTime.tryParse('${data['dueDate']}');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Student Details')),
          body: Center(
            child: SizedBox(
              width: 420,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      studentAvatar(data, 50),
                      const SizedBox(height: 16),
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text('Course: ${data['course'] ?? ''}'),
                      Text('Phone: ${data['phone'] ?? 'Not added'}'),
                      Text('Fees: ${data['fees'] ?? 'Not added'}'),
                      Text(
                        'Fees Status: ${(data['feesPaid'] ?? false) ? 'Paid' : 'Pending'}',
                      ),
                      Text('Last Date: ${formatDate(due)}'),
                      if (isOverdue(data))
                        const Text(
                          'Due date has passed!',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      Text('Attendance: ${data['attendance'] ?? 'Absent'}'),
                      const SizedBox(height: 16),
                      if (!(data['feesPaid'] ?? false))
                        ElevatedButton.icon(
                          onPressed: () => whatsappReminder(data),
                          icon: const Icon(Icons.chat),
                          label: const Text('WhatsApp Reminder'),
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

  void showProfile() {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 45,
              backgroundColor: Colors.deepPurple,
              child: Icon(Icons.school, size: 48, color: Colors.white),
            ),
            const SizedBox(height: 14),
            const Text(
              'Bright Future School',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(email, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.key),
                label: const Text('Change Password'),
                onPressed: () {
                  Navigator.pop(context);
                  showChangePassword();
                },
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: Icon(
                  widget.darkMode ? Icons.light_mode : Icons.dark_mode,
                ),
                label: Text(widget.darkMode ? 'Light Mode' : 'Dark Mode'),
                onPressed: () {
                  Navigator.pop(context);
                  widget.onToggleTheme();
                },
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
                onPressed: () {
                  Navigator.pop(context);
                  FirebaseAuth.instance.signOut();
                },
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void showAbout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: Colors.deepPurple,
                child: Icon(Icons.school, size: 42, color: Colors.white),
              ),
              SizedBox(height: 14),
              Text(
                'Bright Future School',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 4),
              Text('Student Management App'),
              SizedBox(height: 4),
              Text('Version 1.0', style: TextStyle(color: Colors.grey)),
              SizedBox(height: 12),
              Text(
                'Bright Future School is a place where every student learns, grows and builds a bright future. This app helps manage students, track fees and attendance, and send WhatsApp fee reminders in one place.',
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Features:\n• Add and edit students with photo\n• Fees paid and pending tracking\n• Attendance marking\n• Notice, Homework, Timetable, Exams, Results, Holidays, Teachers, Events, Library Books, Transport, Gallery, Contact Us, Achievements, Modules\n• WhatsApp fee reminder\n• Search and filter\n• Dark mode',
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Made with Flutter and Firebase',
                style: TextStyle(color: Colors.grey),
              ),
              SizedBox(height: 6),
              Text('Learn Today, Lead Tomorrow!'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget statCard(IconData icon, String title, String value, Color color) {
    return Expanded(
      child: Card(
        color: color,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 30),
              const SizedBox(height: 6),
              Text(title, style: const TextStyle(color: Colors.white)),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ListTile drawerTile(IconData icon, String title, VoidCallback onTap) =>
      ListTile(leading: Icon(icon), title: Text(title), onTap: onTap);
  void openPage(Widget page) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (context) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bright Future School'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'Report',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ReportPage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.pending_actions),
            tooltip: 'Fees Pending',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const PendingPage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.key),
            tooltip: 'Change Password',
            onPressed: showChangePassword,
          ),
          IconButton(
            icon: Icon(widget.darkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
          IconButton(
            icon: const Icon(Icons.account_circle),
            onPressed: showProfile,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 1)
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ModulesPage()),
            );
          else if (index == 2)
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const PendingPage()),
            );
          else if (index == 3)
            showProfile();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.grid_view), label: 'Modules'),
          NavigationDestination(
            icon: Icon(Icons.pending_actions),
            label: 'Pending',
          ),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Colors.deepPurple),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 32,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.school,
                      size: 36,
                      color: Colors.deepPurple,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Bright Future School',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    FirebaseAuth.instance.currentUser?.email ?? '',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            drawerTile(Icons.home, 'Home', () => Navigator.pop(context)),
            drawerTile(
              Icons.how_to_reg,
              'Attendance',
              () => openPage(const AttendancePage()),
            ),
            drawerTile(
              Icons.campaign,
              'Notice Board',
              () => openPage(const NoticePage()),
            ),
            drawerTile(
              Icons.assignment,
              'Homework',
              () => openPage(const HomeworkPage()),
            ),
            drawerTile(
              Icons.schedule,
              'Timetable',
              () => openPage(const TimetablePage()),
            ),
            drawerTile(
              Icons.edit_note,
              'Exams',
              () => openPage(const ExamPage()),
            ),
            drawerTile(
              Icons.emoji_events,
              'Results',
              () => openPage(const ResultPage()),
            ),
            drawerTile(
              Icons.celebration,
              'Holidays',
              () => openPage(const HolidayPage()),
            ),
            drawerTile(
              Icons.groups,
              'Teachers',
              () => openPage(const TeacherPage()),
            ),
            drawerTile(
              Icons.event,
              'Events',
              () => openPage(const EventPage()),
            ),
            drawerTile(
              Icons.menu_book,
              'Library Books',
              () => openPage(const BookPage()),
            ),
            drawerTile(
              Icons.directions_bus,
              'Transport',
              () => openPage(const TransportPage()),
            ),
            drawerTile(
              Icons.photo_library,
              'Gallery',
              () => openPage(const GalleryPage()),
            ),
            drawerTile(
              Icons.contact_phone,
              'Contact Us',
              () => openPage(const ContactPage()),
            ),
            drawerTile(
              Icons.military_tech,
              'Achievements',
              () => openPage(const AchievementPage()),
            ),
            drawerTile(
              Icons.pending_actions,
              'Fees Pending',
              () => openPage(const PendingPage()),
            ),
            drawerTile(
              Icons.bar_chart,
              'Report',
              () => openPage(const ReportPage()),
            ),
            drawerTile(Icons.person, 'Profile', () {
              Navigator.pop(context);
              showProfile();
            }),
            drawerTile(
              widget.darkMode ? Icons.light_mode : Icons.dark_mode,
              widget.darkMode ? 'Light Mode' : 'Dark Mode',
              () {
                Navigator.pop(context);
                widget.onToggleTheme();
              },
            ),
            drawerTile(Icons.key, 'Change Password', () {
              Navigator.pop(context);
              showChangePassword();
            }),
            drawerTile(Icons.info, 'About App', () {
              Navigator.pop(context);
              showAbout();
            }),
            drawerTile(
              Icons.logout,
              'Logout',
              () => FirebaseAuth.instance.signOut(),
            ),
          ],
        ),
      ),
      body: Center(
        child: SizedBox(
          width: 900,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('students')
                    .snapshots(),
                builder: (context, snapshot) {
                  final docs = snapshot.data?.docs ?? [];
                  double totalFees = 0;
                  int pending = 0;
                  for (final doc in docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    totalFees += double.tryParse('${data['fees']}') ?? 0;
                    if (!(data['feesPaid'] ?? false)) pending++;
                  }
                  return Row(
                    children: [
                      statCard(
                        Icons.school,
                        'Students',
                        '${docs.length}',
                        Colors.deepPurple,
                      ),
                      statCard(
                        Icons.currency_rupee,
                        'Total Fees',
                        totalFees.toStringAsFixed(0),
                        Colors.teal,
                      ),
                      statCard(
                        Icons.pending_actions,
                        'Pending',
                        '$pending',
                        Colors.orange,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Add Student',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: GestureDetector(
                          onTap: () async {
                            final picked = await pickPhotoBase64();
                            if (picked != null)
                              setState(() => photoBase64 = picked);
                          },
                          child: photoBase64.isEmpty
                              ? const CircleAvatar(
                                  radius: 40,
                                  backgroundColor: Colors.deepPurple,
                                  child: Icon(
                                    Icons.camera_alt,
                                    color: Colors.white,
                                    size: 34,
                                  ),
                                )
                              : CircleAvatar(
                                  radius: 40,
                                  backgroundImage: MemoryImage(
                                    base64Decode(photoBase64),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Center(child: Text('Tap to add photo')),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Student Name',
                          prefixIcon: Icon(Icons.person),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: courseController,
                        decoration: const InputDecoration(
                          labelText: 'Course',
                          prefixIcon: Icon(Icons.book),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          prefixIcon: Icon(Icons.phone),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: feesController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Fees',
                          prefixIcon: Icon(Icons.currency_rupee),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: pickDueDate,
                        icon: const Icon(Icons.calendar_month),
                        label: Text('Fees Last Date: ${formatDate(dueDate)}'),
                      ),
                      SwitchListTile(
                        title: const Text('Fees Paid'),
                        subtitle: Text(
                          feesPaid
                              ? 'Will be marked as Paid'
                              : 'Will be marked as Pending',
                        ),
                        value: feesPaid,
                        onChanged: (v) => setState(() => feesPaid = v),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: addStudent,
                        icon: const Icon(Icons.add),
                        label: const Text('Add Student'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => setState(() => search = v.toLowerCase()),
                decoration: const InputDecoration(
                  labelText: 'Search by Name',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 12),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('students')
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting)
                    return const Center(child: CircularProgressIndicator());
                  final allDocs = snapshot.data?.docs ?? [];
                  final courses = <String>{'All'};
                  for (final doc in allDocs) {
                    final data = doc.data() as Map<String, dynamic>;
                    if ((data['course'] ?? '').toString().isNotEmpty)
                      courses.add(data['course']);
                  }
                  if (!courses.contains(courseFilter)) courseFilter = 'All';
                  final students = allDocs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final name = (data['name'] ?? '').toString().toLowerCase();
                    final courseOk =
                        courseFilter == 'All' || data['course'] == courseFilter;
                    final paid = data['feesPaid'] ?? false;
                    final feesOk =
                        feesFilter == 'All' ||
                        (feesFilter == 'Paid' && paid) ||
                        (feesFilter == 'Pending' && !paid);
                    return name.contains(search) && courseOk && feesOk;
                  }).toList();
                  return Column(
                    children: [
                      Row(
                        children: [
                          DropdownButton<String>(
                            value: courseFilter,
                            items: courses
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c,
                                    child: Text('Course: $c'),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setState(() => courseFilter = v ?? 'All'),
                          ),
                          const SizedBox(width: 20),
                          DropdownButton<String>(
                            value: feesFilter,
                            items: const [
                              DropdownMenuItem(
                                value: 'All',
                                child: Text('Fees: All'),
                              ),
                              DropdownMenuItem(
                                value: 'Paid',
                                child: Text('Fees: Paid'),
                              ),
                              DropdownMenuItem(
                                value: 'Pending',
                                child: Text('Fees: Pending'),
                              ),
                            ],
                            onChanged: (v) =>
                                setState(() => feesFilter = v ?? 'All'),
                          ),
                        ],
                      ),
                      if (students.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No students found'),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: students.length,
                          itemBuilder: (context, index) {
                            final doc = students[index];
                            final data = doc.data() as Map<String, dynamic>;
                            final name = (data['name'] ?? '').toString();
                            final paid = data['feesPaid'] ?? false;
                            final present = data['attendance'] == 'Present';
                            final due = DateTime.tryParse('${data['dueDate']}');
                            final overdue = isOverdue(data);
                            return Card(
                              child: ListTile(
                                leading: studentAvatar(data, 24),
                                title: Text(
                                  name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: overdue ? Colors.red : null,
                                  ),
                                ),
                                subtitle: Text(
                                  'Course: ${data['course'] ?? ''}\nPhone: ${data['phone'] ?? 'Not added'}\nFees: ${data['fees'] ?? 'Not added'} (${paid ? 'Paid' : 'Pending'})${due == null ? '' : '\nLast Date: ${formatDate(due)}'}${overdue ? '\nDue date has passed!' : ''}',
                                ),
                                isThreeLine: true,
                                onTap: () => showDetails(data),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Chip(
                                      label: Text(
                                        present ? 'Present' : 'Absent',
                                      ),
                                      backgroundColor: present
                                          ? Colors.green.shade100
                                          : Colors.red.shade100,
                                    ),
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Switch(
                                          value: paid,
                                          onChanged: (v) => doc.reference
                                              .update({'feesPaid': v}),
                                        ),
                                        Text(
                                          paid ? 'Paid' : 'Unpaid',
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ],
                                    ),
                                    if (!paid)
                                      IconButton(
                                        icon: const Icon(
                                          Icons.chat,
                                          color: Colors.green,
                                        ),
                                        tooltip: 'WhatsApp Reminder',
                                        onPressed: () => whatsappReminder(data),
                                      ),
                                    IconButton(
                                      icon: const Icon(Icons.how_to_reg),
                                      tooltip: 'Attendance',
                                      onPressed: () => doc.reference.update({
                                        'attendance': present
                                            ? 'Absent'
                                            : 'Present',
                                      }),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () => editStudent(doc),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      onPressed: () => confirmDelete(doc, name),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PendingPage extends StatelessWidget {
  const PendingPage({super.key});
  Future<void> whatsappReminder(
    BuildContext context,
    Map<String, dynamic> data,
  ) async {
    final phone = (data['phone'] ?? '').toString();
    if (phone.length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add a valid 10-digit phone number'),
        ),
      );
      return;
    }
    final due = DateTime.tryParse('${data['dueDate']}');
    final message =
        'Hello ${data['name']}, your fee of ${data['fees']} is pending.${due == null ? '' : ' Last date: ${formatDate(due)}.'} Please pay it soon. Thank you.';
    await launchUrl(
      Uri.parse('https://wa.me/91$phone?text=${Uri.encodeComponent(message)}'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    final isAdmin = isAdminUser();
    final userName = email.split('@').first.toLowerCase();
    return Scaffold(
      appBar: AppBar(title: const Text('Fees Pending')),
      body: Center(
        child: SizedBox(
          width: 900,
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('students')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Center(child: CircularProgressIndicator());
              final pending = (snapshot.data?.docs ?? []).where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                if (data['feesPaid'] ?? false) return false;
                if (isAdmin) return true;
                final studentName = (data['name'] ?? '')
                    .toString()
                    .toLowerCase();
                final studentEmail = (data['email'] ?? '')
                    .toString()
                    .toLowerCase();
                return studentName == userName ||
                    studentEmail == email.toLowerCase();
              }).toList();
              if (pending.isEmpty)
                return const Center(
                  child: Text(
                    'Fees is paid 🎉',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                );
              double totalPending = 0;
              for (final doc in pending) {
                totalPending +=
                    double.tryParse(
                      '${(doc.data() as Map<String, dynamic>)['fees']}',
                    ) ??
                    0;
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: Colors.orange,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Pending Students: ${pending.length}\nTotal Pending Fees: ${totalPending.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...pending.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final due = DateTime.tryParse('${data['dueDate']}');
                    return Card(
                      child: ListTile(
                        leading: studentAvatar(data, 24),
                        title: Text(
                          (data['name'] ?? '').toString(),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Course: ${data['course'] ?? ''}\nFees Pending: ${data['fees'] ?? 'Not added'}${due == null ? '' : '\nLast Date: ${formatDate(due)}'}',
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chat, color: Colors.green),
                              onPressed: () => whatsappReminder(context, data),
                            ),
                            if (isAdmin)
                              Switch(
                                value: false,
                                onChanged: (v) =>
                                    doc.reference.update({'feesPaid': v}),
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class ReportPage extends StatelessWidget {
  const ReportPage({super.key});
  Widget reportCard(IconData icon, String title, String value, Color color) =>
      Card(
        color: color,
        child: ListTile(
          leading: Icon(icon, color: Colors.white, size: 32),
          title: Text(title, style: const TextStyle(color: Colors.white)),
          trailing: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report')),
      body: Center(
        child: SizedBox(
          width: 700,
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('students')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Center(child: CircularProgressIndicator());
              final docs = snapshot.data?.docs ?? [];
              double totalFees = 0, paidFees = 0, pendingFees = 0;
              int present = 0, absent = 0;
              final courseCount = <String, int>{};
              for (final doc in docs) {
                final data = doc.data() as Map<String, dynamic>;
                final fees = double.tryParse('${data['fees']}') ?? 0;
                totalFees += fees;
                if (data['feesPaid'] ?? false) {
                  paidFees += fees;
                } else {
                  pendingFees += fees;
                }
                if (data['attendance'] == 'Present') {
                  present++;
                } else {
                  absent++;
                }
                final course = (data['course'] ?? 'Unknown').toString();
                courseCount[course] = (courseCount[course] ?? 0) + 1;
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Bright Future School Report',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  reportCard(
                    Icons.school,
                    'Total Students',
                    '${docs.length}',
                    Colors.deepPurple,
                  ),
                  reportCard(
                    Icons.currency_rupee,
                    'Total Fees',
                    totalFees.toStringAsFixed(0),
                    Colors.teal,
                  ),
                  reportCard(
                    Icons.check_circle,
                    'Paid Fees',
                    paidFees.toStringAsFixed(0),
                    Colors.green,
                  ),
                  reportCard(
                    Icons.pending_actions,
                    'Pending Fees',
                    pendingFees.toStringAsFixed(0),
                    Colors.orange,
                  ),
                  reportCard(
                    Icons.how_to_reg,
                    'Present',
                    '$present',
                    Colors.blue,
                  ),
                  reportCard(Icons.cancel, 'Absent', '$absent', Colors.red),
                  const SizedBox(height: 16),
                  const Text(
                    'Students by Course',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (courseCount.isEmpty)
                    const Text('No students yet')
                  else
                    ...courseCount.entries.map(
                      (entry) => Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.book,
                            color: Colors.deepPurple,
                          ),
                          title: Text(entry.key),
                          trailing: Text(
                            '${entry.value}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class AttendancePage extends StatelessWidget {
  const AttendancePage({super.key});
  Future<void> markAll(List<QueryDocumentSnapshot> docs, String value) async {
    for (final doc in docs) {
      await doc.reference.update({'attendance': value});
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance')),
      body: Center(
        child: SizedBox(
          width: 800,
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('students')
                .orderBy('name')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Center(child: CircularProgressIndicator());
              final email = FirebaseAuth.instance.currentUser?.email ?? '';
              final userName = email.split('@').first.toLowerCase();
              final docs = (snapshot.data?.docs ?? []).where((doc) {
                if (isAdminUser()) return true;
                final data = doc.data() as Map<String, dynamic>;
                final studentName = (data['name'] ?? '')
                    .toString()
                    .toLowerCase();
                final studentEmail = (data['email'] ?? '')
                    .toString()
                    .toLowerCase();
                return studentName == userName ||
                    studentEmail == email.toLowerCase();
              }).toList();
              int present = 0;
              for (final doc in docs) {
                if ((doc.data() as Map<String, dynamic>)['attendance'] ==
                    'Present')
                  present++;
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: Colors.deepPurple,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Date: ${today.day}/${today.month}/${today.year}\nPresent: $present   Absent: ${docs.length - present}   Total: ${docs.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (isAdminUser())
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => markAll(docs, 'Present'),
                            icon: const Icon(Icons.check),
                            label: const Text('Mark All Present'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => markAll(docs, 'Absent'),
                            icon: const Icon(Icons.close),
                            label: const Text('Mark All Absent'),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  if (docs.isEmpty)
                    const Center(child: Text('No students yet'))
                  else
                    ...docs.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final isPresent = data['attendance'] == 'Present';
                      return Card(
                        child: ListTile(
                          leading: studentAvatar(data, 24),
                          title: Text(
                            (data['name'] ?? '').toString(),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('Course: ${data['course'] ?? ''}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Chip(
                                label: Text(isPresent ? 'Present' : 'Absent'),
                                backgroundColor: isPresent
                                    ? Colors.green.shade100
                                    : Colors.red.shade100,
                              ),
                              if (isAdminUser())
                                Switch(
                                  value: isPresent,
                                  onChanged: (v) => doc.reference.update({
                                    'attendance': v ? 'Present' : 'Absent',
                                  }),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

Widget simplePage({
  required String title,
  required Widget form,
  required String collection,
  required String emptyText,
  required IconData icon,
  required String Function(Map<String, dynamic>) itemTitle,
  required String Function(Map<String, dynamic>) itemSubtitle,
  String orderBy = 'createdAt',
  bool descending = true,
}) {
  return Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Center(
      child: SizedBox(
        width: 800,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (isAdminUser()) ...[form, const SizedBox(height: 12)],
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection(collection)
                  .orderBy(orderBy, descending: descending)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) return Center(child: Text(emptyText));
                return Column(
                  children: docs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.deepPurple,
                          child: Icon(icon, color: Colors.white),
                        ),
                        title: Text(
                          itemTitle(data),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: itemSubtitle(data).isEmpty
                            ? null
                            : Text(itemSubtitle(data)),
                        trailing: isAdminUser()
                            ? IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () => doc.reference.delete(),
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}

Widget formCard(String title, List<Widget> children) => Card(
  child: Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  ),
);

class NoticePage extends StatefulWidget {
  const NoticePage({super.key});
  @override
  State<NoticePage> createState() => _NoticePageState();
}

class _NoticePageState extends State<NoticePage> {
  final noticeController = TextEditingController();
  Future<void> addNotice() async {
    final text = noticeController.text.trim();
    if (text.isEmpty) return;
    await FirebaseFirestore.instance.collection('notices').add({
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    noticeController.clear();
  }

  @override
  Widget build(BuildContext context) => simplePage(
    title: 'Notice Board',
    collection: 'notices',
    emptyText: 'No notices yet',
    icon: Icons.campaign,
    itemTitle: (d) => (d['text'] ?? '').toString(),
    itemSubtitle: (d) => '',
    form: formCard('Add Notice', [
      TextField(
        controller: noticeController,
        maxLines: 3,
        decoration: const InputDecoration(
          labelText: 'Write Notice',
          prefixIcon: Icon(Icons.campaign),
        ),
      ),
      const SizedBox(height: 12),
      ElevatedButton.icon(
        onPressed: addNotice,
        icon: const Icon(Icons.add),
        label: const Text('Add Notice'),
      ),
    ]),
  );
}

class HomeworkPage extends StatefulWidget {
  const HomeworkPage({super.key});
  @override
  State<HomeworkPage> createState() => _HomeworkPageState();
}

class _HomeworkPageState extends State<HomeworkPage> {
  final subjectController = TextEditingController();
  final workController = TextEditingController();
  Future<void> addHomework() async {
    final subject = subjectController.text.trim();
    final work = workController.text.trim();
    if (subject.isEmpty || work.isEmpty) return;
    await FirebaseFirestore.instance.collection('homework').add({
      'subject': subject,
      'work': work,
      'createdAt': FieldValue.serverTimestamp(),
    });
    subjectController.clear();
    workController.clear();
  }

  void editHomework(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final subject = TextEditingController(text: data['subject'] ?? '');
    final work = TextEditingController(text: data['work'] ?? '');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Homework'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: subject,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  prefixIcon: Icon(Icons.book),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: work,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Write Homework',
                  prefixIcon: Icon(Icons.assignment),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (subject.text.trim().isEmpty || work.text.trim().isEmpty)
                return;
              await doc.reference.update({
                'subject': subject.text.trim(),
                'work': work.text.trim(),
              });
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Homework')),
      body: Center(
        child: SizedBox(
          width: 800,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (isAdminUser())
                formCard('Add Homework', [
                  TextField(
                    controller: subjectController,
                    decoration: const InputDecoration(
                      labelText: 'Subject',
                      prefixIcon: Icon(Icons.book),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: workController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Write Homework',
                      prefixIcon: Icon(Icons.assignment),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: addHomework,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Homework'),
                  ),
                ]),
              const SizedBox(height: 12),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('homework')
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting)
                    return const Center(child: CircularProgressIndicator());
                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty)
                    return const Center(child: Text('No homework yet'));
                  return Column(
                    children: docs.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Colors.deepPurple,
                            child: Icon(Icons.assignment, color: Colors.white),
                          ),
                          title: Text(
                            (data['subject'] ?? '').toString(),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text((data['work'] ?? '').toString()),
                          trailing: isAdminUser()
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      tooltip: 'Edit',
                                      onPressed: () => editHomework(doc),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      tooltip: 'Delete',
                                      onPressed: () => doc.reference.delete(),
                                    ),
                                  ],
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TimetablePage extends StatefulWidget {
  const TimetablePage({super.key});
  @override
  State<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<TimetablePage> {
  final subjectController = TextEditingController();
  final timeController = TextEditingController();
  String day = 'Monday';
  Future<void> addPeriod() async {
    final subject = subjectController.text.trim();
    final time = timeController.text.trim();
    if (subject.isEmpty || time.isEmpty) return;
    await FirebaseFirestore.instance.collection('timetable').add({
      'day': day,
      'subject': subject,
      'time': time,
      'createdAt': FieldValue.serverTimestamp(),
    });
    subjectController.clear();
    timeController.clear();
  }

  @override
  Widget build(BuildContext context) => simplePage(
    title: 'Timetable',
    collection: 'timetable',
    emptyText: 'No timetable yet',
    icon: Icons.schedule,
    descending: false,
    itemTitle: (d) => '${d['day'] ?? ''} - ${d['subject'] ?? ''}',
    itemSubtitle: (d) => 'Time: ${d['time'] ?? ''}',
    form: formCard('Add Period', [
      DropdownButtonFormField<String>(
        value: day,
        decoration: const InputDecoration(
          labelText: 'Day',
          prefixIcon: Icon(Icons.calendar_month),
        ),
        items: const [
          DropdownMenuItem(value: 'Monday', child: Text('Monday')),
          DropdownMenuItem(value: 'Tuesday', child: Text('Tuesday')),
          DropdownMenuItem(value: 'Wednesday', child: Text('Wednesday')),
          DropdownMenuItem(value: 'Thursday', child: Text('Thursday')),
          DropdownMenuItem(value: 'Friday', child: Text('Friday')),
          DropdownMenuItem(value: 'Saturday', child: Text('Saturday')),
        ],
        onChanged: (v) => setState(() => day = v ?? 'Monday'),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: subjectController,
        decoration: const InputDecoration(
          labelText: 'Subject',
          prefixIcon: Icon(Icons.book),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: timeController,
        decoration: const InputDecoration(
          labelText: 'Time (9:00 - 10:00)',
          prefixIcon: Icon(Icons.schedule),
        ),
      ),
      const SizedBox(height: 12),
      ElevatedButton.icon(
        onPressed: addPeriod,
        icon: const Icon(Icons.add),
        label: const Text('Add Period'),
      ),
    ]),
  );
}

class ExamPage extends StatefulWidget {
  const ExamPage({super.key});
  @override
  State<ExamPage> createState() => _ExamPageState();
}

class _ExamPageState extends State<ExamPage> {
  final subjectController = TextEditingController();
  DateTime? examDate;
  Future<void> addExam() async {
    final subject = subjectController.text.trim();
    if (subject.isEmpty || examDate == null) return;
    await FirebaseFirestore.instance.collection('exams').add({
      'subject': subject,
      'date': examDate!.toIso8601String(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    subjectController.clear();
    setState(() => examDate = null);
  }

  @override
  Widget build(BuildContext context) => simplePage(
    title: 'Exams',
    collection: 'exams',
    emptyText: 'No exams yet',
    icon: Icons.edit_note,
    orderBy: 'date',
    descending: false,
    itemTitle: (d) => (d['subject'] ?? '').toString(),
    itemSubtitle: (d) =>
        'Date: ${formatDate(DateTime.tryParse('${d['date']}'))}',
    form: formCard('Add Exam', [
      TextField(
        controller: subjectController,
        decoration: const InputDecoration(
          labelText: 'Subject',
          prefixIcon: Icon(Icons.book),
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        icon: const Icon(Icons.calendar_month),
        label: Text(
          'Exam Date: ${examDate == null ? 'Select Date' : formatDate(examDate)}',
        ),
        onPressed: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: DateTime.now(),
            firstDate: DateTime(2020),
            lastDate: DateTime(2100),
          );
          if (picked != null) setState(() => examDate = picked);
        },
      ),
      const SizedBox(height: 12),
      ElevatedButton.icon(
        onPressed: addExam,
        icon: const Icon(Icons.add),
        label: const Text('Add Exam'),
      ),
    ]),
  );
}

class ResultPage extends StatefulWidget {
  const ResultPage({super.key});
  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  final nameController = TextEditingController();
  final subjectController = TextEditingController();
  final marksController = TextEditingController();
  Future<void> addResult() async {
    final name = nameController.text.trim();
    final subject = subjectController.text.trim();
    final marks = marksController.text.trim();
    if (name.isEmpty || subject.isEmpty || marks.isEmpty) return;
    await FirebaseFirestore.instance.collection('results').add({
      'name': name,
      'subject': subject,
      'marks': marks,
      'createdAt': FieldValue.serverTimestamp(),
    });
    nameController.clear();
    subjectController.clear();
    marksController.clear();
  }

  @override
  Widget build(BuildContext context) => simplePage(
    title: 'Results',
    collection: 'results',
    emptyText: 'No results yet',
    icon: Icons.emoji_events,
    itemTitle: (d) => '${d['name'] ?? ''} - ${d['subject'] ?? ''}',
    itemSubtitle: (d) => 'Marks: ${d['marks'] ?? ''}',
    form: formCard('Add Result', [
      TextField(
        controller: nameController,
        decoration: const InputDecoration(
          labelText: 'Student Name',
          prefixIcon: Icon(Icons.person),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: subjectController,
        decoration: const InputDecoration(
          labelText: 'Subject',
          prefixIcon: Icon(Icons.book),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: marksController,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Marks (Out of 100)',
          prefixIcon: Icon(Icons.emoji_events),
        ),
      ),
      const SizedBox(height: 12),
      ElevatedButton.icon(
        onPressed: addResult,
        icon: const Icon(Icons.add),
        label: const Text('Add Result'),
      ),
    ]),
  );
}

class HolidayPage extends StatefulWidget {
  const HolidayPage({super.key});
  @override
  State<HolidayPage> createState() => _HolidayPageState();
}

class _HolidayPageState extends State<HolidayPage> {
  final nameController = TextEditingController();
  DateTime? holidayDate;
  Future<void> addHoliday() async {
    final name = nameController.text.trim();
    if (name.isEmpty || holidayDate == null) return;
    await FirebaseFirestore.instance.collection('holidays').add({
      'name': name,
      'date': holidayDate!.toIso8601String(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    nameController.clear();
    setState(() => holidayDate = null);
  }

  @override
  Widget build(BuildContext context) => simplePage(
    title: 'Holidays',
    collection: 'holidays',
    emptyText: 'No holidays yet',
    icon: Icons.celebration,
    orderBy: 'date',
    descending: false,
    itemTitle: (d) => (d['name'] ?? '').toString(),
    itemSubtitle: (d) =>
        'Date: ${formatDate(DateTime.tryParse('${d['date']}'))}',
    form: formCard('Add Holiday', [
      TextField(
        controller: nameController,
        decoration: const InputDecoration(
          labelText: 'Holiday Name',
          prefixIcon: Icon(Icons.celebration),
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        icon: const Icon(Icons.calendar_month),
        label: Text(
          'Holiday Date: ${holidayDate == null ? 'Select Date' : formatDate(holidayDate)}',
        ),
        onPressed: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: DateTime.now(),
            firstDate: DateTime(2020),
            lastDate: DateTime(2100),
          );
          if (picked != null) setState(() => holidayDate = picked);
        },
      ),
      const SizedBox(height: 12),
      ElevatedButton.icon(
        onPressed: addHoliday,
        icon: const Icon(Icons.add),
        label: const Text('Add Holiday'),
      ),
    ]),
  );
}

class TeacherPage extends StatefulWidget {
  const TeacherPage({super.key});
  @override
  State<TeacherPage> createState() => _TeacherPageState();
}

class _TeacherPageState extends State<TeacherPage> {
  final nameController = TextEditingController();
  final subjectController = TextEditingController();
  final phoneController = TextEditingController();
  Future<void> addTeacher() async {
    final name = nameController.text.trim();
    final subject = subjectController.text.trim();
    final phone = phoneController.text.trim();
    if (name.isEmpty || subject.isEmpty) return;
    await FirebaseFirestore.instance.collection('teachers').add({
      'name': name,
      'subject': subject,
      'phone': phone,
      'createdAt': FieldValue.serverTimestamp(),
    });
    nameController.clear();
    subjectController.clear();
    phoneController.clear();
  }

  @override
  Widget build(BuildContext context) => simplePage(
    title: 'Teachers',
    collection: 'teachers',
    emptyText: 'No teachers yet',
    icon: Icons.groups,
    itemTitle: (d) => (d['name'] ?? '').toString(),
    itemSubtitle: (d) =>
        'Subject: ${d['subject'] ?? ''}\nPhone: ${(d['phone'] ?? '').toString().isEmpty ? 'Not added' : d['phone']}',
    form: formCard('Add Teacher', [
      TextField(
        controller: nameController,
        decoration: const InputDecoration(
          labelText: 'Teacher Name',
          prefixIcon: Icon(Icons.person),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: subjectController,
        decoration: const InputDecoration(
          labelText: 'Subject',
          prefixIcon: Icon(Icons.book),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: phoneController,
        keyboardType: TextInputType.phone,
        decoration: const InputDecoration(
          labelText: 'Phone Number',
          prefixIcon: Icon(Icons.phone),
        ),
      ),
      const SizedBox(height: 12),
      ElevatedButton.icon(
        onPressed: addTeacher,
        icon: const Icon(Icons.add),
        label: const Text('Add Teacher'),
      ),
    ]),
  );
}

class EventPage extends StatefulWidget {
  const EventPage({super.key});
  @override
  State<EventPage> createState() => _EventPageState();
}

class _EventPageState extends State<EventPage> {
  final nameController = TextEditingController();
  DateTime? eventDate;
  Future<void> addEvent() async {
    final name = nameController.text.trim();
    if (name.isEmpty || eventDate == null) return;
    await FirebaseFirestore.instance.collection('events').add({
      'name': name,
      'date': eventDate!.toIso8601String(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    nameController.clear();
    setState(() => eventDate = null);
  }

  @override
  Widget build(BuildContext context) => simplePage(
    title: 'Events',
    collection: 'events',
    emptyText: 'No events yet',
    icon: Icons.event,
    orderBy: 'date',
    descending: false,
    itemTitle: (d) => (d['name'] ?? '').toString(),
    itemSubtitle: (d) =>
        'Date: ${formatDate(DateTime.tryParse('${d['date']}'))}',
    form: formCard('Add Event', [
      TextField(
        controller: nameController,
        decoration: const InputDecoration(
          labelText: 'Event Name',
          prefixIcon: Icon(Icons.event),
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        icon: const Icon(Icons.calendar_month),
        label: Text(
          'Event Date: ${eventDate == null ? 'Select Date' : formatDate(eventDate)}',
        ),
        onPressed: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: DateTime.now(),
            firstDate: DateTime(2020),
            lastDate: DateTime(2100),
          );
          if (picked != null) setState(() => eventDate = picked);
        },
      ),
      const SizedBox(height: 12),
      ElevatedButton.icon(
        onPressed: addEvent,
        icon: const Icon(Icons.add),
        label: const Text('Add Event'),
      ),
    ]),
  );
}

class BookPage extends StatefulWidget {
  const BookPage({super.key});
  @override
  State<BookPage> createState() => _BookPageState();
}

class _BookPageState extends State<BookPage> {
  final titleController = TextEditingController();
  final authorController = TextEditingController();
  Future<void> addBook() async {
    final title = titleController.text.trim();
    final author = authorController.text.trim();
    if (title.isEmpty) return;
    await FirebaseFirestore.instance.collection('books').add({
      'title': title,
      'author': author,
      'createdAt': FieldValue.serverTimestamp(),
    });
    titleController.clear();
    authorController.clear();
  }

  @override
  Widget build(BuildContext context) => simplePage(
    title: 'Library Books',
    collection: 'books',
    emptyText: 'No books yet',
    icon: Icons.menu_book,
    itemTitle: (d) => (d['title'] ?? '').toString(),
    itemSubtitle: (d) =>
        'Author: ${(d['author'] ?? '').toString().isEmpty ? 'Not added' : d['author']}',
    form: formCard('Add Book', [
      TextField(
        controller: titleController,
        decoration: const InputDecoration(
          labelText: 'Book Name',
          prefixIcon: Icon(Icons.menu_book),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: authorController,
        decoration: const InputDecoration(
          labelText: 'Author Name',
          prefixIcon: Icon(Icons.person),
        ),
      ),
      const SizedBox(height: 12),
      ElevatedButton.icon(
        onPressed: addBook,
        icon: const Icon(Icons.add),
        label: const Text('Add Book'),
      ),
    ]),
  );
}

class TransportPage extends StatefulWidget {
  const TransportPage({super.key});
  @override
  State<TransportPage> createState() => _TransportPageState();
}

class _TransportPageState extends State<TransportPage> {
  final busController = TextEditingController();
  final routeController = TextEditingController();
  final driverController = TextEditingController();
  Future<void> addTransport() async {
    final bus = busController.text.trim();
    final route = routeController.text.trim();
    final driver = driverController.text.trim();
    if (bus.isEmpty || route.isEmpty) return;
    await FirebaseFirestore.instance.collection('transport').add({
      'bus': bus,
      'route': route,
      'driver': driver,
      'createdAt': FieldValue.serverTimestamp(),
    });
    busController.clear();
    routeController.clear();
    driverController.clear();
  }

  @override
  Widget build(BuildContext context) => simplePage(
    title: 'Transport',
    collection: 'transport',
    emptyText: 'No transport yet',
    icon: Icons.directions_bus,
    itemTitle: (d) => 'Bus: ${d['bus'] ?? ''}',
    itemSubtitle: (d) =>
        'Route: ${d['route'] ?? ''}\nDriver: ${(d['driver'] ?? '').toString().isEmpty ? 'Not added' : d['driver']}',
    form: formCard('Add Transport', [
      TextField(
        controller: busController,
        decoration: const InputDecoration(
          labelText: 'Bus Number',
          prefixIcon: Icon(Icons.directions_bus),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: routeController,
        decoration: const InputDecoration(
          labelText: 'Route',
          prefixIcon: Icon(Icons.route),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: driverController,
        decoration: const InputDecoration(
          labelText: 'Driver Name',
          prefixIcon: Icon(Icons.person),
        ),
      ),
      const SizedBox(height: 12),
      ElevatedButton.icon(
        onPressed: addTransport,
        icon: const Icon(Icons.add),
        label: const Text('Add Transport'),
      ),
    ]),
  );
}

class GalleryPage extends StatefulWidget {
  const GalleryPage({super.key});
  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  final captionController = TextEditingController();
  String photoBase64 = '';
  Future<void> addPhoto() async {
    if (photoBase64.isEmpty) return;
    await FirebaseFirestore.instance.collection('gallery').add({
      'caption': captionController.text.trim(),
      'photo': photoBase64,
      'createdAt': FieldValue.serverTimestamp(),
    });
    captionController.clear();
    setState(() => photoBase64 = '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gallery')),
      body: Center(
        child: SizedBox(
          width: 800,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (isAdminUser())
                formCard('Add Photo', [
                  Center(
                    child: GestureDetector(
                      onTap: () async {
                        final picked = await pickPhotoBase64();
                        if (picked != null)
                          setState(() => photoBase64 = picked);
                      },
                      child: photoBase64.isEmpty
                          ? const CircleAvatar(
                              radius: 45,
                              backgroundColor: Colors.deepPurple,
                              child: Icon(
                                Icons.camera_alt,
                                color: Colors.white,
                                size: 38,
                              ),
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.memory(
                                base64Decode(photoBase64),
                                width: 220,
                                height: 160,
                                fit: BoxFit.cover,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Center(child: Text('Tap to add photo')),
                  const SizedBox(height: 12),
                  TextField(
                    controller: captionController,
                    decoration: const InputDecoration(
                      labelText: 'Photo Caption',
                      prefixIcon: Icon(Icons.photo_library),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: addPhoto,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Photo'),
                  ),
                ]),
              const SizedBox(height: 12),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('gallery')
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting)
                    return const Center(child: CircularProgressIndicator());
                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty)
                    return const Center(child: Text('No photos yet'));
                  return Column(
                    children: docs.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final photo = (data['photo'] ?? '').toString();
                      return Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (photo.isNotEmpty)
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(16),
                                ),
                                child: Image.memory(
                                  base64Decode(photo),
                                  height: 220,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ListTile(
                              title: Text(
                                (data['caption'] ?? '').toString().isEmpty
                                    ? 'School Photo'
                                    : data['caption'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              trailing: isAdminUser()
                                  ? IconButton(
                                      icon: const Icon(Icons.delete),
                                      onPressed: () => doc.reference.delete(),
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ContactPage extends StatelessWidget {
  const ContactPage({super.key});
  static const String schoolPhone = '7895412369';
  static const String schoolEmail = 'brightfuture@gmail.com';
  static const String schoolAddress = 'Bright Future School, Gujarat';
  void openDetail(
    BuildContext context,
    IconData icon,
    String title,
    String detail,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ContactDetailPage(icon: icon, title: title, detail: detail),
      ),
    );
  }

  Widget contactCard(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    String detail,
  ) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.deepPurple,
          child: Icon(icon, color: Colors.white),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => openDetail(context, icon, title, detail),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contact Us')),
      body: Center(
        child: SizedBox(
          width: 700,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const CircleAvatar(
                radius: 50,
                backgroundColor: Colors.deepPurple,
                child: Icon(Icons.school, size: 54, color: Colors.white),
              ),
              const SizedBox(height: 16),
              const Text(
                'Bright Future School',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              const Text(
                'Learn Today, Lead Tomorrow!',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              contactCard(
                context,
                Icons.location_on,
                'Address',
                schoolAddress,
                'School Name: Bright Future School\n\nAddress: $schoolAddress\n\nPhone: $schoolPhone\nEmail: $schoolEmail',
              ),
              contactCard(
                context,
                Icons.phone,
                'Phone',
                schoolPhone,
                'School Name: Bright Future School\n\nPhone Number: $schoolPhone\n\nCall us for admission and school information.\n\nMorning Time: 7:30 AM - 12:30 PM\nAfternoon Time: 12:30 PM - 5:30 PM',
              ),
              contactCard(
                context,
                Icons.email,
                'Email',
                schoolEmail,
                'School Name: Bright Future School\n\nEmail: $schoolEmail\n\nSend us an email for admission and school information.\n\nPhone: $schoolPhone',
              ),
              contactCard(
                context,
                Icons.wb_sunny,
                'Morning Time',
                'Monday to Saturday, 7:30 AM - 12:30 PM',
                'School Name: Bright Future School\n\nMorning Time\nMonday to Saturday\n7:30 AM - 12:30 PM\n\nPhone: $schoolPhone\nEmail: $schoolEmail',
              ),
              contactCard(
                context,
                Icons.wb_twilight,
                'Afternoon Time',
                'Monday to Saturday, 12:30 PM - 5:30 PM',
                'School Name: Bright Future School\n\nAfternoon Time\nMonday to Saturday\n12:30 PM - 5:30 PM\n\nPhone: $schoolPhone\nEmail: $schoolEmail',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ContactDetailPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;
  const ContactDetailPage({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
  });
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: SizedBox(
          width: 700,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              CircleAvatar(
                radius: 50,
                backgroundColor: Colors.deepPurple,
                child: Icon(icon, size: 54, color: Colors.white),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    detail,
                    style: const TextStyle(fontSize: 18, height: 1.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AchievementPage extends StatefulWidget {
  const AchievementPage({super.key});
  @override
  State<AchievementPage> createState() => _AchievementPageState();
}

class _AchievementPageState extends State<AchievementPage> {
  final titleController = TextEditingController();
  final detailController = TextEditingController();
  Future<void> addAchievement() async {
    final title = titleController.text.trim();
    final detail = detailController.text.trim();
    if (title.isEmpty) return;
    await FirebaseFirestore.instance.collection('achievements').add({
      'title': title,
      'detail': detail,
      'createdAt': FieldValue.serverTimestamp(),
    });
    titleController.clear();
    detailController.clear();
  }

  @override
  Widget build(BuildContext context) => simplePage(
    title: 'Achievements',
    collection: 'achievements',
    emptyText: 'No achievements yet',
    icon: Icons.military_tech,
    itemTitle: (d) => (d['title'] ?? '').toString(),
    itemSubtitle: (d) => (d['detail'] ?? '').toString(),
    form: formCard('Add Achievement', [
      TextField(
        controller: titleController,
        decoration: const InputDecoration(
          labelText: 'Achievement Name',
          prefixIcon: Icon(Icons.military_tech),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: detailController,
        maxLines: 3,
        decoration: const InputDecoration(
          labelText: 'Write Details',
          prefixIcon: Icon(Icons.description),
        ),
      ),
      const SizedBox(height: 12),
      ElevatedButton.icon(
        onPressed: addAchievement,
        icon: const Icon(Icons.add),
        label: const Text('Add Achievement'),
      ),
    ]),
  );
}

class GenericPage extends StatefulWidget {
  final String title;
  final String collection;
  final IconData icon;
  final String label1;
  final String label2;
  const GenericPage({
    super.key,
    required this.title,
    required this.collection,
    required this.icon,
    required this.label1,
    required this.label2,
  });
  @override
  State<GenericPage> createState() => _GenericPageState();
}

class _GenericPageState extends State<GenericPage> {
  final firstController = TextEditingController();
  final secondController = TextEditingController();
  Future<void> addItem() async {
    final first = firstController.text.trim();
    final second = secondController.text.trim();
    if (first.isEmpty) return;
    await FirebaseFirestore.instance.collection(widget.collection).add({
      'title': first,
      'detail': second,
      'createdAt': FieldValue.serverTimestamp(),
    });
    firstController.clear();
    secondController.clear();
  }

  @override
  Widget build(BuildContext context) => simplePage(
    title: widget.title,
    collection: widget.collection,
    emptyText: 'No ${widget.title} yet',
    icon: widget.icon,
    itemTitle: (d) => (d['title'] ?? '').toString(),
    itemSubtitle: (d) => (d['detail'] ?? '').toString(),
    form: formCard('Add ${widget.title}', [
      TextField(
        controller: firstController,
        decoration: InputDecoration(
          labelText: widget.label1,
          prefixIcon: Icon(widget.icon),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: secondController,
        maxLines: 3,
        decoration: InputDecoration(
          labelText: widget.label2,
          prefixIcon: const Icon(Icons.description),
        ),
      ),
      const SizedBox(height: 12),
      ElevatedButton.icon(
        onPressed: addItem,
        icon: const Icon(Icons.add),
        label: Text('Add ${widget.title}'),
      ),
    ]),
  );
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});
  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime selected = DateTime.now();
  final eventController = TextEditingController();
  String eventType = 'Holiday';
  final months = const [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  final shortMonths = const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  Future<void> addEvent() async {
    final name = eventController.text.trim();
    if (name.isEmpty) return;
    await FirebaseFirestore.instance.collection('calendar').add({
      'title': name,
      'type': eventType,
      'detail': formatDate(selected),
      'date': selected.toIso8601String(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    eventController.clear();
  }

  bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
  Color typeColor(String type) {
    if (type == 'Holiday') return Colors.red;
    if (type == 'Open House') return Colors.orange;
    if (type == 'Festival') return Colors.pink;
    if (type == 'Exam') return Colors.green;
    return Colors.deepPurple;
  }

  void showEventBox(DateTime date, List<Map<String, dynamic>> events) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Events on ${formatDate(date)}'),
        content: events.isEmpty
            ? const Text('No event on this date')
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: events
                    .map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Icon(Icons.event, color: typeColor(e['type'])),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e['title'].toString(),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    e['type'].toString(),
                                    style: TextStyle(
                                      color: typeColor(e['type']),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget eventCard(Map<String, dynamic> e) {
    final date = e['date'] as DateTime;
    final color = typeColor(e['type']);
    return Card(
      child: InkWell(
        onTap: () {
          setState(() => selected = date);
          showEventBox(date, [e]);
        },
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: color, width: 8)),
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              SizedBox(
                width: 60,
                child: Column(
                  children: [
                    Text(
                      date.day.toString().padLeft(2, '0'),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    Text(
                      shortMonths[date.month - 1],
                      style: TextStyle(fontSize: 18, color: color),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 50, color: Colors.grey.shade300),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e['title'].toString(),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(e['type'].toString(), style: TextStyle(color: color)),
                  ],
                ),
              ),
              if (isAdminUser() && e['ref'] != null)
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () async {
                    await (e['ref'] as DocumentReference).delete();
                    setState(() {});
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(month.year, month.month, 1);
    final totalDays = DateTime(month.year, month.month + 1, 0).day;
    final startBlank = firstDay.weekday % 7;
    final today = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      body: Center(
        child: SizedBox(
          width: 800,
          child: FutureBuilder<List<QuerySnapshot>>(
            future: Future.wait([
              FirebaseFirestore.instance.collection('calendar').get(),
              FirebaseFirestore.instance.collection('events').get(),
              FirebaseFirestore.instance.collection('holidays').get(),
            ]),
            builder: (context, snapshot) {
              final allEvents = <Map<String, dynamic>>[];
              for (final doc in snapshot.data?[0].docs ?? []) {
                final d = doc.data() as Map<String, dynamic>;
                allEvents.add({
                  'title': d['title'] ?? '',
                  'type': d['type'] ?? 'Event',
                  'date': DateTime.tryParse('${d['date']}'),
                  'ref': doc.reference,
                });
              }
              for (final doc in snapshot.data?[1].docs ?? []) {
                final d = doc.data() as Map<String, dynamic>;
                allEvents.add({
                  'title': d['name'] ?? '',
                  'type': 'Event',
                  'date': DateTime.tryParse('${d['date']}'),
                  'ref': doc.reference,
                });
              }
              for (final doc in snapshot.data?[2].docs ?? []) {
                final d = doc.data() as Map<String, dynamic>;
                allEvents.add({
                  'title': d['name'] ?? '',
                  'type': 'Holiday',
                  'date': DateTime.tryParse('${d['date']}'),
                  'ref': doc.reference,
                });
              }
              allEvents.removeWhere((e) => e['date'] == null);
              final defaultEvents = <Map<String, dynamic>>[
                {
                  'title': 'Christmas Holiday',
                  'type': 'Festival',
                  'date': DateTime(2026, 12, 25),
                  'ref': null,
                },
                {
                  'title': 'New Year Holiday',
                  'type': 'Holiday',
                  'date': DateTime(2027, 1, 1),
                  'ref': null,
                },
                {
                  'title': 'Makar Sankranti Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 1, 14),
                  'ref': null,
                },
                {
                  'title': 'Vasi Uttarayan Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 1, 15),
                  'ref': null,
                },
                {
                  'title': 'Republic Day Holiday',
                  'type': 'Holiday',
                  'date': DateTime(2027, 1, 26),
                  'ref': null,
                },
                {
                  'title': 'Maha Shivratri Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 2, 6),
                  'ref': null,
                },
                {
                  'title': 'Eid-ul-Fitr Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 3, 10),
                  'ref': null,
                },
                {
                  'title': 'Holi Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 3, 22),
                  'ref': null,
                },
                {
                  'title': 'Dhuleti Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 3, 23),
                  'ref': null,
                },
                {
                  'title': 'Ram Navami Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 4, 15),
                  'ref': null,
                },
                {
                  'title': 'Mahavir Jayanti Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 4, 19),
                  'ref': null,
                },
                {
                  'title': 'Good Friday Holiday',
                  'type': 'Holiday',
                  'date': DateTime(2027, 4, 23),
                  'ref': null,
                },
                {
                  'title': 'Gujarat Day Holiday',
                  'type': 'Holiday',
                  'date': DateTime(2027, 5, 1),
                  'ref': null,
                },
                {
                  'title': 'Bakri Eid Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 5, 17),
                  'ref': null,
                },
                {
                  'title': 'Muharram Holiday',
                  'type': 'Holiday',
                  'date': DateTime(2027, 6, 16),
                  'ref': null,
                },
                {
                  'title': 'Rath Yatra Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 7, 4),
                  'ref': null,
                },
                {
                  'title': 'Independence Day Holiday',
                  'type': 'Holiday',
                  'date': DateTime(2027, 8, 15),
                  'ref': null,
                },
                {
                  'title': 'Raksha Bandhan Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 8, 17),
                  'ref': null,
                },
                {
                  'title': 'Janmashtami Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 8, 25),
                  'ref': null,
                },
                {
                  'title': 'Ganesh Chaturthi Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 9, 4),
                  'ref': null,
                },
                {
                  'title': 'Teachers Day',
                  'type': 'Event',
                  'date': DateTime(2027, 9, 5),
                  'ref': null,
                },
                {
                  'title': 'Navratri Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 10, 1),
                  'ref': null,
                },
                {
                  'title': 'Gandhi Jayanti Holiday',
                  'type': 'Holiday',
                  'date': DateTime(2027, 10, 2),
                  'ref': null,
                },
                {
                  'title': 'Dussehra Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 10, 9),
                  'ref': null,
                },
                {
                  'title': 'Diwali Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 10, 28),
                  'ref': null,
                },
                {
                  'title': 'New Year (Bestu Varas) Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 10, 29),
                  'ref': null,
                },
                {
                  'title': 'Bhai Dooj Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 10, 30),
                  'ref': null,
                },
                {
                  'title': 'Labh Pancham Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 11, 2),
                  'ref': null,
                },
                {
                  'title': 'Guru Nanak Jayanti Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 11, 13),
                  'ref': null,
                },
                {
                  'title': 'Childrens Day',
                  'type': 'Event',
                  'date': DateTime(2027, 11, 14),
                  'ref': null,
                },
                {
                  'title': 'Christmas Holiday',
                  'type': 'Festival',
                  'date': DateTime(2027, 12, 25),
                  'ref': null,
                },
              ];
              for (final e in defaultEvents) {
                if (!allEvents.any(
                  (a) =>
                      a['title'] == e['title'] && sameDay(a['date'], e['date']),
                )) {
                  allEvents.add(e);
                }
              }
              allEvents.sort(
                (a, b) =>
                    (a['date'] as DateTime).compareTo(b['date'] as DateTime),
              );
              final monthEvents = allEvents
                  .where(
                    (e) =>
                        e['date'].year == month.year &&
                        e['date'].month == month.month,
                  )
                  .toList();
              final selectedEvents = allEvents
                  .where((e) => sameDay(e['date'], selected))
                  .toList();
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.chevron_left),
                                onPressed: () => setState(
                                  () => month = DateTime(
                                    month.year,
                                    month.month - 1,
                                  ),
                                ),
                              ),
                              Text(
                                '${months[month.month - 1]}, ${month.year}',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.chevron_right),
                                onPressed: () => setState(
                                  () => month = DateTime(
                                    month.year,
                                    month.month + 1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children:
                                const [
                                      'Sun',
                                      'Mon',
                                      'Tue',
                                      'Wed',
                                      'Thu',
                                      'Fri',
                                      'Sat',
                                    ]
                                    .map(
                                      (day) => Expanded(
                                        child: Text(
                                          day,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.deepPurple,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                          ),
                          const SizedBox(height: 8),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: startBlank + totalDays,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 7,
                                ),
                            itemBuilder: (context, index) {
                              if (index < startBlank) return const SizedBox();
                              final day = index - startBlank + 1;
                              final date = DateTime(
                                month.year,
                                month.month,
                                day,
                              );
                              final isToday = sameDay(date, today);
                              final isSelected = sameDay(date, selected);
                              final dayEvents = allEvents
                                  .where((e) => sameDay(e['date'], date))
                                  .toList();
                              return InkWell(
                                onTap: () {
                                  setState(() => selected = date);
                                  showEventBox(date, dayEvents);
                                },
                                child: Container(
                                  margin: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: isToday
                                        ? Colors.deepPurple
                                        : isSelected
                                        ? Colors.deepPurple.shade100
                                        : null,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '$day',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: isToday
                                              ? Colors.white
                                              : date.weekday == DateTime.sunday
                                              ? Colors.orange
                                              : null,
                                        ),
                                      ),
                                      if (dayEvents.isNotEmpty)
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: dayEvents
                                              .take(3)
                                              .map(
                                                (e) => Container(
                                                  margin:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 1,
                                                      ),
                                                  width: 6,
                                                  height: 6,
                                                  decoration: BoxDecoration(
                                                    color: isToday
                                                        ? Colors.white
                                                        : typeColor(e['type']),
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Events on ${formatDate(selected)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (selectedEvents.isEmpty)
                    const Card(
                      child: ListTile(title: Text('No event on this date')),
                    )
                  else
                    ...selectedEvents.map(eventCard),
                  const SizedBox(height: 12),
                  const Text(
                    'All Events This Month',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (monthEvents.isEmpty)
                    const Card(
                      child: ListTile(title: Text('No events this month')),
                    )
                  else
                    ...monthEvents.map(eventCard),
                  const SizedBox(height: 12),
                  if (isAdminUser())
                    formCard('Add Event on ${formatDate(selected)}', [
                      DropdownButtonFormField<String>(
                        value: eventType,
                        decoration: const InputDecoration(
                          labelText: 'Event Type',
                          prefixIcon: Icon(Icons.category),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Holiday',
                            child: Text('Holiday'),
                          ),
                          DropdownMenuItem(
                            value: 'Open House',
                            child: Text('Open House'),
                          ),
                          DropdownMenuItem(
                            value: 'Festival',
                            child: Text('Festival'),
                          ),
                          DropdownMenuItem(value: 'Exam', child: Text('Exam')),
                          DropdownMenuItem(
                            value: 'Event',
                            child: Text('Event'),
                          ),
                        ],
                        onChanged: (v) =>
                            setState(() => eventType = v ?? 'Holiday'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: eventController,
                        decoration: const InputDecoration(
                          labelText: 'Event Name (Open House)',
                          prefixIcon: Icon(Icons.event),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () async {
                          await addEvent();
                          setState(() {});
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add Event'),
                      ),
                    ]),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class ModulesPage extends StatelessWidget {
  const ModulesPage({super.key});
  Widget section(
    BuildContext context,
    String title,
    List<(IconData, String, Widget)> items,
  ) {
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.folder, color: Colors.deepPurple),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        children: items
            .map(
              (item) => ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.deepPurple,
                  child: Icon(item.$1, color: Colors.white, size: 20),
                ),
                title: Text(item.$2),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => item.$3),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const infoDesk = ContactPage();
    const calendar = CalendarPage();
    const circular = NoticePage();
    const attendance = AttendancePage();
    const homework = HomeworkPage();
    const timetable = TimetablePage();
    return Scaffold(
      appBar: AppBar(title: const Text('Modules')),
      body: Center(
        child: SizedBox(
          width: 800,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              section(context, 'Favourites', [
                (Icons.info, 'Info Desk', infoDesk),
                (Icons.calendar_month, 'Calendar', calendar),
                (Icons.campaign, 'Circular', circular),
                (Icons.how_to_reg, 'Attendance', attendance),
                (Icons.assignment, 'Home Work', homework),
                (Icons.schedule, 'Time Table', timetable),
              ]),
              section(context, 'Academics', [
                (Icons.how_to_reg, 'Attendance', attendance),
                (Icons.assignment, 'Home Work', homework),
                (Icons.schedule, 'Time Table', timetable),
                (
                  Icons.task,
                  'Assignment',
                  const GenericPage(
                    title: 'Assignment',
                    collection: 'assignments',
                    icon: Icons.task,
                    label1: 'Assignment Name',
                    label2: 'Details',
                  ),
                ),
                (Icons.edit_note, 'Exam Schedule', const ExamPage()),
                (Icons.emoji_events, 'Result', const ResultPage()),
                (
                  Icons.description,
                  'Result Sheet',
                  const GenericPage(
                    title: 'Result Sheet',
                    collection: 'resultSheets',
                    icon: Icons.description,
                    label1: 'Student Name',
                    label2: 'Result Details',
                  ),
                ),
                (
                  Icons.class_,
                  'My Class',
                  const GenericPage(
                    title: 'My Class',
                    collection: 'myClass',
                    icon: Icons.class_,
                    label1: 'Class Name',
                    label2: 'Class Details',
                  ),
                ),
                (
                  Icons.folder,
                  'Document List',
                  const GenericPage(
                    title: 'Document List',
                    collection: 'documents',
                    icon: Icons.folder,
                    label1: 'Document Name',
                    label2: 'Document Details',
                  ),
                ),
              ]),
              section(context, 'Communication', [
                (Icons.calendar_month, 'Calendar', calendar),
                (Icons.campaign, 'Circular', circular),
                (
                  Icons.help,
                  'Query',
                  const GenericPage(
                    title: 'Query',
                    collection: 'queries',
                    icon: Icons.help,
                    label1: 'Your Question',
                    label2: 'Details',
                  ),
                ),
                (
                  Icons.queue,
                  'Query Queue',
                  const GenericPage(
                    title: 'Query Queue',
                    collection: 'queryQueue',
                    icon: Icons.queue,
                    label1: 'Query Name',
                    label2: 'Status',
                  ),
                ),
                (
                  Icons.poll,
                  'Poll',
                  const GenericPage(
                    title: 'Poll',
                    collection: 'polls',
                    icon: Icons.poll,
                    label1: 'Poll Question',
                    label2: 'Options',
                  ),
                ),
                (
                  Icons.feedback,
                  'Feedback',
                  const GenericPage(
                    title: 'Feedback',
                    collection: 'feedback',
                    icon: Icons.feedback,
                    label1: 'Your Name',
                    label2: 'Write Feedback',
                  ),
                ),
              ]),
              section(context, 'Services', [
                (Icons.currency_rupee, 'Fees', const PendingPage()),
                (
                  Icons.event_busy,
                  'Student Leave',
                  const GenericPage(
                    title: 'Student Leave',
                    collection: 'studentLeave',
                    icon: Icons.event_busy,
                    label1: 'Student Name',
                    label2: 'Leave Reason and Date',
                  ),
                ),
                (
                  Icons.restaurant,
                  'Canteen',
                  const GenericPage(
                    title: 'Canteen',
                    collection: 'canteen',
                    icon: Icons.restaurant,
                    label1: 'Food Item',
                    label2: 'Price and Details',
                  ),
                ),
              ]),
              section(context, 'Social Media', [
                (Icons.photo_library, 'Gallery', const GalleryPage()),
                (
                  Icons.video_library,
                  'Video',
                  const GenericPage(
                    title: 'Video',
                    collection: 'videos',
                    icon: Icons.video_library,
                    label1: 'Video Name',
                    label2: 'Video Link',
                  ),
                ),
              ]),
              section(context, 'Other Modules', [
                (
                  Icons.checklist,
                  'My Task',
                  const GenericPage(
                    title: 'My Task',
                    collection: 'myTasks',
                    icon: Icons.checklist,
                    label1: 'Task Name',
                    label2: 'Task Details',
                  ),
                ),
                (
                  Icons.psychology,
                  'Behaviour',
                  const GenericPage(
                    title: 'Behaviour',
                    collection: 'behaviour',
                    icon: Icons.psychology,
                    label1: 'Student Name',
                    label2: 'Behaviour Details',
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class UserHomePage extends StatefulWidget {
  final bool darkMode;
  final VoidCallback onToggleTheme;
  const UserHomePage({
    super.key,
    required this.darkMode,
    required this.onToggleTheme,
  });
  @override
  State<UserHomePage> createState() => _UserHomePageState();
}

class _UserHomePageState extends State<UserHomePage> {
  StreamSubscription<QuerySnapshot>? homeworkSub;
  bool firstHomeworkLoad = true;
  @override
  void initState() {
    super.initState();
    checkPendingFees();
    listenHomework();
  }

  @override
  void dispose() {
    homeworkSub?.cancel();
    super.dispose();
  }

  void listenHomework() {
    homeworkSub = FirebaseFirestore.instance
        .collection('homework')
        .snapshots()
        .listen((snapshot) {
          if (firstHomeworkLoad) {
            firstHomeworkLoad = false;
            return;
          }
          for (final change in snapshot.docChanges) {
            if (change.type == DocumentChangeType.added) {
              final data = change.doc.data() as Map<String, dynamic>? ?? {};
              if (!mounted) return;
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('🔔 New Homework - ${data['subject'] ?? ''}'),
                  content: Text((data['work'] ?? '').toString()),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const HomeworkPage(),
                          ),
                        );
                      },
                      child: const Text('View Homework'),
                    ),
                  ],
                ),
              );
            }
          }
        });
  }

  Future<void> checkPendingFees() async {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    final userName = email.split('@').first.toLowerCase();
    final snapshot = await FirebaseFirestore.instance
        .collection('students')
        .get();
    int pending = 0;
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final studentName = (data['name'] ?? '').toString().toLowerCase();
      final studentEmail = (data['email'] ?? '').toString().toLowerCase();
      if (!(data['feesPaid'] ?? false) &&
          (studentName == userName || studentEmail == email.toLowerCase()))
        pending++;
    }
    if (!mounted || pending == 0) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Fees Pending'),
        content: const Text(
          'Your current fees is pending.\nView pending fees in Fees module.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PendingPage()),
              );
            },
            child: const Text('View Pending Fees'),
          ),
        ],
      ),
    );
  }

  Widget activityBox(IconData icon, String title, Widget page) {
    return Expanded(
      child: Card(
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => page),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.deepPurple,
                  child: Icon(icon, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bright Future School'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            tooltip: 'Notifications',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const NotificationPage()),
            ),
          ),
          IconButton(
            icon: Icon(widget.darkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 1)
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ModulesPage()),
            );
          else if (index == 2)
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const PendingPage()),
            );
          else if (index == 3)
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => UserProfilePage(
                  darkMode: widget.darkMode,
                  onToggleTheme: widget.onToggleTheme,
                ),
              ),
            );
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.grid_view), label: 'Modules'),
          NavigationDestination(
            icon: Icon(Icons.currency_rupee),
            label: 'Fees',
          ),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
      body: Center(
        child: SizedBox(
          width: 800,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const CircleAvatar(
                radius: 50,
                backgroundColor: Colors.deepPurple,
                child: Icon(Icons.school, size: 54, color: Colors.white),
              ),
              const SizedBox(height: 16),
              const Text(
                'Welcome to Bright Future School',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              const Text(
                'Recent Updates',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              FutureBuilder<List<QuerySnapshot>>(
                future: Future.wait([
                  FirebaseFirestore.instance.collection('homework').get(),
                  FirebaseFirestore.instance.collection('students').get(),
                ]),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting)
                    return const Center(child: CircularProgressIndicator());
                  final email = FirebaseAuth.instance.currentUser?.email ?? '';
                  final userName = email.split('@').first.toLowerCase();
                  final updates = <(IconData, String, String, Widget)>[];
                  for (final doc in snapshot.data?[1].docs ?? []) {
                    final d = doc.data() as Map<String, dynamic>;
                    final studentName = (d['name'] ?? '')
                        .toString()
                        .toLowerCase();
                    final studentEmail = (d['email'] ?? '')
                        .toString()
                        .toLowerCase();
                    if (studentName == userName ||
                        studentEmail == email.toLowerCase()) {
                      if (d['feesPaid'] ?? false) {
                        updates.add((
                          Icons.check_circle,
                          'Fees is paid',
                          'Your fees payment is completed',
                          const PendingPage(),
                        ));
                      } else {
                        updates.add((
                          Icons.pending_actions,
                          'Fees Pending',
                          'Your fees of ${d['fees'] ?? ''} is pending',
                          const PendingPage(),
                        ));
                      }
                      if (d['attendance'] != 'Present') {
                        updates.add((
                          Icons.person_off,
                          '${d['name']} is absent',
                          'You are marked absent today',
                          const AttendancePage(),
                        ));
                      }
                    }
                  }
                  for (final doc in snapshot.data?[0].docs ?? []) {
                    final d = doc.data() as Map<String, dynamic>;
                    updates.add((
                      Icons.assignment,
                      'Home Work - ${d['subject'] ?? ''}',
                      (d['work'] ?? '').toString(),
                      const HomeworkPage(),
                    ));
                  }
                  if (updates.isEmpty)
                    return const Card(
                      child: ListTile(title: Text('No recent updates')),
                    );
                  return Column(
                    children: updates
                        .map(
                          (item) => Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.deepPurple,
                                child: Icon(
                                  item.$1,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                item.$2,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(item.$3),
                              trailing: const Icon(
                                Icons.arrow_forward_ios,
                                size: 16,
                              ),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => item.$4,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 20),
              const Text(
                'Daily Activities',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  activityBox(Icons.info, 'Info', const ContactPage()),
                  activityBox(
                    Icons.calendar_month,
                    'Calendar',
                    const CalendarPage(),
                  ),
                  activityBox(Icons.campaign, 'Circular', const NoticePage()),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NotificationPage extends StatelessWidget {
  const NotificationPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: Center(
        child: SizedBox(
          width: 800,
          child: FutureBuilder<List<QuerySnapshot>>(
            future: Future.wait([
              FirebaseFirestore.instance.collection('homework').get(),
              FirebaseFirestore.instance.collection('timetable').get(),
              FirebaseFirestore.instance.collection('events').get(),
              FirebaseFirestore.instance.collection('calendar').get(),
              FirebaseFirestore.instance.collection('notices').get(),
              FirebaseFirestore.instance.collection('students').get(),
            ]),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Center(child: CircularProgressIndicator());
              final items = <(IconData, String, String, Widget)>[];
              final email = FirebaseAuth.instance.currentUser?.email ?? '';
              final userName = email.split('@').first.toLowerCase();
              for (final doc in snapshot.data?[5].docs ?? []) {
                final d = doc.data() as Map<String, dynamic>;
                final studentName = (d['name'] ?? '').toString().toLowerCase();
                final studentEmail = (d['email'] ?? '')
                    .toString()
                    .toLowerCase();
                if (studentName == userName ||
                    studentEmail == email.toLowerCase()) {
                  if (d['feesPaid'] ?? false) {
                    items.add((
                      Icons.check_circle,
                      'Fees is paid',
                      'Your fees payment is completed',
                      const PendingPage(),
                    ));
                  } else {
                    items.add((
                      Icons.pending_actions,
                      'Fees Pending',
                      'Your fees of ${d['fees'] ?? ''} is pending',
                      const PendingPage(),
                    ));
                  }
                  if (d['attendance'] != 'Present') {
                    items.add((
                      Icons.person_off,
                      '${d['name']} is absent',
                      'You are marked absent today',
                      const AttendancePage(),
                    ));
                  }
                }
              }
              for (final doc in snapshot.data?[0].docs ?? []) {
                final d = doc.data() as Map<String, dynamic>;
                items.add((
                  Icons.assignment,
                  'Home Work - ${d['subject'] ?? ''}',
                  (d['work'] ?? '').toString(),
                  const HomeworkPage(),
                ));
              }
              for (final doc in snapshot.data?[1].docs ?? []) {
                final d = doc.data() as Map<String, dynamic>;
                items.add((
                  Icons.schedule,
                  'Time Table - ${d['day'] ?? ''}',
                  '${d['subject'] ?? ''} at ${d['time'] ?? ''}',
                  const TimetablePage(),
                ));
              }
              for (final doc in snapshot.data?[2].docs ?? []) {
                final d = doc.data() as Map<String, dynamic>;
                items.add((
                  Icons.event,
                  'Event - ${d['name'] ?? ''}',
                  'Date: ${formatDate(DateTime.tryParse('${d['date']}'))}',
                  const EventPage(),
                ));
              }
              for (final doc in snapshot.data?[3].docs ?? []) {
                final d = doc.data() as Map<String, dynamic>;
                items.add((
                  Icons.calendar_month,
                  '${d['type'] ?? 'Calendar'} - ${d['title'] ?? ''}',
                  (d['detail'] ?? '').toString(),
                  const CalendarPage(),
                ));
              }
              for (final doc in snapshot.data?[4].docs ?? []) {
                final d = doc.data() as Map<String, dynamic>;
                items.add((
                  Icons.campaign,
                  'Circular',
                  (d['text'] ?? '').toString(),
                  const NoticePage(),
                ));
              }
              if (items.isEmpty)
                return const Center(child: Text('No notifications'));
              return ListView(
                padding: const EdgeInsets.all(16),
                children: items
                    .map(
                      (item) => Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.deepPurple,
                            child: Icon(item.$1, color: Colors.white, size: 20),
                          ),
                          title: Text(
                            item.$2,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(item.$3),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => item.$4),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ),
      ),
    );
  }
}

Widget profileSection(String title, List<(IconData, String, String)> rows) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 16),
      Text(
        title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Card(
        child: Column(
          children: rows
              .map(
                (row) => ListTile(
                  leading: Icon(row.$1, color: Colors.deepPurple),
                  title: Text(row.$2),
                  subtitle: Text(row.$3),
                ),
              )
              .toList(),
        ),
      ),
    ],
  );
}

class UserProfilePage extends StatelessWidget {
  final bool darkMode;
  final VoidCallback onToggleTheme;
  const UserProfilePage({
    super.key,
    required this.darkMode,
    required this.onToggleTheme,
  });
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? '';
    final name = email.split('@').first;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit Profile',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const EditProfilePage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => SettingsPage(
                  darkMode: darkMode,
                  onToggleTheme: onToggleTheme,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: SizedBox(
          width: 800,
          child: StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(user?.uid)
                .snapshots(),
            builder: (context, snapshot) {
              final data = snapshot.data?.data() as Map<String, dynamic>? ?? {};
              String value(String key, String fallback) =>
                  (data[key] ?? '').toString().isEmpty
                  ? fallback
                  : data[key].toString();
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Center(
                    child: (data['photo'] ?? '').toString().isEmpty
                        ? const CircleAvatar(
                            radius: 50,
                            backgroundColor: Colors.deepPurple,
                            child: Icon(
                              Icons.person,
                              size: 54,
                              color: Colors.white,
                            ),
                          )
                        : CircleAvatar(
                            radius: 50,
                            backgroundImage: MemoryImage(
                              base64Decode(data['photo'].toString()),
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    value('name', name),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  Text(email, textAlign: TextAlign.center),
                  profileSection('Organization', [
                    (
                      Icons.location_on,
                      'School Address',
                      value('schoolAddress', 'Bright Future School, Gujarat'),
                    ),
                    (Icons.school, 'Batch', value('batch', '2026-27')),
                    (
                      Icons.class_,
                      'Class Division',
                      value('classDivision', 'Class 10 - A'),
                    ),
                    (Icons.badge, 'Student Roll No', value('rollNo', '1')),
                  ]),
                  profileSection('Personal Info', [
                    (Icons.person, 'Gender', value('gender', 'Not added')),
                    (Icons.cake, 'Date of Birth', value('dob', 'Not added')),
                  ]),
                  profileSection('Contact Info', [
                    (
                      Icons.home,
                      'Student Address',
                      value('address', 'Not added'),
                    ),
                    (
                      Icons.phone,
                      'Parent Mobile No',
                      value('parentMobile', 'Not added'),
                    ),
                    (Icons.email, 'Student Email', email),
                  ]),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EditProfilePage(),
                      ),
                    ),
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit Profile'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SettingsPage(
                          darkMode: darkMode,
                          onToggleTheme: onToggleTheme,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.settings),
                    label: const Text('Settings'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final name = TextEditingController();
  final schoolAddress = TextEditingController();
  final classDivision = TextEditingController();
  final rollNo = TextEditingController();
  final address = TextEditingController();
  final parentMobile = TextEditingController();
  String batch = '2026-27';
  String gender = 'Male';
  DateTime? dob;
  String photoBase64 = '';
  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user?.uid)
        .get();
    final data = doc.data() ?? {};
    setState(() {
      name.text = (data['name'] ?? user?.email?.split('@').first ?? '')
          .toString();
      schoolAddress.text =
          (data['schoolAddress'] ?? 'Bright Future School, Gujarat').toString();
      batch = (data['batch'] ?? '2026-27').toString();
      classDivision.text = (data['classDivision'] ?? 'Class 10 - A').toString();
      rollNo.text = (data['rollNo'] ?? '1').toString();
      gender = (data['gender'] ?? 'Male').toString();
      dob = DateTime.tryParse('${data['dobDate']}');
      address.text = (data['address'] ?? '').toString();
      parentMobile.text = (data['parentMobile'] ?? '').toString();
      photoBase64 = (data['photo'] ?? '').toString();
    });
  }

  Future<void> saveProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      await FirebaseFirestore.instance.collection('users').doc(user?.uid).set({
        'name': name.text.trim(),
        'schoolAddress': schoolAddress.text.trim(),
        'batch': batch,
        'classDivision': classDivision.text.trim(),
        'rollNo': rollNo.text.trim(),
        'gender': gender,
        'dob': dob == null ? '' : formatDate(dob),
        'dobDate': dob?.toIso8601String() ?? '',
        'address': address.text.trim(),
        'parentMobile': parentMobile.text.trim(),
        'photo': photoBase64,
      }, SetOptions(merge: true));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved successfully')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: Center(
        child: SizedBox(
          width: 700,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: GestureDetector(
                  onTap: () async {
                    final picked = await pickPhotoBase64();
                    if (picked != null) setState(() => photoBase64 = picked);
                  },
                  child: Stack(
                    children: [
                      photoBase64.isEmpty
                          ? const CircleAvatar(
                              radius: 45,
                              backgroundColor: Colors.deepPurple,
                              child: Icon(
                                Icons.person,
                                size: 48,
                                color: Colors.white,
                              ),
                            )
                          : CircleAvatar(
                              radius: 45,
                              backgroundImage: MemoryImage(
                                base64Decode(photoBase64),
                              ),
                            ),
                      const Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.camera_alt,
                            size: 18,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Center(child: Text('Tap to add photo')),
              const SizedBox(height: 16),
              TextField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: 'Student Name',
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: schoolAddress,
                decoration: const InputDecoration(
                  labelText: 'School Address',
                  prefixIcon: Icon(Icons.location_on),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: batch,
                decoration: const InputDecoration(
                  labelText: 'Batch',
                  prefixIcon: Icon(Icons.school),
                ),
                items: const [
                  DropdownMenuItem(value: '2025-26', child: Text('2025-26')),
                  DropdownMenuItem(value: '2026-27', child: Text('2026-27')),
                  DropdownMenuItem(value: '2027-28', child: Text('2027-28')),
                ],
                onChanged: (v) => setState(() => batch = v ?? '2026-27'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: classDivision,
                decoration: const InputDecoration(
                  labelText: 'Class Division (Class 10 - A)',
                  prefixIcon: Icon(Icons.class_),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: rollNo,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Student Roll No',
                  prefixIcon: Icon(Icons.badge),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: gender,
                decoration: const InputDecoration(
                  labelText: 'Gender',
                  prefixIcon: Icon(Icons.person),
                ),
                items: const [
                  DropdownMenuItem(value: 'Male', child: Text('Male')),
                  DropdownMenuItem(value: 'Female', child: Text('Female')),
                ],
                onChanged: (v) => setState(() => gender = v ?? 'Male'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.cake),
                label: Text(
                  'Date of Birth: ${dob == null ? 'Select Date' : formatDate(dob)}',
                ),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: dob ?? DateTime(2010),
                    firstDate: DateTime(1990),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setState(() => dob = picked);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: address,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Student Address',
                  prefixIcon: Icon(Icons.home),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: parentMobile,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Parent Mobile No',
                  prefixIcon: Icon(Icons.phone),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: saveProfile,
                icon: const Icon(Icons.save),
                label: const Text('Save Profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsPage extends StatefulWidget {
  final bool darkMode;
  final VoidCallback onToggleTheme;
  const SettingsPage({
    super.key,
    required this.darkMode,
    required this.onToggleTheme,
  });
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String batch = '2026-27';
  String language = 'English';
  String fontSize = 'Normal';
  String savedBatch = '2026-27';
  String savedLanguage = 'English';
  String savedFontSize = 'Normal';
  @override
  void initState() {
    super.initState();
    loadPrefs();
  }

  Future<void> loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      batch = savedBatch = prefs.getString('batch') ?? '2026-27';
      language = savedLanguage = prefs.getString('language') ?? 'English';
      fontSize = savedFontSize = prefs.getString('fontSize') ?? 'Normal';
    });
  }

  Future<void> syncData() async {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    final userName = email.split('@').first.toLowerCase();
    final snapshot = await FirebaseFirestore.instance
        .collection('students')
        .get();
    int pending = 0;
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final studentName = (data['name'] ?? '').toString().toLowerCase();
      final studentEmail = (data['email'] ?? '').toString().toLowerCase();
      if (!(data['feesPaid'] ?? false) &&
          (studentName == userName || studentEmail == email.toLowerCase()))
        pending++;
    }
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(pending == 0 ? 'Fees is paid' : 'Fees Pending'),
        content: Text(
          pending == 0 ? 'Your fees payment is completed.' : 'Your current fees is pending.\nView pending fees in Fees module.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (pending > 0)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PendingPage()),
                );
              },
              child: const Text('View Pending Fees'),
            ),
        ],
      ),
    );
  }

  void showTextDialog(String title, String text) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? '';
    final name = email.split('@').first;
    final studentId = (user?.uid ?? '').length > 8
        ? user!.uid.substring(0, 8)
        : user?.uid ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: SizedBox(
          width: 800,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(user?.uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  final data =
                      snapshot.data?.data() as Map<String, dynamic>? ?? {};
                  final photo = (data['photo'] ?? '').toString();
                  final profileName = (data['name'] ?? '').toString().isEmpty
                      ? name
                      : data['name'].toString();
                  final classDivision =
                      (data['classDivision'] ?? '').toString().isEmpty
                      ? 'Class 10 - A'
                      : data['classDivision'].toString();
                  return Column(
                    children: [
                      Center(
                        child: photo.isEmpty
                            ? const CircleAvatar(
                                radius: 45,
                                backgroundColor: Colors.deepPurple,
                                child: Icon(
                                  Icons.person,
                                  size: 48,
                                  color: Colors.white,
                                ),
                              )
                            : CircleAvatar(
                                radius: 45,
                                backgroundImage: MemoryImage(
                                  base64Decode(photo),
                                ),
                              ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        profileName,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Text(classDivision, textAlign: TextAlign.center),
                    ],
                  );
                },
              ),
              profileSection('Account Action', [
                (
                  Icons.manage_accounts,
                  'Manage Account',
                  '$name\nMorning / Afternoon Class\nStudent ID: $studentId',
                ),
              ]),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.sync, color: Colors.deepPurple),
                  title: const Text('Sync Data'),
                  subtitle: const Text('Tap to sync and check pending fees'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: syncData,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Preferences',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        value: batch,
                        decoration: const InputDecoration(
                          labelText: 'Change Batch',
                          prefixIcon: Icon(Icons.school),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: '2025-26',
                            child: Text('2025-26'),
                          ),
                          DropdownMenuItem(
                            value: '2026-27',
                            child: Text('2026-27'),
                          ),
                          DropdownMenuItem(
                            value: '2027-28',
                            child: Text('2027-28'),
                          ),
                        ],
                        onChanged: (v) =>
                            setState(() => batch = v ?? '2026-27'),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: language,
                        decoration: const InputDecoration(
                          labelText: 'Language',
                          prefixIcon: Icon(Icons.language),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Hindi',
                            child: Text('Hindi'),
                          ),
                          DropdownMenuItem(
                            value: 'English',
                            child: Text('English'),
                          ),
                          DropdownMenuItem(
                            value: 'Gujarati',
                            child: Text('Gujarati'),
                          ),
                        ],
                        onChanged: (v) =>
                            setState(() => language = v ?? 'English'),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Font Size',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      RadioListTile<String>(
                        title: const Text('Small'),
                        value: 'Small',
                        groupValue: fontSize,
                        onChanged: (v) =>
                            setState(() => fontSize = v ?? 'Normal'),
                      ),
                      RadioListTile<String>(
                        title: const Text('Normal'),
                        value: 'Normal',
                        groupValue: fontSize,
                        onChanged: (v) =>
                            setState(() => fontSize = v ?? 'Normal'),
                      ),
                      RadioListTile<String>(
                        title: const Text('Large'),
                        value: 'Large',
                        groupValue: fontSize,
                        onChanged: (v) =>
                            setState(() => fontSize = v ?? 'Normal'),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => setState(() {
                                batch = savedBatch;
                                language = savedLanguage;
                                fontSize = savedFontSize;
                              }),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                final prefs =
                                    await SharedPreferences.getInstance();
                                await prefs.setString('batch', batch);
                                await prefs.setString('language', language);
                                await prefs.setString('fontSize', fontSize);
                                setState(() {
                                  savedBatch = batch;
                                  savedLanguage = language;
                                  savedFontSize = fontSize;
                                });
                                if (mounted)
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Preferences applied'),
                                    ),
                                  );
                              },
                              child: const Text('Apply'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.info, color: Colors.deepPurple),
                  title: const Text('About Us'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => showTextDialog(
                    'About Us',
                    'Bright Future School\nLearn Today, Lead Tomorrow!\n\nPhone: 7895412369\nEmail: brightfuture@gmail.com\nMorning Time: 7:30 AM - 12:30 PM\nAfternoon Time: 12:30 PM - 5:30 PM',
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.privacy_tip,
                    color: Colors.deepPurple,
                  ),
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => showTextDialog(
                    'Privacy Policy',
                    'Your student information is used only for school purposes like attendance, fees, homework and results. We do not share your personal information with others.',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => FirebaseAuth.instance.signOut(),
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
