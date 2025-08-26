import 'dart:convert';
import 'dart:io';

import 'package:chat_app/widgets/user_image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

final _firebase = FirebaseAuth.instance;

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() {
    return _AuthScreenState();
  }
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final emailEditingController = TextEditingController();
  final passwordEditingController = TextEditingController();
  final nameEditingController = TextEditingController();

  var _islogin = true;
  var enteredEmail = "";
  var enteredname = "";
  var enteredPassword = "";
  File? selectedImage;
  var isUploading = false;
  void _submit() async {
    final isValid = _formKey.currentState!.validate();
    if (!isValid || selectedImage == null && !_islogin) return;
    _formKey.currentState!.save();

    try {
      setState(() {
        isUploading = true;
      });
      if (_islogin) {
         await _firebase.signInWithEmailAndPassword(
          email: emailEditingController.text.trim(),
          password: passwordEditingController.text.trim(),
        );
      } else {
        final userCredential = await _firebase.createUserWithEmailAndPassword(
          email: emailEditingController.text.trim(),
          password: passwordEditingController.text.trim(),
        );
        final url = Uri.parse(
          'https://api.cloudinary.com/v1_1/dstz6gcec/image/upload',
        );

        final request = http.MultipartRequest('POST', url)
          ..fields['upload_preset'] = 'Chat_app_user_profile'
          ..files.add(
            await http.MultipartFile.fromPath('file', selectedImage!.path),
          );

        final response = await request.send();

        if (response.statusCode != 200) {
          throw Exception('Cloudinary upload failed');
        }

        final resData = await http.Response.fromStream(response);
        final responseData = jsonDecode(resData.body);
        final imageUrl = responseData['secure_url'];

        await FirebaseFirestore.instance
            .collection("users")
            .doc(userCredential.user!.uid)
            .set({
          "email": emailEditingController.text.trim(),
          "imageUrl": imageUrl,
          "username": nameEditingController.text,
        });
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? "Authentication failed")),
      );
      setState(() {
        isUploading = false;
      });
    }
  }

  @override
  void dispose() {
    emailEditingController.dispose();
    passwordEditingController.dispose();
    nameEditingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
            decoration: const BoxDecoration(
              color: Color.fromARGB(255, 0, 44, 67),
              borderRadius: BorderRadius.only(
                bottomRight: Radius.circular(300),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _islogin ? 'Welcome Back ' : "Create New Account ",
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _islogin ? 'Sign In' : "Sign Up",
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    if (!_islogin)
                      UserImagePicker(
                        onImagePick: (pickedImage) {
                          selectedImage = pickedImage;
                        },
                      ),
                    if (!_islogin) const SizedBox(height: 20),
                    if (!_islogin)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Full Name',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                      ),
                    if (!_islogin) const SizedBox(height: 10),
                    if (!_islogin)
                      TextFormField(
                        controller: nameEditingController,
                        enableSuggestions: false,
                        onSaved: (value) => enteredname = value!,
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty ||
                              value.trim().length < 3) {
                            return "Please enter a valid name";
                          }
                          return null;
                        },
                        decoration: InputDecoration(
                          hintText: "Enter your Name",
                          filled: true,
                          fillColor: const Color(0xFFF3F4F6),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Email Address',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: emailEditingController,
                      onSaved: (value) => enteredEmail = value!,
                      validator: (value) {
                        if (value == null ||
                            value.trim().isEmpty ||
                            !value.contains("@")) {
                          return "Please enter a valid email";
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                        hintText: "Enter your Email",
                        filled: true,
                        fillColor: const Color(0xFFF3F4F6),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Password',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: passwordEditingController,
                      onSaved: (value) => enteredPassword = value!,
                      validator: (value) {
                        if (value == null || value.trim().length < 6) {
                          return "Password must be at least 6 characters long";
                        }
                        return null;
                      },
                      obscureText: true,
                      decoration: InputDecoration(
                        hintText: "Enter your Password",
                        filled: true,
                        fillColor: const Color(0xFFF3F4F6),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    if (isUploading) const CircularProgressIndicator(),
                    if (!isUploading)
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 55),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          backgroundColor: const Color.fromARGB(255, 0, 44, 67),
                        ),
                        onPressed: _submit,
                        child: Text(
                          _islogin ? 'Login' : "Sign Up",
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _islogin
                              ? "Don't have an account? "
                              : "Already have an account? ",
                          style: const TextStyle(fontSize: 16),
                        ),
                        if (!isUploading)
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _islogin = !_islogin;
                              });
                            },
                            child: Text(
                              _islogin ? "Sign Up" : "Login",
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color.fromARGB(255, 0, 44, 67),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
