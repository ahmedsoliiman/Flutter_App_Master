import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'seat_page.dart';

/// ==================== MODEL ==================== ///
class TripStopModel {
  final String stationName;
  final String arrivalTime;
  final String departureTime;

  TripStopModel({
    required this.stationName,
    required this.arrivalTime,
    required this.departureTime,
  });
}

/// ==================== TRIP PAGE ==================== ///
class TripPage extends StatefulWidget {
  final String trainName;
  final String from;
  final String to;
  final String date;
  final String departureTime;
  final String arrivalTime;
  final String trainId;
  final String tripId;
  final int passengerId;
  final String passengerName;
  final String passengerEmail;

  const TripPage({
    super.key,
    required this.trainName,
    required this.from,
    required this.to,
    required this.date,
    required this.departureTime,
    required this.arrivalTime,
    required this.trainId,
    required this.tripId,
    required this.passengerId,
    required this.passengerName,
    required this.passengerEmail,
  });

  @override
  State<TripPage> createState() => _TripPageState();
}
class _TripPageState extends State<TripPage> {

  /// ==================== VARIABLES ==================== ///
  final supabase = Supabase.instance.client;

  bool isLoading = true;
  String? errorMessage;
  List<TripStopModel> stops = [];
  int? expandedIndex;
  String? selectedAlightingStation;
  int stationsCount = 0;

  /// ==================== LIFECYCLE ==================== ///
  @override
  void initState() {
    super.initState();
    fetchStops();
  }

  /// ==================== DATABASE FUNCTIONS ==================== ///
  Future<void> fetchStops() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final response = await supabase
          .from('Trip_Stops')
          .select('''
            Stop_Order,
            Arrival_Time,
            Departure_Time,
            Station(StationName)
          ''')
          .eq('Trip_ID', int.parse(widget.tripId))
          .order('Stop_Order', ascending: true);

                      /// ===== Convert data into a list of TripStopModel objects ===== ///
      stops = (response as List).map((e) {
        return TripStopModel(
          stationName: e['Station']?['StationName'] ?? 'Unknown Station',
          arrivalTime: e['Arrival_Time'] ?? '--:--',
          departureTime: e['Departure_Time'] ?? '--:--',
        );
      }).toList();

