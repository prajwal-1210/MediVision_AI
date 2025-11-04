// --- lib/pages/home_page.dart ---

import 'package:flutter/material.dart';
import 'skin_disease_page.dart'; // Relative path within pages/

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          "MediVision AI",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0A4D68),
        centerTitle: true,
        elevation: 2,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Welcome Title ---
            const Text(
              "Welcome 👋",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0A4D68),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Choose an analysis module to get started:",
              style: TextStyle(fontSize: 16, color: Colors.black87),
            ),
            const SizedBox(height: 30),

            // --- GridView for Analysis Options ---
            Expanded(
              child: GridView.count(
                crossAxisCount: 2, // Two columns
                crossAxisSpacing: 15,
                mainAxisSpacing: 15,
                children: [
                  // --- Card 1: Skin Disease (Active) ---
                  _buildOptionCard(
                    context: context,
                    title: "Skin Disease",
                    icon: Icons.face_retouching_natural,
                    color: Colors.orange,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SkinDiseasePage(),
                        ),
                      );
                    },
                  ),

                  // --- Card 2: Pneumonia (Placeholder) ---
                  _buildOptionCard(
                    context: context,
                    title: "Pneumonia",
                    icon: Icons.air, // Icon for lungs
                    color: Colors.blue,
                    onTap: () {
                      _showComingSoonDialog(context, "Pneumonia Module");
                    },
                  ),

                  // --- Card 3: Brain MRI (Placeholder) ---
                  _buildOptionCard(
                    context: context,
                    title: "Brain MRI",
                    icon: Icons.psychology, // Icon for brain
                    color: Colors.purple,
                    onTap: () {
                      _showComingSoonDialog(context, "Brain MRI Module");
                    },
                  ),

                  // --- Card 4: Other (Placeholder) ---
                  _buildOptionCard(
                    context: context,
                    title: "Coming Soon",
                    icon: Icons.add,
                    color: Colors.grey,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Helper widget to build the dashboard cards
  Widget _buildOptionCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 4,
        shadowColor: Colors.black38,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: [color.withOpacity(0.8), color],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(icon, size: 50, color: Colors.white),
              const SizedBox(height: 15),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Helper function to show a "Coming Soon" dialog
  void _showComingSoonDialog(BuildContext context, String moduleName) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(moduleName),
          content: const Text("This analysis module is coming soon!"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        );
      },
    );
  }
}
