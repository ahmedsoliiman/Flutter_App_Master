import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'trip_page.dart';
import 'booking_page.dart';
import 'profile_page.dart';
import 'chatbot_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ==================== DATA MODEL ====================  ///
class TripDeparture {
  final int departureId;
  final int tripId;
  final String from;
  final String to;
  final DateTime date;
  final String departureTime;
  final String arrivalTime;
  final String trainName;
  final String trainType;
  final int trainId;
  List<String> stops;

  TripDeparture({
    required this.departureId,
    required this.tripId,
    required this.from,
    required this.to,
    required this.date,
    required this.departureTime,
    required this.arrivalTime,
    required this.trainName,
    required this.trainType,
    required this.trainId,
    this.stops = const [],
  });

      /// Converting data from the database to a TripDeparture object ///
  factory TripDeparture.fromMap(Map<String, dynamic> map) {
    final trip = map['Trip'] ?? {};
    final train = trip['Train'] ?? {};

    return TripDeparture(
      departureId: map['DepartureID'],
      tripId: trip['Trip_ID'],
      from: trip['From'],
      to: trip['To'],
      date: DateTime.parse(trip['Date'].toString()),
      departureTime: map['DepartureTime'].toString().substring(0, 5),
      arrivalTime: map['ArrivalTime'].toString().substring(0, 5),
      trainName: train['Train_Name'],
      trainType: train['Train_Type'],
      trainId: trip['Train_ID'],
    );
  }
}

/// ==================== MAIN DASHBOARD PAGE ==================== ///
class DashboardPage extends StatefulWidget {
  final String userName;
  final String userEmail;
  final int passengerId;

