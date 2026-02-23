import 'package:firebase_core/firebase_core.dart';
import 'package:fitova/features/foodsscreen/food_scan_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:device_preview/device_preview.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart' show dotenv;
import 'package:get/get.dart' hide ScreenType;
import 'package:sizer/sizer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/auth/view/reset_password/screen/reset_password.dart';
import 'features/home/screen/food_search.dart';
import 'firebase_options.dart';

import 'features/auth/view/enter_gym_id/screen/enter_gym_id.dart';
import 'features/auth/view/reset_password/screen/check_email.dart';
import 'features/auth/view/reset_password/screen/create_new_password.dart';
import 'features/auth/view/reset_password/screen/forget_password.dart';
import 'features/auth/view/sign_in/screen/signin_screen.dart';

import 'features/home/screen/home_page_screen.dart';
import 'features/onboarding_screen/screen/onboarding.dart';
import 'features/splash/screen/splash_screen.dart';

import 'features/workout/screen/workout.dart';
import 'features/workout/screen/workout_session_screen.dart';
import 'features/workout/chest_screen/screen/workout_exercises.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: "assets/env");
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
   DevicePreview(enabled: !kReleaseMode, builder: (context) => const
    MyApp()
 ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, screenType) {
        return GetMaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Fitova',
          theme: ThemeData(useMaterial3: false),
          locale: DevicePreview.locale(context),
          builder: DevicePreview.appBuilder,
          useInheritedMediaQuery: true,
          home: const SplashScreen(),
          routes: {
            SplashScreen.routName: (context) => const SplashScreen(),
            OnboardingScreen.routName: (context) => const OnboardingScreen(),
            SignInScreen.routName: (context) => const SignInScreen(),
            EnterGymId.routName: (context) => const EnterGymId(),
            OtpScreen.routName: (context) => const OtpScreen(),
            ForgetPassword.routName: (context) => const ForgetPassword(),
            CheckEmail.routName: (context) => const CheckEmail(),
            CreateNewPassword.routName: (context) => const CreateNewPassword(),
            HomePageScreen.routName: (context) => const HomePageScreen(),
            WorkOut.routName: (context) => const WorkOut(),
            WorkoutSessionScreen.routName: (context) =>
                const WorkoutSessionScreen(),
            WorkoutChest.routName: (context) => WorkoutChest(),
            FoodScanScreen.routName: (context) => FoodScanScreen(),
            FoodSearchScreen.routName: (_) => const FoodSearchScreen(),
          },
        );
      },
    );
  }
}

class StartGate extends StatelessWidget {
  const StartGate({super.key});

  Future<Widget> _decideStart() async {
    final prefs = await SharedPreferences.getInstance();
    final gymId = prefs.getString('selectedGymId');

    if (gymId == null || gymId.isEmpty) {
      return const EnterGymId();
    }
    return const SignInScreen();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _decideStart(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.data ?? const EnterGymId();
      },
    );
  }
}
