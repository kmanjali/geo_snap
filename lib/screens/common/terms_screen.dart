
import 'package:flutter/material.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Stack(
        children: [

          ///  Gradient Background
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xffFF5F6D), Color(0xffFFC371)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          /// 📄 Bottom Terms Card
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: height * 0.65,
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  /// Title
                  const Center(
                    child: Text(
                      "Terms & Conditions",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  /// Scroll Content
                  Expanded(
                    child: SingleChildScrollView(
                      child: Text(
                        """
                        Last Updated: 26 April 2026

Welcome to GeoSnap (GPS Map Camera). By using this app, you agree to the following terms.

1. About the App
GeoSnap lets you:
• Capture photos with GPS details like location, date & time  
• Add live map, latitude, longitude, weather, compass, magnetic field, and altitude to photos  
• Share your travel memories with others  

2. Your Use
You agree to:
• Use the app only for legal purposes  
• Not misuse location features  
• Not share harmful or illegal content  

3. Location Permission
The app uses your device location to:
• Add GPS details to photos  
• Show accurate map and location data  

You can turn off location anytime in your phone settings.

4. Your Data
• Your photos stay on your device  
• We do not own your photos  
• You control what you share  

5. Accuracy
Location, weather, and other data may not always be 100% accurate. Use it for general purposes only.

6. Liability
We are not responsible for:
• Data loss  
• Incorrect location information  
• Any misuse of the app  

7. Changes
We may update these terms anytime. Continued use means you accept the changes.

8. Contact
MySpaceTech  
Support: support.myspacetech.in  

9. Acceptance
By using GeoSnap, you agree to these Terms & Conditions.
""",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  ///  ACCEPT BUTTON
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: const LinearGradient(
                        colors: [Color(0xffFF5F6D), Color(0xffFFC371)],
                      ),
                    ),
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context, true); //  ACCEPT
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text("ACCEPT TERMS"),
                    ),
                  ),

                  const SizedBox(height: 8),

                  ///  READ LATER
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.pop(context, false); //  NOT ACCEPTED
                      },
                      child: const Text("Read later"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}