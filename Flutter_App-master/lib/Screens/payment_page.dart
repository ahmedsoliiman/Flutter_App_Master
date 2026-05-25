import 'package:first_app/Screens/confirm_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class PaymentPage extends StatefulWidget {
  final String trainName;
  final String from;
  final String to;
  final String date;
  final String classType;
  final int seats;
  final int totalPrice;
  final int passengerId;
  final String passengerName;
  final String passengerEmail;
  final String tripId;
  final String trainId;

  const PaymentPage({
    super.key,
    required this.trainName,
    required this.from,
    required this.to,
    required this.date,
    required this.classType,
    required this.seats,
    required this.totalPrice,
    required this.passengerId,
    required this.passengerName,
    required this.passengerEmail,
    required this.tripId,
    required this.trainId,
  });

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> with SingleTickerProviderStateMixin {
  /// ==================== VARIABLES ==================== ///
  final supabase = Supabase.instance.client;

  bool _isProcessing = false;
  String? _errorMessage;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // TODO: Replace with your actual backend URL (Railway, Render, etc.)
  static const String _backendUrl = 'http://10.0.2.2:3000'; // Android emulator localhost

  /// ==================== LIFECYCLE ==================== ///
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeIn);
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOut));
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// ==================== STRIPE PAYMENT FLOW ==================== ///
  Future<void> _processStripePayment() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      // 1. Call backend to create PaymentIntent
      final response = await http.post(
        Uri.parse('$_backendUrl/create-payment-intent'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'amount': widget.totalPrice,
          'currency': 'egp',
        }),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to create payment intent: ${response.body}');
      }

      final paymentData = json.decode(response.body);
      final clientSecret = paymentData['paymentIntent'];
      final paymentIntentId = paymentData['paymentIntentId'];
      final ephemeralKey = paymentData['ephemeralKey'];
      final customerId = paymentData['customer'];

      // 2. Initialize the Stripe Payment Sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Egyptian Railway Booking',
          customerId: customerId,
          customerEphemeralKeySecret: ephemeralKey,
          style: ThemeMode.system,
          appearance: const PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              primary: Color(0xff5234ac),
            ),
          ),
        ),
      );

      // 3. Present the Payment Sheet to the user
      await Stripe.instance.presentPaymentSheet();

      // 4. Payment succeeded — resolve InstanceID and insert booking
      await _createBookingInSupabase(paymentIntentId);

      // 5. Navigate to Confirmation Page
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ConfirmationPage(
              trainName: widget.trainName,
              from: widget.from,
              to: widget.to,
              date: widget.date,
              classType: widget.classType,
              seats: widget.seats,
              totalPrice: widget.totalPrice,
            ),
          ),
        );
      }
    } on StripeException catch (e) {
      // User cancelled the payment sheet or a Stripe error occurred
      final errorCode = e.error.code;
      if (errorCode == FailureCode.Canceled) {
        setState(() {
          _errorMessage = 'Payment was cancelled.';
        });
      } else {
        setState(() {
          _errorMessage = 'Payment failed: ${e.error.localizedMessage}';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  /// ==================== SUPABASE BOOKING CREATION ==================== ///
  Future<void> _createBookingInSupabase(String paymentIntentId) async {
    try {
      // 1. Resolve or create a Trip Departure Instance
      final instanceId = await _resolveInstanceId();

      // 2. Insert the booking row into the "Booking" table
      await supabase.from('Booking').insert({
        'Passenger_ID': widget.passengerId,
        'BookingDate': DateTime.now().toIso8601String(),
        'Amount': widget.totalPrice,
        'numberofSeats': widget.seats,
        'Status': 'Confirmed',
        'InstanceID': instanceId,
        'Payment_Status': 'Paid',
        'Refund_Status': 'None',
        'Stripe_Payment_Intent_ID': paymentIntentId,
        'Stripe_Refund_ID': null,
      });
    } catch (e) {
      debugPrint('Error creating booking in Supabase: $e');
      // Payment succeeded but DB insert failed — don't block the user
      // The payment intent ID is saved on the Stripe side for reconciliation
    }
  }

  /// Resolve InstanceID from "Trip Departure Instance" table.
  /// If an instance for this Trip + Date doesn't exist yet, create one.
  Future<int> _resolveInstanceId() async {
    final tripId = int.parse(widget.tripId);

    // Check if an instance already exists for this trip
    final existing = await supabase
        .from('Trip Departure Instance')
        .select('InstanceID')
        .eq('TripID', tripId)
        .limit(1)
        .maybeSingle();

    if (existing != null) {
      return existing['InstanceID'] as int;
    }

    // Create a new instance if none exists
    final inserted = await supabase
        .from('Trip Departure Instance')
        .insert({
          'TripID': tripId,
          'Date': widget.date,
        })
        .select('InstanceID')
        .single();

    return inserted['InstanceID'] as int;
  }

  /// ==================== UI BUILD METHODS ==================== ///
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF4F7FB),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: Column(
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Color(0xFF2C3E50), Color(0xff5234ac)]),
                  borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30)
                  ),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Icon(Icons.arrow_back, color: Colors.white)
                    ),
                    const SizedBox(width: 16),
                    const Text(
                        "Payment",
                        style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Trip Summary Card
                      _buildTripSummary(),
                      const SizedBox(height: 24),

                      // Passenger Info Card
                      _buildPassengerInfo(),
                      const SizedBox(height: 24),

                      // Stripe Payment Info Card
                      _buildPaymentInfoCard(),
                      const SizedBox(height: 24),

                      // Error Message
                      if (_errorMessage != null) _buildErrorMessage(),
                      if (_errorMessage != null) const SizedBox(height: 16),

                      // Pay Button
                      _buildPayButton(),
                    ],
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTripSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 15, offset: Offset(0, 6))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
              "Trip Summary",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
          ),
          const SizedBox(height: 12),
          Text(widget.trainName, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 6),
          Text(
              "${widget.from} → ${widget.to}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)
          ),
          const SizedBox(height: 6),
          Text(widget.date, style: const TextStyle(color: Colors.grey)),
          const Divider(height: 25),
          Row(
            children: [
              const Icon(Icons.event_seat, size: 18),
              const SizedBox(width: 8),
              Text("${widget.classType} • ${widget.seats} Seats"),
            ],
          ),
          const Divider(height: 25),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Total Price"),
              Text(
                  "${widget.totalPrice} EGP",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPassengerInfo() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 15, offset: Offset(0, 6))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.person, color: Color(0xff5234ac)),
              SizedBox(width: 8),
              Text(
                "Passenger Details",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const Divider(height: 20),
          _infoRow("Name", widget.passengerName),
          _infoRow("Email", widget.passengerEmail),
          _infoRow("Passenger ID", "#${widget.passengerId}"),
        ],
      ),
    );
  }

  Widget _buildPaymentInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xff5234ac), Color(0xFF2C3E50)]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lock, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text(
                "Secure Payment",
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            "Your payment is processed securely via Stripe. "
            "You'll be redirected to a secure payment sheet to enter your card details.",
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildPaymentBadge(Icons.credit_card, "Cards"),
              const SizedBox(width: 12),
              _buildPaymentBadge(Icons.account_balance_wallet, "Wallets"),
              const SizedBox(width: 12),
              _buildPaymentBadge(Icons.security, "3D Secure"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 16),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(color: Colors.red.shade700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPayButton() {
    return GestureDetector(
      onTap: _isProcessing ? null : _processStripePayment,
      child: Container(
        width: double.infinity,
        height: 60,
        decoration: BoxDecoration(
          gradient: _isProcessing
              ? LinearGradient(colors: [Colors.grey.shade400, Colors.grey.shade500])
              : const LinearGradient(colors: [Color(0xFF2C3E50), Color(0xff5234ac)]),
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 6))
          ],
        ),
        child: Center(
          child: _isProcessing
              ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    ),
                    SizedBox(width: 12),
                    Text(
                      "Processing...",
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock, color: Colors.white, size: 20),
                    SizedBox(width: 10),
                    Text(
                      "Pay Securely",
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _infoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 14)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        ],
      ),
    );
  }
}