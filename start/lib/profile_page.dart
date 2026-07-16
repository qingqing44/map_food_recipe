import 'package:firebase_auth/firebase_auth.dart' hide EmailAuthProvider;
import 'package:firebase_ui_auth/firebase_ui_auth.dart';
import 'package:firebase_ui_oauth_google/firebase_ui_oauth_google.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FC), // Soft Lavender Background
      body: ProfileScreen(
        appBar: AppBar(
          title: Text(
            'My Profile',
            style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold, color: Colors.white),
          ),
          centerTitle: true,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
            onPressed: () => context.go('/home'),
          ),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF7E57C2), // Deep Purple
                  Color(0xFF9575CD), // Lavender
                  Color(0xFFCE93D8), // Light Purple
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        ),
        // By passing our own custom widget to avatar, we replace the default one
        avatar: const CustomAvatar(),
        providers: [
          EmailAuthProvider(),
          GoogleProvider(
              clientId:
                  '493413081158-ehj4fla01ncnjckucsl7n14lcnvfm83p.apps.googleusercontent.com'),
        ],
        actions: [
          SignedOutAction((context) {
            context.go('/sign-in');
          }),
        ],
        // You can add additional custom children below the standard profile UI
        children: const [
          SizedBox(height: 30),
        ],
      ),
    );
  }
}

class CustomAvatar extends StatelessWidget {
  const CustomAvatar({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final photoUrl = user?.photoURL;
    final displayName = user?.displayName ?? 'Food Lover';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF9575CD), width: 3),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF9575CD).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: CircleAvatar(
        radius: 80,
        backgroundColor: const Color(0xFFEDE7F6),
        // If photo URL is present, use it
        backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
        // If there's no photo, show the initial
        child: photoUrl == null
            ? Text(
                displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                style: GoogleFonts.outfit(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF7E57C2),
                ),
              )
            : null,
      ),
    );
  }
}
