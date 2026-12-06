import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:projectfyp/getx/loadindcontroller.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final LoadingController loadingController = Get.put(LoadingController());

  final TextEditingController passwordController = TextEditingController();
  final TextEditingController emailcontroller = TextEditingController();
  final TextEditingController nameController = TextEditingController();

  final ImagePicker picker = ImagePicker();

  XFile? selectedImage;

  // Select profile picture
  Future<void> pickProfileImage() async {
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image != null) {
      setState(() {
        selectedImage = image;
      });
    }
  }

  // Register user
  Future<void> registerUser() async {
    if (loadingController.isLoading.value) return;

    if (nameController.text.trim().isEmpty ||
        emailcontroller.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      Get.snackbar('Error', 'Please fill all fields');
      return;
    }

    if (selectedImage == null) {
      Get.snackbar('Required', 'Please select a profile picture');
      return;
    }

    loadingController.isLoading.value = true;

    try {
      // Firebase Authentication
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: emailcontroller.text.trim(),
            password: passwordController.text,
          );

      final user = credential.user!;

      // Test Supabase public URL
      print(
        Supabase.instance.client.storage
            .from('profile-pic')
            .getPublicUrl('ja.png'),
      );

      // Upload image to Supabase Storage
      final extension = selectedImage!.name.split('.').last;

      final imagePath =
          'profile_${DateTime.now().millisecondsSinceEpoch}.$extension';

      await Supabase.instance.client.storage
          .from('profile-pic')
          .upload(imagePath, File(selectedImage!.path));

      // Get public image URL
      final String profileImageUrl = Supabase.instance.client.storage
          .from('profile-pic')
          .getPublicUrl(imagePath);

      // Save user information in Firestore
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'email': user.email,
        'name': nameController.text.trim(),
        'profileimage': profileImageUrl,
      });

      Get.snackbar(
        'Success',
        'Successfully Registered',
        snackPosition: SnackPosition.BOTTOM,
      );
    } on FirebaseAuthException catch (e) {
      Get.snackbar(
        'Registration Failed',
        e.message ?? 'Something went wrong',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      print(e);
      Get.snackbar('Error', e.toString(), snackPosition: SnackPosition.BOTTOM);
    } finally {
      loadingController.isLoading.value = false;
    }
  }

  @override
  void dispose() {
    passwordController.dispose();
    emailcontroller.dispose();
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.teal,
        title: const Text(
          "SignUp Screen",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Form(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Profile picture
                  GestureDetector(
                    onTap: pickProfileImage,
                    child: CircleAvatar(
                      radius: 55,
                      backgroundColor: Colors.teal.shade100,
                      backgroundImage: selectedImage != null
                          ? FileImage(File(selectedImage!.path))
                          : null,
                      child: selectedImage == null
                          ? const Icon(
                              Icons.add_a_photo,
                              size: 35,
                              color: Colors.teal,
                            )
                          : null,
                    ),
                  ),

                  const SizedBox(height: 8),

                  TextButton(
                    onPressed: pickProfileImage,
                    child: const Text('Select Profile Picture'),
                  ),

                  const SizedBox(height: 15),

                  TextFormField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: "Name",
                      prefixIcon: const Icon(Icons.person),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  TextFormField(
                    controller: emailcontroller,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      hintText: "Enter your email",
                      labelText: "Email",
                      prefixIcon: const Icon(Icons.email),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  TextFormField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: "Password",
                      prefixIcon: const Icon(Icons.lock),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  Obx(
                    () => ElevatedButton(
                      onPressed: loadingController.isLoading.value
                          ? null
                          : registerUser,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        disabledBackgroundColor: Colors.teal,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: loadingController.isLoading.value
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text(
                              "Register",
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