  const DashboardPage({
    super.key,
    required this.userName,
    required this.userEmail,
    required this.passengerId,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}
class _DashboardPageState extends State<DashboardPage> {

                       /// ===== VARIABLES ===== ///

  final supabase = Supabase.instance.client;
  final stations = [
    'Cairo', 'Alexandria', 'El-Giza', 'Aswan', 'Asyut',
    'Mansoura', 'Port Said', 'Ismailia', 'Suez', 'Luxor', 'Damietta',
    'Tanta','Zagazig','Arish','Kom Ombo','Kafr el-zaiat','Idai el-Barud',
    'Damnhour','Sidi Gaber','Beni suef','El-Minia',' Idfu',' Qesna',' Birkat el-Saba',
    ' Nag Hammadi'
  ];
  final trainTypes = [
    'VIP', 'Talgo', 'Sleeper', 'Economy', 'AC',
    'Tahya Masr', 'Ordinary'
  ];

                       /// ===== Search Variables ===== ///
  String? fromCity;
  String? toCity;
  List<String> selectedTrainTypes = [];
  DateTime? selectedDate;

                          /// ===== Trip lists ===== ///
  List<TripDeparture> allTrips = [];
  List<TripDeparture> filteredTrips = [];
  int _selectedIndex = 0;

                     /// ===== DATABASE FUNCTIONS ===== ///
  Future<void> loadTrips() async {
    try {
      final response = await supabase.from('Trip Departure').select('''
        DepartureID,
        DepartureTime,
        ArrivalTime,
        Trip (
          Trip_ID,
          From,
          To,
          Date,
          Train_ID,
          Train (
            Train_Name,
            Train_Type
          )
        )
      ''');

      allTrips = (response as List).map((e) => TripDeparture.fromMap(e)).toList();

                      /// ===== Get stops for each trip ===== ///
      await Future.wait(allTrips.map((trip) async {
        trip.stops = await getStopsForTrip(trip.tripId);
      }));

      setState(() {});
    } catch (e) {
      debugPrint('Error loading trips: $e');
    }
  }

                       /// ===== Get stops for specific trip ===== ///
  Future<List<String>> getStopsForTrip(int tripId) async {
    final response = await supabase
        .from('Trip_Stops')
        .select('Stop_Order, Station(StationName)')
        .eq('Trip_ID', tripId)
        .order('Stop_Order', ascending: true);

    return (response as List)
        .map((e) => e['Station']['StationName'].toString())
        .toList();
  }

                                /// ===== Search trips ===== ///
  Future<void> searchTrips() async {
    if (fromCity == null || toCity == null || selectedDate == null) {
      filteredTrips = [];
      setState(() {});
      return;
    }
    try {
      final start = DateTime(
        selectedDate!.year,
        selectedDate!.month,
        selectedDate!.day,
      );
      final end = start.add(const Duration(days: 1));
      final response = await supabase
          .from('Trip Departure')
          .select('''
          DepartureID,
          DepartureTime,
          ArrivalTime,
          Trip!inner (
            Trip_ID,
            From,
            To,
            Date,
            Train_ID,
            Train (
              Train_Name,
              Train_Type
            )
          )
        ''')
          .eq('Trip.From', fromCity!)
          .eq('Trip.To', toCity!)
          .gte('Trip.Date', start.toIso8601String())
          .lt('Trip.Date', end.toIso8601String());
      final trips =
      (response as List).map((e) => TripDeparture.fromMap(e)).toList();

                            /// ===== Get stops for resulting trip ===== ///
      await Future.wait(trips.map((trip) async {
        trip.stops = await getStopsForTrip(trip.tripId);
      }));

                            /// ===== Sorting by Departure-Time ===== ///
      trips.sort((a, b) => a.departureTime.compareTo(b.departureTime));
      setState(() {
        filteredTrips = trips;
      });

                         /// ===== Filter by specific Train-Type ===== ///
      if (selectedTrainTypes.isNotEmpty) {
        trips.removeWhere(
              (trip) => !selectedTrainTypes.contains(trip.trainType),
        );
      }
    } catch (e) {
      debugPrint("Search error: $e");
    }
  }

  /// ==================== UI BUILD METHODS ==================== ///
  @override
  Widget build(BuildContext context) {
    Widget bodyContent;
    switch (_selectedIndex) {
      case 0:
        bodyContent = buildDashboard();
        break;
      case 1:
        bodyContent = BookingPage(passengerId: widget.passengerId);
        break;
      case 2:
        bodyContent = ProfilePage(
          name: widget.userName,
          email: widget.userEmail,
        );
        break;
      default:
        bodyContent = buildDashboard();
    }
    return Scaffold(
      backgroundColor: const Color(0xffF4F7FB),
      body: bodyContent,
                                   /// ===== Chatbot button ===== ///
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatbotPage(userEmail: widget.userEmail),
            ),
          );
        },
        backgroundColor: const Color(0xFF2C3E50),
        child: const Icon(Icons.chat, color: Colors.white),
      ),
                                 /// ===== Bottom navigation bar ===== ///
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (idx) => setState(() => _selectedIndex = idx),
        selectedItemColor: const Color(0xFF2C3E50),
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.book_online), label: "Booking"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }

                   /// ===== Train-Type interface (Multiple-Choice) ===== ///
  Widget buildTrainTypeSelector() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: () async {
          List<String> tempSelected = List.from(selectedTrainTypes);
          await showDialog(
            context: context,
            builder: (context) {
              return AlertDialog(
                title: const Text("Select Train Types"),
                content: StatefulBuilder(
                  builder: (context, setStateDialog) {
                    return SingleChildScrollView(
                      child: Column(
                        children: trainTypes.map((type) {
                          return CheckboxListTile(
                            title: Text(type),
                            value: tempSelected.contains(type),
                            onChanged: (value) {
                              setStateDialog(() {
                                if (value!) {
                                  tempSelected.add(type);
                                } else {
                                  tempSelected.remove(type);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Cancel"),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        selectedTrainTypes = tempSelected;
                      });
                      Navigator.pop(context);
                    },
                    child: const Text("Apply"),
                  ),
                ],
              );
            },
          );
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: "Train Type",
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            selectedTrainTypes.isEmpty
                ? "Select Train Type"
                : selectedTrainTypes.join(", "),
          ),
        ),
      ),
    );
  }

                              /// ===== Trip search screen ===== ///
  Widget buildDashboard() {
    return SingleChildScrollView(
      child: Column(
        children: [
                              /// ========== HEADER ========== ///
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1A2A3A), Color(0xFF2C3E50), Color(0xff5234ac)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(35),
                bottomRight: Radius.circular(35),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              children: [
                                 /// ===== Decorated circles ===== ///
                Positioned(
                  top: -50,
                  right: -50,
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.05),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -30,
                  left: -30,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.05),
                    ),
                  ),
                ),
                                      /// ===== Header content ===== ///
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                                   /// ===== Welcome & History ===== ///
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Hello, ${widget.userName.split(' ')[0]}!",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                "Where are you heading today?",
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                                            /// ===== Current Date ===== ///
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today, color: Colors.white, size: 12),
                                const SizedBox(width: 4),
                                Text(
                                  DateFormat('dd MMM yyyy').format(DateTime.now()),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                                          /// ===== Train Icon & Text ===== ///
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const FaIcon(
                              FontAwesomeIcons.train,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Find Your Journey",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  "Book train tickets easily",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          /// ==================== CARD SEARCH ==================== ///
          Transform.translate(
            offset: const Offset(0, -3),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                                      /// ===== Search title ===== ///
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF2C3E50), Color(0xff5234ac)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.search, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        "Search Filters",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2C3E50),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                                      /// ===== From + To field ===== ///
                  Row(
                    children: [
                      Expanded(
                        child: buildAutocompleteField(
                          label: "From",
                          selectedValue: fromCity,
                          items: stations.where((s) => s != toCity).toList(),
                          onSelected: (v) => setState(() => fromCity = v),
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2C3E50).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.swap_horiz,
                          color: Color(0xFF2C3E50),
                          size: 20,
                        ),
                      ),
                      Expanded(
                        child: buildAutocompleteField(
                          label: "To",
                          selectedValue: toCity,
                          items: stations.where((s) => s != fromCity).toList(),
                          onSelected: (v) => setState(() => toCity = v),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),
                  buildTrainTypeSelector(),  // Train-Type selection
                  const SizedBox(height: 10),
                  buildDatePicker(),         // Date selection

                  const SizedBox(height: 16),
                                          /// ===== Search Button ===== ///
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton(
                      onPressed: searchTrips,
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        backgroundColor: const Color(0xFF2C3E50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.train, color: Colors.white, size: 22),
                          SizedBox(width: 10),
                          Text(
                            "Search Trips",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          /// ============= RESULTS ============= ///
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              children: filteredTrips.isEmpty
                  ? [
                             /// ===== "No trips available" message ===== ///
                Container(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      Icon(
                        Icons.train_outlined,
                        size: 80,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "No trips available",
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Try changing your search criteria",
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ]
                  : filteredTrips.map(buildTripCard).toList(),  // Show trip card
            ),
          ),
        ],
      ),
    );
  }

  /// ===== AutoComplete field for cities ===== ///
  Widget buildAutocompleteField({
    required String label,
    required String? selectedValue,
    required List<String> items,
    required Function(String) onSelected,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Autocomplete<String>(
        initialValue: TextEditingValue(text: selectedValue ?? ''),
        optionsBuilder: (text) {
          if (text.text.isEmpty) return items;
          return items.where((e) => e.toLowerCase().contains(text.text.toLowerCase()));
        },
        onSelected: (value) {
          onSelected(value);
          FocusScope.of(context).unfocus();
        },
        fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
          return TextField(
            controller: controller,
            focusNode: focusNode,
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: Icon(
                label == "From" ? Icons.location_on : Icons.location_city,
                color: const Color(0xFF2C3E50).withValues(alpha: 0.6),
                size: 20,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              filled: true,
              fillColor: Colors.grey.shade50,
            ),
          );
        },
      ),
    );
  }

  /// ===== (Date Picker) ===== ///
  Widget buildDatePicker() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: () async {
          final d = await showDatePicker(
            context: context,
            initialDate: selectedDate ?? DateTime.now(),
            firstDate: DateTime.now(),
            lastDate: DateTime(2030),
          );
          if (d != null) setState(() => selectedDate = d);
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: "Date",
            prefixIcon: const Icon(Icons.calendar_today, size: 20),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
          ),
          child: Text(
            selectedDate != null
                ? DateFormat('EEEE, dd MMM yyyy').format(selectedDate!)
                : "Select Date",
            style: TextStyle(
              color: selectedDate != null ? Colors.black87 : Colors.grey.shade600,
            ),
          ),
        ),
      ),
    );
  }

  /// ===== Single trip card ===== ///
  Widget buildTripCard(TripDeparture t) {
    return GestureDetector(
      onTap: () {
                                 /// ===== Move to trip page ===== ///
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TripPage(
              trainName: t.trainName,
              from: t.from,
              to: t.to,
              date: DateFormat('yyyy-MM-dd').format(t.date),
              departureTime: t.departureTime,
              arrivalTime: t.arrivalTime,
              trainId: t.trainId.toString(),
              tripId: t.tripId.toString(),
              passengerId: widget.passengerId,
              passengerName: widget.userName,
              passengerEmail: widget.userEmail,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2C3E50), Color(0xff5234ac)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 12,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
                                   /// ===== Train-Type & Name ===== ///
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const FaIcon(FontAwesomeIcons.train, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      t.trainName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(51),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    t.trainType,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

                                 /// ===== Departure & Arrival time ===== ///
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.departureTime,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.from,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Expanded(child: Divider(color: Colors.white54, thickness: 1)),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(Icons.arrow_forward, color: Colors.white, size: 18),
                        ),
                        Expanded(child: Divider(color: Colors.white54, thickness: 1)),
                      ],
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      t.arrivalTime,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.to,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

                                     /// ===== Trip Stops ===== ///
            if (t.stops.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Stops:",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: t.stops.map((stop) {
                        return Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(51),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            stop,
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 13),

                                       /// ===== Trip Date ===== ///
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Date: ${DateFormat('yyyy-MM-dd').format(t.date)}",
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
              ],
            ),
          ],
        ),
      ),
    );
  }
}