import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../Screens/dashboard_page.dart';

class OtpPage extends StatefulWidget {
  final String name;
  final String email;
  final String password;

  const OtpPage({
    super.key,
    required this.name,
    required this.email,
    required this.password,
  });

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final otpController = TextEditingController();
  final supabase = Supabase.instance.client;

  bool loading = false;

  Future<void> verifyOtp() async {
    final token = otpController.text.trim();

    if (token.isEmpty) return;

    setState(() => loading = true);

    try {
      final res = await supabase.auth.verifyOTP(
        email: widget.email,
        token: token,
        type: OtpType.email,
      );

      final user = res.user;

      if (user != null) {
        final existing = await supabase
            .from('Passenger')
            .select()
            .eq('user_id', user.id)
            .maybeSingle();

        int passengerId;

        if (existing != null) {
          passengerId = existing['Passenger_ID'];
        } else {
          final data = await supabase
              .from('Passenger')
              .insert({
            'Full_Name': widget.name,
            'Email': widget.email,
            'user_id': user.id,
          })
              .select()
              .single();

          passengerId = data['Passenger_ID'];
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => DashboardPage(
              userName: widget.name,
              userEmail: widget.email,
              passengerId: passengerId,
            ),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid OTP")),
      );
    }

    setState(() => loading = false);
  }

  @override
  void dispose() {
    otpController.dispose();
    super.dispose();
  }

  InputDecoration otpInput() {
    return InputDecoration(
      labelText: "Enter OTP",
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 15, vertical: 18),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline,
                  size: 110, color: Color(0xFF2C3E50)),

              const SizedBox(height: 20),

              Text(
                "Verify your email",
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                "Enter the code sent to",
                style: GoogleFonts.poppins(
                  color: Colors.black54,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                widget.email,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 30),

              TextField(
                controller: otpController,
                keyboardType: TextInputType.number,
                decoration: otpInput(),
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: loading ? null : verifyOtp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2C3E50),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: loading
                      ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text(
                    "Verify",
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              TextButton(
                onPressed: () async {
                  await supabase.auth.signInWithOtp(email: widget.email);

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("OTP resent")),
                  );
                },
                child: const Text(
                  "Resend Code",
                  style: TextStyle(
                    color: Color(0xFF2C3E50),
                    fontWeight: FontWeight.w500,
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