                   /// ====== Set final destination as the default drop-off point ===== ///
      selectedAlightingStation = widget.to;
      calculateStationsCount();

    } catch (e) {
      debugPrint("Error loading stops: $e");
      setState(() {
        errorMessage = "Failed to load stops. Please check your connection.";
      });
    } finally {
      setState(() => isLoading = false);
    }
  }

  /// Calculate the number of stops between the selected boarding station and landing station ///
  void calculateStationsCount() {
    final allStations = getAllStations();

                          /// ===== Find the boarding station arrangement ===== ///
    final boardingIndex = allStations.indexWhere((s) => s.stationName == widget.from);

                     /// ===== Finding the order of the selected drop-off station ===== ///
    final alightingIndex = allStations.indexWhere((s) => s.stationName == selectedAlightingStation);
    if (boardingIndex != -1 && alightingIndex != -1 && alightingIndex > boardingIndex) {

             /// ===== Calculating the number of stations the passenger will pass through ===== ///
      stationsCount = alightingIndex - boardingIndex;
    } else {
      stationsCount = 0;
    }
  }

  /// ==================== HELPER FUNCTIONS ==================== ///

                    /// ===== Calculating the station stop duration in minutes ===== ///
  String calculateStopDuration(String arrival, String departure) {
    try {
      if (arrival == '--:--' || departure == '--:--') return "";
      final arr = arrival.split(":");
      final dep = departure.split(":");
      final arrMin = int.parse(arr[0]) * 60 + int.parse(arr[1]);
      final depMin = int.parse(dep[0]) * 60 + int.parse(dep[1]);
      int diff = depMin - arrMin;
      if (diff < 0) diff += 24 * 60;
      return "$diff min stop";
    } catch (_) {
      return "";
    }
  }

                   /// ===== Check if the station is the boarding station ===== ///
  bool isBoardingStation(String stationName) => stationName == widget.from;

                   /// ===== Check if the station is the selected drop-off station ===== ///
  bool isAlightingStation(String stationName) => stationName == selectedAlightingStation;

                  /// ===== Check if the station can be selected as a drop-off point ===== ///
  bool isSelectableAlightingStation(String stationName) {
    if (stationName == widget.from) return false;
    if (stationName == widget.to) return true;

    final allStations = getAllStations();
    final boardingIndex = allStations.indexWhere((s) => s.stationName == widget.from);
    final currentIndex = allStations.indexWhere((s) => s.stationName == stationName);
    return currentIndex > boardingIndex;
  }

                       /// ===== Determine the station card color according to its type ===== ///
  Color getStationCardColor(String stationName) {
    if (isBoardingStation(stationName)) return Colors.green.shade50;
    if (isAlightingStation(stationName)) return Colors.orange.shade50;
    return Colors.white;
  }

                          /// ===== Identify the station icon according to its type ===== ///
  IconData getStationIcon(String stationName) {
    if (isBoardingStation(stationName)) return Icons.trip_origin;
    if (isAlightingStation(stationName)) return Icons.flag;
    return Icons.train;
  }

                               /// ===== Get a list of all stations ===== ///
  List<TripStopModel> getAllStations() {
    return [
      TripStopModel(
        stationName: widget.from,
        arrivalTime: widget.departureTime,
        departureTime: widget.departureTime,
      ),
      ...stops,
      TripStopModel(
        stationName: widget.to,
        arrivalTime: widget.arrivalTime,
        departureTime: widget.arrivalTime,
      ),
    ];
  }

                         /// ===== Get arrival time for selected station ===== ///
  String _getArrivalTimeForSelectedStation() {
    final allStations = getAllStations();
    final selectedStation = allStations.firstWhere(
          (station) => station.stationName == selectedAlightingStation,
      orElse: () => allStations.last,
    );
    return selectedStation.arrivalTime;
  }

                    /// ===== dialog box appears confirming the drop-off station ===== ///
  void _showAlightingConfirmationDialog(String stationName) async {

               /// ===== Calculate the number of temporary stops for the selected station ===== ///
    final allStations = getAllStations();
    final boardingIndex = allStations.indexWhere((s) => s.stationName == widget.from);
    final selectedIndex = allStations.indexWhere((s) => s.stationName == stationName);
    final tempStationsCount = selectedIndex - boardingIndex;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Drop-off Point"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Do you want to alight at $stationName?"),
            const SizedBox(height: 12),

                                  /// =====   Trip summary ===== ///
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Trip Summary:",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text("From: ${widget.from}"),
                  Text("To: $stationName"),
                  Text("Number of stops: $tempStationsCount"),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                selectedAlightingStation = stationName;
                calculateStationsCount();
              });
              Navigator.pop(context);

                                   /// ===== Confirmation message ===== ///
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("✓ You will alight at $stationName ($stationsCount stops)"),
                  backgroundColor: Colors.orange,
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
            ),
            child: const Text("Confirm"),
          ),
        ],
      ),
    );
  }

  /// ==================== UI BUILD METHODS ==================== ///
  @override
  Widget build(BuildContext context) {
    final timelineStations = getAllStations();

    return Scaffold(
      backgroundColor: const Color(0xffF4F7FB),
      body: SafeArea(
        child: Column(
          children: [
                              /// ========== HEADER ========== ///
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF2C3E50), Color(0xff5234ac)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                                     /// ===== Train-Name ===== ///
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(widget.trainName,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),

                                          /// ===== Trip Route ===== ///
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(widget.from,
                          style: const TextStyle(color: Colors.white, fontSize: 18)),
                      const Icon(Icons.arrow_forward, color: Colors.white70),
                      Text(selectedAlightingStation ?? widget.to,
                          style: const TextStyle(color: Colors.white, fontSize: 18)),
                    ],
                  ),
                  const SizedBox(height: 16),
                                     /// ===== Trip information card ===== ///
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                                           /// ===== Departure-Time ===== ///
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Departure",
                                style: TextStyle(color: Colors.white70)),
                            Text(widget.departureTime,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                                      /// ===== Date & Number of stations ===== ///
                        Column(
                          children: [
                            Text(widget.date,
                                style: const TextStyle(color: Colors.white70)),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.amber,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                "$stationsCount stops",
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                                             /// ===== Arrival-Time ===== ///
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text("Arrival",
                                style: TextStyle(color: Colors.white70)),
                            Text(_getArrivalTimeForSelectedStation(),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                                            /// ===== Number of stops ===== ///
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.route, color: Colors.white70, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          stops.isEmpty ? "Direct Trip" : "${stops.length} intermediate stops",
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            /// ========== TIMELINE ========== ///
            Expanded(
              child: RefreshIndicator(
                onRefresh: fetchStops,
                child: Builder(
                  builder: (context) {
                    if (isLoading) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text("Loading trip details..."),
                          ],
                        ),
                      );
                    }

                    if (errorMessage != null) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.error_outline, size: 64, color: Colors.red),
                            const SizedBox(height: 16),
                            Text(errorMessage!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.red)),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: fetchStops,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2C3E50),
                              ),
                              child: const Text("Retry"),
                            ),
                          ],
                        ),
                      );
                    }

                    if (timelineStations.isEmpty) {
                      return const Center(
                        child: Text("No stops information available."),
                      );
                    }

                                         /// ===== Station List ===== ///
                    return ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      itemCount: timelineStations.length,
                      itemBuilder: (context, index) {
                        final station = timelineStations[index];
                        final isFirst = index == 0;
                        final isLast = index == timelineStations.length - 1;
                        final isBoarding = isBoardingStation(station.stationName);
                        final isAlighting = isAlightingStation(station.stationName);
                        final canSelectAlighting = isSelectableAlightingStation(station.stationName);

                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                             /// ===== Timeline column ===== ///
                              Column(
                                children: [
                                  if (!isFirst)
                                    Container(width: 2, height: 20, color: Colors.grey.shade300),
                                  CircleAvatar(
                                    radius: (isFirst || isLast) ? 16 : 12,
                                    backgroundColor: isFirst
                                        ? Colors.green
                                        : isAlighting
                                        ? Colors.orange
                                        : Colors.blue,
                                    child: Icon(
                                      getStationIcon(station.stationName),
                                      color: Colors.white,
                                      size: (isFirst || isLast) ? 18 : 14,
                                    ),
                                  ),
                                  if (!isLast)
                                    Expanded(
                                      child: Container(width: 2, color: Colors.grey.shade300),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 12),

                                             /// ===== Expandable station card ===== ///
                              Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    setState(() {
                                      expandedIndex = expandedIndex == index ? null : index;
                                    });
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    margin: const EdgeInsets.only(bottom: 16),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: expandedIndex == index
                                          ? Colors.blue.withValues(alpha: 0.1)
                                          : getStationCardColor(station.stationName),
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.05),
                                          blurRadius: 6,
                                          offset: const Offset(0, 3),
                                        )
                                      ],
                                      border: (isBoarding || isAlighting)
                                          ? Border.all(
                                        color: isBoarding ? Colors.green : Colors.orange,
                                        width: 1.5,
                                      )
                                          : null,
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                                     /// ===== Station name & status ===== ///
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Row(
                                                children: [
                                                  Text(
                                                    station.stationName,
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 16,
                                                      color: (isBoarding || isAlighting)
                                                          ? (isBoarding ? Colors.green : Colors.orange)
                                                          : Colors.black87,
                                                    ),
                                                  ),
                                                  if (isBoarding)
                                                    const Padding(
                                                      padding: EdgeInsets.only(left: 8.0),
                                                      child: Text("(Boarding)",
                                                          style: TextStyle(
                                                              fontSize: 12,
                                                              color: Colors.green)),
                                                    ),
                                                  if (isAlighting && selectedAlightingStation != widget.to)
                                                    const Padding(
                                                      padding: EdgeInsets.only(left: 8.0),
                                                      child: Text("(Alighting Here)",
                                                          style: TextStyle(
                                                              fontSize: 12,
                                                              color: Colors.orange,
                                                              fontWeight: FontWeight.bold)),
                                                    ),
                                                  if (isAlighting && selectedAlightingStation == widget.to)
                                                    const Padding(
                                                      padding: EdgeInsets.only(left: 8.0),
                                                      child: Text("(Final Stop)",
                                                          style: TextStyle(
                                                              fontSize: 12,
                                                              color: Colors.red)),
                                                    ),
                                                ],
                                              ),
                                            ),
                                                                 /// Drop-off button ===== ///
                                            if (canSelectAlighting && !isAlighting)
                                              Container(
                                                decoration: BoxDecoration(
                                                  color: Colors.orange,
                                                  borderRadius: BorderRadius.circular(20),
                                                ),
                                                child: InkWell(
                                                  onTap: () {
                                                    _showAlightingConfirmationDialog(station.stationName);
                                                  },
                                                  borderRadius: BorderRadius.circular(20),
                                                  child: const Padding(
                                                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(Icons.flag, size: 16, color: Colors.white),
                                                        SizedBox(width: 4),
                                                        Text(
                                                          "Alight Here",
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight: FontWeight.w600,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                                               /// ===== Expansion arrow ===== ///
                                            if (!canSelectAlighting)
                                              Icon(
                                                expandedIndex == index
                                                    ? Icons.keyboard_arrow_up
                                                    : Icons.keyboard_arrow_down,
                                                color: Colors.grey,
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                                         /// ===== Departure & Arrival time ===== ///
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text("Arrival: ${station.arrivalTime}"),
                                            Text("Departure: ${station.departureTime}"),
                                          ],
                                        ),
                                                             /// ===== Stop Details ===== ///
                                        if (expandedIndex == index)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 8),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Divider(),
                                                const SizedBox(height: 4),
                                                            /// ===== Stop Duration ===== ///
                                                Row(
                                                  children: [
                                                    const Icon(Icons.timer, size: 16, color: Colors.blue),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      calculateStopDuration(
                                                          station.arrivalTime,
                                                          station.departureTime),
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.w600,
                                                        color: Colors.blue,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                if (isBoarding)
                                                  const Padding(
                                                    padding: EdgeInsets.only(top: 4),
                                                    child: Text(
                                                      "✓ Boarding point - Be ready 15 minutes before departure",
                                                      style: TextStyle(fontSize: 12, color: Colors.green),
                                                    ),
                                                  ),
                                                if (isAlighting && selectedAlightingStation != widget.to)
                                                  const Padding(
                                                    padding: EdgeInsets.only(top: 4),
                                                    child: Text(
                                                      "📍 You will alight here - Please prepare your luggage",
                                                      style: TextStyle(fontSize: 12, color: Colors.orange, fontWeight: FontWeight.w600),
                                                    ),
                                                  ),
                                                if (isAlighting && selectedAlightingStation == widget.to)
                                                  const Padding(
                                                    padding: EdgeInsets.only(top: 4),
                                                    child: Text(
                                                      "🏁 Final destination - Please check for your belongings",
                                                      style: TextStyle(fontSize: 12, color: Colors.red),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),

      /// ========== BOTTOM BUTTON ========== ///
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: SizedBox(
            height: 55,
            child: ElevatedButton(
              onPressed: () {
                /// ===== Calculate arrival time for selected station ===== ///
                String arrivalTimeAtSelectedStation = _getArrivalTimeForSelectedStation();

                /// ===== Count the number of stations one last time ===== ///
                calculateStationsCount();

                /// ===== Move to Seat Page ===== ///
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SeatPage(
                      trainName: widget.trainName,
                      from: widget.from,
                      to: selectedAlightingStation ?? widget.to,
                      date: widget.date,
                      departureTime: widget.departureTime,
                      arrivalTime: arrivalTimeAtSelectedStation,
                      trainId: widget.trainId,
                      tripId: widget.tripId,
                      stationsCount: stationsCount,
                      passengerId: widget.passengerId,
                      passengerName: widget.passengerName,
                      passengerEmail: widget.passengerEmail,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2C3E50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(
                selectedAlightingStation != widget.to
                    ? "Continue ($stationsCount stops to $selectedAlightingStation)"
                    : "Select Seats ($stationsCount stops)",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}