import 'package:flutter/material.dart';

class CompanyBranding {
  static const String companyName = 'QR Scanner Pro';
  static const String tagline = 'Scan & Manage';
  static const Color primaryColor = Color(0xFFFF6B35);
  static const Color secondaryColor = Color(0xFFFF8F65);

  static Widget buildLogo({double size = 40}) {
    return Icon(
      Icons.qr_code_2,
      size: size,
      color: primaryColor,
    );
  }

  static Widget buildHeader({
    double height = 120,
    bool showUserInfo = false,
    String? userName,
    String? userEmail,
  }) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryColor, secondaryColor],
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Calculate available height after SafeArea
            final availableHeight = constraints.maxHeight;
            
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min, // Important: Use minimum space needed
                children: [
                  // Company Logo - flexible sizing based on available space
                  Flexible(
                    flex: 2,
                    child: Container(
                      width: availableHeight * 0.25, // Scale with available height
                      height: availableHeight * 0.25,
                      constraints: BoxConstraints(
                        minWidth: 24,
                        minHeight: 24,
                        maxWidth: 40,
                        maxHeight: 40,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 3,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: buildLogo(size: availableHeight * 0.15),
                    ),
                  ),
                  
                  // Flexible spacing
                  Flexible(
                    flex: 0,
                    child: SizedBox(height: availableHeight * 0.05),
                  ),
                  
                  // Company Name - flexible text sizing
                  Flexible(
                    flex: 1,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        companyName,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: availableHeight * 0.12,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                  
                  // Tagline - flexible text sizing
                  Flexible(
                    flex: 1,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        tagline,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: availableHeight * 0.08,
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                  
                  // User Info (if provided) - takes remaining space
                  if (showUserInfo && userName != null && userName.isNotEmpty) ...[
                    Flexible(
                      flex: 0,
                      child: SizedBox(height: availableHeight * 0.05),
                    ),
                    Flexible(
                      flex: 2,
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 8, 
                          vertical: availableHeight * 0.02,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  userName,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: availableHeight * 0.09,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                ),
                              ),
                            ),
                            if (userEmail != null && userEmail.isNotEmpty) ...[
                              SizedBox(height: 2),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    userEmail,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.8),
                                      fontSize: availableHeight * 0.07,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
