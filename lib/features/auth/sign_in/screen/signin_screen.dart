import 'package:fitova/features/home/screen/home_page_screen.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../../core/widgets/custom_text_field.dart';
import '../../enter_gym_id/screen/enter_gym_id.dart';
import '../../reset_password/screen/forget_password.dart';

class SignInScreen extends StatefulWidget {
  static const String routName = 'SignInScreen';
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  bool rememberMe = false;
  String? _selectedGymName;
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool loading = false;
  bool obscure = true;

  @override
  void initState() {
    super.initState();
    _loadGymName();
    _loadRememberedUser();
  }
  Future<void> _loadRememberedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final savedRemember = prefs.getBool('rememberMe') ?? false;

    if (savedRemember) {
      emailController.text = prefs.getString('savedEmail') ?? '';
      passwordController.text = prefs.getString('savedPassword') ?? '';
    }

    if (!mounted) return;
    setState(() {
      rememberMe = savedRemember;
    });
  }
  Future<void> _loadGymName() async {
    final prefs = await SharedPreferences.getInstance();
    final gymName = prefs.getString('selectedGymName');
    if (!mounted) return;
    setState(() => _selectedGymName = gymName);
  }

  void showGreenSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: Colors.transparent,
        content: Container(
          alignment: Alignment.center,
          height: 6.h,
          width: 100.w,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            color: const Color.fromRGBO(148, 246, 8, 1),
          ),
          child: Text(
            message,
            style: TextStyle(
              fontSize: 16.sp,
              color: Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> doLogin() async {
    final  email = emailController.text.trim();
    final pass = passwordController.text;

    if (email.isEmpty || pass.isEmpty) {
      showGreenSnack('Enter your email and password');
      return;
    }

    setState(() => loading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final selectedGymId = prefs.getString('selectedGymId');

      // Gym code required
      if (selectedGymId == null || selectedGymId.isEmpty) {
        showGreenSnack('Please enter the gym code first.');
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed(EnterGymId.routName);
        return;
      }

      // 1) Firebase Auth login
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: pass,
      );

      final uid = cred.user!.uid;

      // 2) Get user document from Firestore
      final userDoc =
      await FirebaseFirestore.instance.collection('users').doc(uid).get();

      if (!userDoc.exists) {
        await FirebaseAuth.instance.signOut();
        throw 'The account is not linked to any data in the system (Firestore users).';
      }

      final userData = userDoc.data()!;
      final userGymId = userData['gymId'] as String?;
      final userRole = (userData['role'] as String?) ?? 'player';
      final userNumericId = (userData['numericId']?.toString()) ?? 'Not set';

      // 3) Check gym link
      if (userGymId == null || userGymId.isEmpty) {
        await FirebaseAuth.instance.signOut();
        throw 'This account is not linked to any club.';
      }

      if (userGymId != selectedGymId) {
        await FirebaseAuth.instance.signOut();
        throw 'This account does not belong to the current club.';
      }

      // 4) Save user info
      await prefs.setString('userRole', userRole);
      await prefs.setString('userNumericId', userNumericId);
      await prefs.setString('userEmail', email);
      await prefs.setString(
        'userName',
        (userData['fullName'] ?? 'User').toString(),
      );
      final prefskeep = await SharedPreferences.getInstance();

      await prefskeep.setBool('rememberMe', rememberMe);

      if (rememberMe) {
        await prefskeep.setString('savedEmail', emailController.text.trim());
        await prefskeep.setString('savedPassword', passwordController.text);
      } else {
        await prefskeep.remove('savedEmail');
        await prefskeep.remove('savedPassword');
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(HomePageScreen.routName);
    } catch (e) {
      String msg = 'Login failed. Please try again.';

      if (e is FirebaseAuthException) {
        if (e.code == 'user-not-found') {
          msg = 'No user found for this email.';
        } else if (e.code == 'wrong-password') {
          msg = 'Incorrect password.';
        } else if (e.code == 'invalid-email') {
          msg = 'Invalid email address.';
        } else if (e.code == 'network-request-failed') {
          msg = 'Connection error. Please check your internet connection.';
        } else if (e.code == 'too-many-requests') {
          msg = 'Too many attempts. Please try again later.';
        } else {
          msg = e.message ?? msg;
        }
      } else if (e is String) {
        msg = e; // our custom errors thrown as String
      }

      if (mounted) showGreenSnack(msg);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SingleChildScrollView(
        child: Stack(
          children: [
            Container(
              height: 100.h,
              width: 100.w,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomLeft,
                  colors: [
                    Color.fromRGBO(52, 84, 5, 1),
                    Color.fromRGBO(47, 78, 4, 1),
                    Color.fromRGBO(43, 71, 3, 1),
                    Color.fromRGBO(36, 58, 3, 1),
                    Color.fromRGBO(34, 55, 3, 1),
                    Color.fromRGBO(30, 48, 3, 1),
                    Color.fromRGBO(27, 45, 3, 1),
                    Color.fromRGBO(16, 26, 3, 1),
                    Color.fromRGBO(33, 51, 5, 1),
                    Color.fromRGBO(30, 38, 19, 1),
                    Color.fromRGBO(30, 38, 19, 1),
                    Color.fromRGBO(16, 25, 3, 1),
                    Color.fromRGBO(22, 37, 3, 1),
                    Color.fromRGBO(34, 55, 3, 1),
                    Color.fromRGBO(39, 66, 3, 1),
                  ],
                ),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 5.w),
                child: Column(
                  children: [
                    SizedBox(height: 8.h),
                    const Align(
                      alignment: Alignment.topLeft,
                      child: Icon(Icons.arrow_back, color: Colors.white),
                    ),

                    Column(
                      children: [
                        if (_selectedGymName != null &&
                            _selectedGymName!.isNotEmpty)
                          Padding(
                            padding: EdgeInsets.only(top: 1.h, bottom: 2.h),
                            child: Text(
                              'Gym: $_selectedGymName',
                              style: TextStyle(
                                color: Color.fromRGBO(148, 246, 8, 1),
                                fontSize: 16.sp,
                              ),
                            ),
                          ),
                        Image.asset('assets/image/logo_lignin.png'),
                        SizedBox(height: 1.h),
                        Text.rich(
                          TextSpan(
                            text: 'Welcome to  ',
                            style: GoogleFonts.poppins(
                              textStyle: TextStyle(
                                fontSize: 22.sp,
                                fontWeight: FontWeight.normal,
                                color: Colors.white,
                              ),
                            ),
                            children: [
                              TextSpan(
                                text: 'FITNESS',
                                style: GoogleFonts.poppins(
                                  textStyle: TextStyle(
                                    fontSize: 22.sp,
                                    fontWeight: FontWeight.normal,
                                    color:
                                    const Color.fromRGBO(148, 246, 8, 1),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    Align(
                      alignment: Alignment.topLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: 4.h),
                          Text(
                            'Your Email',
                            style: GoogleFonts.poppins(
                              textStyle: TextStyle(
                                fontSize: 17.sp,
                                color: Colors.white,
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                          ),
                          SizedBox(height: 1.h),
                          CustomTextField(
                            controller: emailController,
                            hintText: 'Enter email',
                            iconAsset: 'assets/image/sms.png',
                            keyboardType: TextInputType.emailAddress,
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            'Enter Password',
                            style: GoogleFonts.poppins(
                              textStyle: TextStyle(
                                fontSize: 17.sp,
                                color: Colors.white,
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                          ),
                          SizedBox(height: 1.h),
                          CustomTextField
(
                            controller: passwordController,
                            hintText: 'Password',
                            iconAsset: 'assets/image/lock.png',
                            isPassword: true,
                          ),
                          SizedBox(height: 2.h),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                          GestureDetector(
                          onTap: () {
                    setState(() {
                    rememberMe = !rememberMe;
                    });
                    },
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: const Color.fromRGBO(148, 246, 8, 1),
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(5),
                          color: rememberMe
                              ? const Color.fromRGBO(148, 246, 8, 1)
                              : Colors.transparent,
                        ),
                        height: 1.8.h,
                        width: 4.w,
                        child: rememberMe
                            ? const Icon(Icons.check, size: 14, color: Colors.black)
                            : null,
                      ),
                    ),
                                  SizedBox(width: 2.w),
                                  Text(
                                    'Keep me logged in',
                                    style: GoogleFonts.poppins(
                                      textStyle: TextStyle(
                                        fontSize: 16.sp,
                                        color: const Color.fromRGBO(
                                            255, 255, 255, 0.6),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              GestureDetector(
                                onTap: () {
                                  Navigator.of(context)
                                      .pushNamed(ForgetPassword.routName);
                                },
                                child: Text(
                                  'Forgot password?',
                                  style: GoogleFonts.poppins(
                                    textStyle: TextStyle(
                                      fontWeight: FontWeight.normal,
                                      fontSize: 16.sp,
                                      color: const Color.fromRGBO(
                                          148, 246, 8, 1),
                                      decoration: TextDecoration.underline,
                                      decorationColor: const Color.fromRGBO(
                                          148, 246, 8, 1),
                                      decorationThickness: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const Spacer(flex: 2),

                    GestureDetector(
                      onTap: loading ? null : doLogin,
                      child: Container(
                        alignment: Alignment.center,
                        height: 7.h,
                        width: 100.w,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25),
                          color: const Color.fromRGBO(148, 246, 8, 1),
                        ),
                        child: loading
                            ? const CircularProgressIndicator()
                            : Text(
                          'Login',
                          style: GoogleFonts.poppins(
                            fontSize: 17.sp,
                            color: Colors.black,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),

                    const Spacer(flex: 4),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
