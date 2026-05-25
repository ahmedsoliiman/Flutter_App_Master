class Seat {
  final int seatId;
  final String seatNumber;
  final bool isBooked;
  final int carriageId;

  Seat({
    required this.seatId,
    required this.seatNumber,
    required this.isBooked,
    required this.carriageId,
  });

  factory Seat.fromMap(Map<String, dynamic> map) {
    return Seat(
      seatId: map['Seat_ID'],
      seatNumber: map['Seat_Number'],
      isBooked: map['Is_Booked'],
      carriageId: map['CarriageID']
    );
  }
}
