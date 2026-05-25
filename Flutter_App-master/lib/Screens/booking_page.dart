import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../Model/booking_model.dart';
import 'bookingDetails_page.dart';

class BookingPage extends StatefulWidget {
final int passengerId;
const BookingPage({super.key, required this.passengerId});

@override
State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
final supabase = Supabase.instance.client;

List<Booking> bookings = [];
List<Booking> filteredBookings = [];
bool loading = true;
DateTime? selectedDate;
String selectedStatus = "All";

@override
void initState() {
super.initState();
fetchBookings();
}

/// ==================== FETCH BOOKINGS FROM SUPABASE ==================== ///
Future fetchBookings() async {
setState(() => loading = true);
try {
  final data = await supabase
      .from('Booking')
      .select()
      .eq('Passenger_ID', widget.passengerId)
      .order('BookingDate', ascending: false);

  bookings = (data as List).map((e) => Booking.fromJson(e)).toList();
  applyFilter();
} catch (e) {
  debugPrint('Error: $e');
  if (mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Failed to load bookings')));
  }
} finally {
  setState(() => loading = false);
}
}

/// ==================== FILTER LOGIC ==================== ///
void applyFilter() {
filteredBookings = bookings.where((b) {
  bool matchDate = true;
  bool matchStatus = true;

  if (selectedDate != null) {
    final date = DateTime.parse(b.bookingDate);
    matchDate = date.year == selectedDate!.year &&
    date.month == selectedDate!.month &&
    date.day == selectedDate!.day;
  }

  if (selectedStatus != "All") {
    matchStatus = b.status == selectedStatus;
  }

  return matchDate && matchStatus;
}).toList();

setState(() {});
}

Future pickDate() async {
final picked = await showDatePicker(
  context: context,
  initialDate: DateTime.now(),
  firstDate: DateTime(2020),
  lastDate: DateTime(2030),
);

if (picked != null) {
  selectedDate = picked;
  applyFilter();
}
}

void clearFilter() {
selectedDate = null;
applyFilter();
}

/// ==================== UI HELPERS ==================== ///
Widget _buildStat(String title, String value) {
return Column(
  children: [
    Text(value,
      style: const TextStyle(
        color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
    const SizedBox(height: 4),
    Text(title, style: const TextStyle(color: Colors.white70)),
  ],
);
}

Widget _statusFilter(String status) {
final selected = selectedStatus == status;
return GestureDetector(
  onTap: () {
    selectedStatus = status;
    applyFilter();
  },
  child: Container(
    margin: const EdgeInsets.only(right: 10),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: selected ? const Color(0xff5234ac) : Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
    ),
    child: Text(
      status,
      style: TextStyle(
        color: selected ? Colors.white : Colors.black87,
        fontWeight: FontWeight.bold),
    ),
  ),
);
}

Widget _buildCard(Booking booking, String dateStr) {
final currentStatus = booking.status;

return Container(
  margin: const EdgeInsets.only(bottom: 16),
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: currentStatus == "Cancelled" ? Colors.red[50] : Colors.white,
    borderRadius: BorderRadius.circular(20),
    boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)],
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text("Booking #${booking.bookingId}",
            style: const TextStyle(fontWeight: FontWeight.bold)),
          _statusBadge(currentStatus),
        ],
      ),
      const SizedBox(height: 6),
      Text(dateStr, style: const TextStyle(color: Colors.grey)),
      const SizedBox(height: 10),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text("${booking.numberofSeats} Seats"),
          Text("${booking.amount} EGP",
            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xff5234ac))),
        ],
      ),
      // Show payment status if available
      if (booking.paymentStatus != null) ...[
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(Icons.payment, size: 14, color: Colors.grey.shade600),
            const SizedBox(width: 4),
            Text("Payment: ${booking.paymentStatus}",
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          ],
        ),
      ],
      const SizedBox(height: 10),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BookingDetailsPage(
                  booking: booking,
                  onCancelRefresh: () {
                    // Refresh the booking list after cancellation
                    fetchBookings();
                  },
                ),
              ),
            );
            // Refresh after returning from details page
            fetchBookings();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xff5234ac),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: const Text("View Details", style: TextStyle(color: Colors.white)),
        ),
      ),
    ],
  ),
);
}

Widget _statusBadge(String status) {
  Color color;
  switch (status) {
    case "Cancelled":
      color = Colors.red;
      break;
    case "Pending":
      color = Colors.orange;
      break;
    case "Confirmed":
      color = Colors.green;
      break;
    default:
      color = Colors.grey;
  }
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      status,
      style: TextStyle(
        color: color,
        fontWeight: FontWeight.bold,
        fontSize: 12),
    ),
  );
}

/// ==================== BUILD ==================== ///
@override
Widget build(BuildContext context) {
if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

return Scaffold(
  backgroundColor: const Color(0xffF4F7FB),
  body: Column(
    children: [
      /// HEADER with Stats
      Container(
        height: 220,
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 50, 24, 24),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2C3E50), Color(0xff5234ac)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(32),
            bottomRight: Radius.circular(32)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text("Welcome 👋",
                      style: TextStyle(color: Colors.white70, fontSize: 16)),
                    SizedBox(height: 6),
                    Text("Your Bookings",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold)),
                  ],
                ),
                const CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, color: Color(0xff5234ac)),
                ),
              ],
            ),
            const SizedBox(height: 25),
            /// STATS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStat("Bookings", bookings.length.toString()),
                _buildStat(
                  "Seats", bookings.fold(0, (s, b) => s + b.numberofSeats).toString()),
                _buildStat(
                  "Spent", "${bookings.fold(0, (s, b) => s + b.amount)} EGP"),
              ],
            )
          ],
        ),
      ),

      /// FILTER
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 18),
                          const SizedBox(width: 8),
                          Text(selectedDate == null
                            ? "Filter by date"
                              : DateFormat('yyyy-MM-dd').format(selectedDate!)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                if (selectedDate != null)
                  IconButton(onPressed: clearFilter, icon: const Icon(Icons.close))
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _statusFilter("All"),
                  _statusFilter("Confirmed"),
                  _statusFilter("Pending"),
                  _statusFilter("Cancelled"),
                ],
              ),
            ),
          ],
        ),
      ),

      /// LIST
      Expanded(
        child: RefreshIndicator(
          onRefresh: fetchBookings,
          child: filteredBookings.isEmpty
            ? ListView(
              children: const [
                SizedBox(height: 200),
                Center(child: Text("No bookings found")),
              ],
            )
              : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filteredBookings.length,
              itemBuilder: (context, index) {
                final booking = filteredBookings[index];
                final dateStr =
                DateFormat('yyyy-MM-dd').format(DateTime.parse(booking.bookingDate));
                return _buildCard(booking, dateStr);
              },
            ),
        ),
      ),
    ],
  ),
);
}
}