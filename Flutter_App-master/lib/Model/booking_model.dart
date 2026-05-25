class Booking {
  final int bookingId;
  final String bookingDate;
  final int amount;
  final int numberofSeats;
  final String status;
  final int? passengerId;
  final int? instanceId;
  final String? paymentStatus;
  final String? refundStatus;
  final String? stripePaymentIntentId;
  final String? stripeRefundId;

  Booking({
    required this.bookingId,
    required this.bookingDate,
    required this.amount,
    required this.numberofSeats,
    required this.status,
    this.passengerId,
    this.instanceId,
    this.paymentStatus,
    this.refundStatus,
    this.stripePaymentIntentId,
    this.stripeRefundId,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      bookingId: json['Booking_ID'] ?? 0,
      bookingDate: json['BookingDate'] ?? '',
      amount: json['Amount'] ?? 0,
      numberofSeats: json['numberofSeats'] ?? 0,
      status: json['Status'] ?? '',
      passengerId: json['Passenger_ID'],
      instanceId: json['InstanceID'],
      paymentStatus: json['Payment_Status'],
      refundStatus: json['Refund_Status'],
      stripePaymentIntentId: json['Stripe_Payment_Intent_ID'],
      stripeRefundId: json['Stripe_Refund_ID'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "Booking_ID": bookingId,
      "BookingDate": bookingDate,
      "Amount": amount,
      "numberofSeats": numberofSeats,
      "Status" : status,
      if (passengerId != null) "Passenger_ID": passengerId,
      if (instanceId != null) "InstanceID": instanceId,
      if (paymentStatus != null) "Payment_Status": paymentStatus,
      if (refundStatus != null) "Refund_Status": refundStatus,
      if (stripePaymentIntentId != null) "Stripe_Payment_Intent_ID": stripePaymentIntentId,
      if (stripeRefundId != null) "Stripe_Refund_ID": stripeRefundId,
    };
  }
}