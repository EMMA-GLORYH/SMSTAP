import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../core/constants.dart';

// 1. Professional Loading Overlay (Supabase Styled)
class AppLoadingOverlay extends StatelessWidget {
  final String message;
  const AppLoadingOverlay({super.key, this.message = "Syncing with School Server..."});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black87, // Dark dim for professional focus
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // "One dot jumping/pulsing" style in Supabase Green
            const SpinKitPulse(
              color: AppColors.supabaseGreen,
              size: 60.0,
            ),
            const SizedBox(height: 24),
            Text(
              message,
              style: const TextStyle(
                  color: AppColors.supabaseText,
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.none, // Removes yellow underline
                  fontSize: 15,
                  letterSpacing: 0.5
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// 2. Professional Network/Connectivity Widget
class NetworkStatusWidget extends StatelessWidget {
  final bool isWeak;
  final VoidCallback onRetry;

  const NetworkStatusWidget({
    super.key,
    required this.isWeak,
    required this.onRetry
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
                isWeak ? Icons.signal_wifi_statusbar_connected_no_internet_4 : Icons.wifi_off,
                size: 70,
                color: Colors.orangeAccent
            ),
            const SizedBox(height: 20),
            Text(
              isWeak ? "Weak Connection" : "No Connection",
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 10),
            const Text(
              "We couldn't reach the school server. Please check your internet and try again.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 25),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text("Retry Now"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.supabaseGreen,
                foregroundColor: AppColors.supabaseBlack,
              ),
            ),
          ],
        ),
      ),
    );
  }
}