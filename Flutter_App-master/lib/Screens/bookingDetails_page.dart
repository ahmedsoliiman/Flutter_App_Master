import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../Model/booking_model.dart';

class BookingDetailsPage extends StatefulWidget {
  final Booking booking;
  final VoidCallback onCancelRefresh;

  const BookingDetailsPage({
    super.key,
    required this.booking,
    required this.onCancelRefresh,
  });

  @override
  State<BookingDetailsPage> createState() => _BookingDetailsPageState();
}

class _BookingDetailsPageState extends State<BookingDetailsPage> {
  final supabase = Supabase.instance.client;

  late String currentStatus;
  late String? paymentStatus;
  late String? refundStatus;
  bool _isCancelling = false;

  // TODO: Replace with your actual backend URL
  static const String _backendUrl = 'http://10.0.2.2:3000';

  @override
  void initState() {
    super.initState();
    currentStatus = widget.booking.status;
    paymentStatus = widget.booking.paymentStatus;
    refundStatus = widget.booking.refundStatus;
  }

  /// ==================== CANCELLATION & REFUND ==================== ///
  Future<void> _cancelBookingWithRefund() async {
    // Prevent double-cancel
    if (currentStatus == 'Cancelled' || _isCancelling) return;

    // Prevent refund if already refunded
    if (refundStatus == 'Refunded') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This booking has already been refunded.')),
        );
      }
      return;
    }

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
            SizedBox(width: 10),
            Text("Cancel Booking?"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Are you sure you want to cancel this booking?"),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Booking #${widget.booking.bookingId}",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text("Amount: ${widget.booking.amount} EGP"),
                  const SizedBox(height: 4),
                  if (widget.booking.stripePaymentIntentId != null)
                    const Text("💳 A refund will be processed automatically.",
                      style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Keep Booking"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Yes, Cancel", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isCancelling = true);

    try {
      String? stripeRefundId;

      // If a Stripe payment was made, issue a refund via backend
      if (widget.booking.stripePaymentIntentId != null &&
          widget.booking.stripePaymentIntentId!.isNotEmpty) {
        
        final refundResponse = await http.post(
          Uri.parse('$_backendUrl/refund-payment'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'paymentIntentId': widget.booking.stripePaymentIntentId,
          }),
        );

        if (refundResponse.statusCode == 200) {
          final refundData = json.decode(refundResponse.body);
          stripeRefundId = refundData['refundId'];
        } else {
          throw Exception('Refund failed: ${refundResponse.body}');
        }
      }

      // Update the booking row in Supabase
      await supabase.from('Booking').update({
        'Status': 'Cancelled',
        'Payment_Status': 'Refunded',
        'Refund_Status': 'Refunded',
        if (stripeRefundId != null) 'Stripe_Refund_ID': stripeRefundId,
      }).eq('Booking_ID', widget.booking.bookingId);

      setState(() {
        currentStatus = 'Cancelled';
        paymentStatus = 'Refunded';
        refundStatus = 'Refunded';
      });

      // Notify the parent page to refresh
      widget.onCancelRefresh();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(stripeRefundId != null
                ? '✓ Booking cancelled and refund processed successfully.'
                : '✓ Booking cancelled.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Cancellation error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to cancel booking: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCancelling = false);
      }
    }
  }

  /// ==================== UI HELPERS ==================== ///
  Color statusColor(String status) {
    switch (status) {
      case "Confirmed":
        return Colors.green;
      case "Pending":
        return Colors.orange;
      case "Cancelled":
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget statusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: statusColor(status).withValues(alpha: .15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: statusColor(status),
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  /// ==================== BUILD ==================== ///
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF4F7FB),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            children: [
              // HEADER
              Container(
                height: 200,
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF2C3E50), Color(0xff5234ac)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(35),
                    bottomRight: Radius.circular(35),
                  ),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.confirmation_number,
                        color: Colors.white, size: 42),
                    SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Booking Details",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          "Your QR Ticket",
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 15),

              // BOOKING INFO CARD
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xffF8F9FF),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                        color: Colors.black12,
                        blurRadius: 12,
                        offset: Offset(0, 4))
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Booking Information",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        statusBadge(currentStatus),
                      ],
                    ),
                    const Divider(height: 20),
                    _row("Booking ID", "#${widget.booking.bookingId}"),
                    _row("Seats", "${widget.booking.numberofSeats}"),
                    _row("Amount", "${widget.booking.amount} EGP"),
                    _row("Date", widget.booking.bookingDate),
                    if (paymentStatus != null) _row("Payment", paymentStatus!),
                    if (refundStatus != null && refundStatus != 'None')
                      _row("Refund", refundStatus!),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // QR CARD
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xffF8F9FF),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: const Color(0xff5234ac).withValues(alpha: .2),
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      "Scan QR Code",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 15),
                    currentStatus != "Cancelled"
                        ? QrImageView(
                      data: widget.booking.bookingId.toString(),
                      size: 150,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: Color(0xff5234ac),
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: Color(0xff2C3E50),
                      ),
                    )
                        : Column(
                      children: [
                        const Icon(
                          Icons.cancel,
                          color: Colors.red,
                          size: 90,
                        ),
                        const SizedBox(height: 8),
                        if (refundStatus == 'Refunded')
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle, color: Colors.green, size: 16),
                                SizedBox(width: 6),
                                Text("Refund Processed",
                                  style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Booking ID: #${widget.booking.bookingId}",
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // CANCEL BUTTON
              if (currentStatus != "Cancelled")
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isCancelling ? null : _cancelBookingWithRefund,
                      icon: _isCancelling
                          ? const SizedBox(
                              width: 18, height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.cancel),
                      label: Text(_isCancelling ? "Cancelling..." : "Cancel Booking"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 10),

              // BACK BUTTON
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.arrow_back),
                    label: const Text("Back"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff5234ac),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              )),
          Text(value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              )),
        ],
      ),
    );
  }
}