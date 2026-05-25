import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shimmer/shimmer.dart';
import '../Model/trip_departure_model.dart';

class TripDeparturePage extends StatefulWidget {
  const TripDeparturePage({super.key});

  @override
  State<TripDeparturePage> createState() => _TripDeparturePageState();
}

class _TripDeparturePageState extends State<TripDeparturePage> {
  final supabase = Supabase.instance.client;
  List<TripDeparture> departures = [];
  List<TripDeparture> filteredDepartures = [];
  bool loading = true;

  // Lists for autocomplete
  List<Map<String, dynamic>> trips = [];
  List<Map<String, dynamic>> stations = [];

  final formKey = GlobalKey<FormState>();
  final departureIdController = TextEditingController();
  final tripIdController = TextEditingController();
  final arrivalTimeController = TextEditingController();
  final departureTimeController = TextEditingController();
  final stationIdController = TextEditingController();
  final filterController = TextEditingController();

  // Store selected values
  int? selectedTripId;
  int? selectedStationId;

  int rowsPerPage = 10;
  int currentPage = 0;

  @override
  void initState() {
    super.initState();
    fetchDepartures();
    fetchTrips();
    fetchStations();
  }

  @override
  void dispose() {
    departureIdController.dispose();
    tripIdController.dispose();
    arrivalTimeController.dispose();
    departureTimeController.dispose();
    stationIdController.dispose();
    filterController.dispose();
    super.dispose();
  }

  /// ====== Fetch Trips for Autocomplete ====== ///
  Future fetchTrips() async {
    try {
      final data = await supabase
          .from('Trip')
          .select()
          .order('Trip_ID', ascending: true);
      setState(() {
        trips = (data as List).map((e) => {
          'id': e['Trip_ID'],
          'name': e['Trip_Name'] ?? 'Trip ${e['Trip_ID']}',
        }).toList();
      });
    } catch (e) {
      print("FETCH TRIPS ERROR: $e");
    }
  }

  /// ====== Fetch Stations for Autocomplete ====== ///
  Future fetchStations() async {
    try {
      final data = await supabase
          .from('Station')
          .select()
          .order('StationID', ascending: true);
      setState(() {
        stations = (data as List).map((e) => {
          'id': e['StationID'],
          'name': e['StationName'],
          'abbreviation': e['Abbreviation'],
          'city': e['city'],
        }).toList();
      });
    } catch (e) {
      print("FETCH STATIONS ERROR: $e");
    }
  }

  /// ====== Fetch Departures ====== ///
  Future fetchDepartures() async {
    try {
      final data = await supabase
          .from('Trip Departure')
          .select()
          .order('DepartureID', ascending: true);
      departures = (data as List)
          .map((e) => TripDeparture.fromJson(e))
          .toList();
      applyFilters();
    } catch (e) {
      print("FETCH ERROR: $e");
    }
    setState(() {
      loading = false;
    });
  }

  /// ====== Filters ====== ///
  void applyFilters() {
    final q = filterController.text.toLowerCase();
    setState(() {
      filteredDepartures = departures.where((d) {
        return d.departureID.toString().contains(q) ||
            d.tripID.toString().contains(q) ||
            d.arrivalTime.toLowerCase().contains(q) ||
            d.departureTime.toLowerCase().contains(q) ||
            d.stationID.toString().contains(q);
      }).toList();
      currentPage = 0;
    });
  }

  /// ====== Get Current Page Rows ====== ///
  List<TripDeparture> getCurrentPageRows() {
    int start = currentPage * rowsPerPage;
    int end = start + rowsPerPage;
    if (end > filteredDepartures.length) {
      end = filteredDepartures.length;
    }
    return filteredDepartures.sublist(start, end);
  }

  /// ====== Go To Next Page ====== ///
  void nextPage() {
    if ((currentPage + 1) * rowsPerPage < filteredDepartures.length) {
      setState(() {
        currentPage++;
      });
    }
  }

  /// ====== Go To Previous Page ====== ///
  void previousPage() {
    if (currentPage > 0) {
      setState(() {
        currentPage--;
      });
    }
  }

  /// ====== Show Message ====== ///
  void showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        backgroundColor: isError ? Colors.red : Colors.green,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        content: Row(
          children: [
            Icon(
              isError ? Icons.error : Icons.check_circle,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future pickTime(TextEditingController controller) async {
    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      final hour = picked.hour.toString().padLeft(2, '0');
      final minute = picked.minute.toString().padLeft(2, '0');
      setState(() {
        controller.text = "$hour:$minute:00";
      });
    }
  }

  /// ====== Add Button ====== ///
  Future addDeparture() async {
    if (!formKey.currentState!.validate()) return;

    // التحقق من اختيار الرحلة
    if (selectedTripId == null) {
      showMessage("Please select a valid Trip", isError: true);
      return;
    }

    // التحقق من اختيار المحطة
    if (selectedStationId == null) {
      showMessage("Please select a valid Station", isError: true);
      return;
    }

    try {
      await supabase.from('Trip Departure').insert({
        "DepartureID": int.parse(departureIdController.text), // الآن هذا صحيح
        "Trip_ID": selectedTripId, // استخدام ID الرحلة المختار
        "ArrivalTime": arrivalTimeController.text,
        "DepartureTime": departureTimeController.text,
        "StationID": selectedStationId, // استخدام ID المحطة المختار
      });

      Navigator.pop(context);
      // Reset selections
      selectedTripId = null;
      selectedStationId = null;
      await fetchDepartures();
      showMessage("Trip departure added successfully");
    } catch (e) {
      showMessage("Error: $e", isError: true);
    }
  }

  /// ====== Edit Button ====== ///
  Future updateDeparture(int id) async {
    if (!formKey.currentState!.validate()) return;

    if (selectedTripId == null) {
      showMessage("Please select a valid Trip", isError: true);
      return;
    }
    if (selectedStationId == null) {
      showMessage("Please select a valid Station", isError: true);
      return;
    }

    try {
      await supabase.from('Trip Departure').update({
        "Trip_ID": selectedTripId,
        "ArrivalTime": arrivalTimeController.text,
        "DepartureTime": departureTimeController.text,
        "StationID": selectedStationId,
      }).eq('DepartureID', id);

      Navigator.pop(context);
      selectedTripId = null;
      selectedStationId = null;
      await fetchDepartures();
      showMessage("Trip departure updated successfully");
    } catch (e) {
      showMessage("Error: $e", isError: true);
    }
  }

  /// ====== Delete Button ====== ///
  Future deleteDeparture(int id) async {
    bool confirm = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Trip Departure"),
        content: const Text("Are you sure you want to delete this trip departure?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          )
        ],
      ),
    );
    if (confirm) {
      try {
        await supabase.from('Trip Departure').delete().eq('DepartureID', id);
        await fetchDepartures();
        showMessage("Trip departure deleted successfully");
      } catch (e) {
        showMessage("Error: $e", isError: true);
      }
    }
  }

  InputDecoration boxStyle(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  /// ====== Shimmer ====== ///
  Widget shimmerCell({double width = 80}) {
    return Container(
      width: width,
      height: 16,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  Widget shimmerTable() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              shimmerCell(width: 80),
              shimmerCell(width: 100),
              shimmerCell(width: 120),
              shimmerCell(width: 100),
              shimmerCell(width: 100),
            ],
          ),
          const SizedBox(height: 20),
          Column(
            children: List.generate(8, (index) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    shimmerCell(),
                    shimmerCell(),
                    shimmerCell(),
                    shimmerCell(),
                    shimmerCell(),
                  ],
                ),
              );
            }),
          )
        ],
      ),
    );
  }

  /// ====== No Results Widget ====== ///
  Widget buildNoResultsWidget(String searchQuery) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Results Found',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No trip departures match "$searchQuery"',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {
                filterController.clear();
                applyFilters();
              });
            },
            icon: const Icon(Icons.clear),
            label: const Text('Clear Search'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// ====== Empty Data Widget ====== ///
  Widget buildEmptyDataWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Data Available',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Click the "Add Departure" button to add trip departures',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  /// ====== Header ====== ///
  Widget buildHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF1976D2),
            Color(0xFF42A5F5),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(25),
          bottomRight: Radius.circular(25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            offset: Offset(0, 4),
          )
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 25,
            horizontal: 24,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.departure_board,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        "Trip Departures",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: showAddDialog,
                icon: const Icon(Icons.add),
                label: const Text("Add Departure"),
              )
            ],
          ),
        ),
      ),
    );
  }

  /// ====== Add Dialog ====== ///
  void showAddDialog() {
    departureIdController.clear();
    tripIdController.clear();
    arrivalTimeController.clear();
    departureTimeController.clear();
    stationIdController.clear();
    selectedTripId = null;
    selectedStationId = null;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Trip Departure"),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                /// Departure ID
                TextFormField(
                  controller: departureIdController,
                  decoration: boxStyle("Departure ID"),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly
                  ],
                  validator: (v) =>
                  v == null || v.isEmpty ? "Enter Departure ID" : null,
                ),
                const SizedBox(height: 12),

                /// Trip ID (Autocomplete)
                Autocomplete<Map<String, dynamic>>(
                  optionsBuilder: (text) {
                    if (text.text.isEmpty) {
                      return trips;
                    }
                    return trips.where((trip) =>
                    trip['id'].toString().contains(text.text.toLowerCase()) ||
                        trip['name'].toLowerCase().contains(text.text.toLowerCase()));
                  },
                  displayStringForOption: (trip) => '${trip['id']} - ${trip['name']}',
                  onSelected: (Map<String, dynamic> selectedTrip) {
                    setState(() {
                      selectedTripId = selectedTrip['id'];
                      tripIdController.text = '${selectedTrip['id']} - ${selectedTrip['name']}';
                    });
                  },
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    tripIdController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: "Trip",
                        hintText: "Search by Trip ID or Name",
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (selectedTripId == null && (value == null || value.isEmpty)) {
                          return 'Please select a Trip';
                        }
                        return null;
                      },
                    );
                  },
                ),
                const SizedBox(height: 12),

                /// Station ID (Autocomplete)
                Autocomplete<Map<String, dynamic>>(
                  optionsBuilder: (text) {
                    if (text.text.isEmpty) {
                      return stations;
                    }
                    return stations.where((station) =>
                    station['id'].toString().contains(text.text.toLowerCase()) ||
                        station['name'].toLowerCase().contains(text.text.toLowerCase()) ||
                        station['abbreviation'].toLowerCase().contains(text.text.toLowerCase()) ||
                        station['city'].toLowerCase().contains(text.text.toLowerCase()));
                  },
                  displayStringForOption: (station) =>
                  '${station['id']} - ${station['name']} (${station['abbreviation']})',
                  onSelected: (Map<String, dynamic> selectedStation) {
                    setState(() {
                      selectedStationId = selectedStation['id'];
                      stationIdController.text = '${selectedStation['id']} - ${selectedStation['name']} (${selectedStation['abbreviation']})';
                    });
                  },
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    stationIdController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: "Station",
                        hintText: "Search by ID, Name, Abbreviation or City",
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (selectedStationId == null && (value == null || value.isEmpty)) {
                          return 'Please select a Station';
                        }
                        return null;
                      },
                    );
                  },
                ),
                const SizedBox(height: 12),

                /// Arrival Time
                TextFormField(
                  controller: arrivalTimeController,
                  readOnly: true,
                  decoration: boxStyle("Arrival Time"),
                  onTap: () => pickTime(arrivalTimeController),
                  validator: (v) =>
                  v == null || v.isEmpty ? "Select Arrival Time" : null,
                ),
                const SizedBox(height: 12),

                /// Departure Time
                TextFormField(
                  controller: departureTimeController,
                  readOnly: true,
                  decoration: boxStyle("Departure Time"),
                  onTap: () => pickTime(departureTimeController),
                  validator: (v) =>
                  v == null || v.isEmpty ? "Select Departure Time" : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: addDeparture,
            child: const Text("Add"),
          )
        ],
      ),
    );
  }

  /// ====== Edit Dialog ====== ///
  void showEditDialog(TripDeparture departure) {
    // Find selected trip and station
    final selectedTrip = trips.firstWhere(
          (t) => t['id'] == departure.tripID,
      orElse: () => {'id': departure.tripID, 'name': departure.tripID.toString()},
    );
    final selectedStation = stations.firstWhere(
          (s) => s['id'] == departure.stationID,
      orElse: () => {
        'id': departure.stationID,
        'name': departure.stationID.toString(),
        'abbreviation': '',
        'city': ''
      },
    );

    selectedTripId = selectedTrip['id'];
    selectedStationId = selectedStation['id'];
    tripIdController.text = '${selectedTrip['id']} - ${selectedTrip['name']}';
    stationIdController.text = '${selectedStation['id']} - ${selectedStation['name']} (${selectedStation['abbreviation']})';
    arrivalTimeController.text = departure.arrivalTime;
    departureTimeController.text = departure.departureTime;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Trip Departure"),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                /// Departure ID (read-only)
                TextFormField(
                  initialValue: departure.departureID.toString(),
                  enabled: false,
                  decoration: boxStyle("Departure ID"),
                ),
                const SizedBox(height: 12),

                /// Trip Autocomplete
                Autocomplete<Map<String, dynamic>>(
                  initialValue: TextEditingValue(text: tripIdController.text),
                  optionsBuilder: (text) {
                    if (text.text.isEmpty) {
                      return trips;
                    }
                    return trips.where((trip) =>
                    trip['id'].toString().contains(text.text.toLowerCase()) ||
                        trip['name'].toLowerCase().contains(text.text.toLowerCase()));
                  },
                  displayStringForOption: (trip) => '${trip['id']} - ${trip['name']}',
                  onSelected: (Map<String, dynamic> selectedTrip) {
                    setState(() {
                      selectedTripId = selectedTrip['id'];
                      tripIdController.text = '${selectedTrip['id']} - ${selectedTrip['name']}';
                    });
                  },
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    tripIdController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: "Trip",
                        hintText: "Search by Trip ID or Name",
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (selectedTripId == null && (value == null || value.isEmpty)) {
                          return 'Please select a Trip';
                        }
                        return null;
                      },
                    );
                  },
                ),
                const SizedBox(height: 12),

                /// Station Autocomplete
                Autocomplete<Map<String, dynamic>>(
                  initialValue: TextEditingValue(text: stationIdController.text),
                  optionsBuilder: (text) {
                    if (text.text.isEmpty) {
                      return stations;
                    }
                    return stations.where((station) =>
                    station['id'].toString().contains(text.text.toLowerCase()) ||
                        station['name'].toLowerCase().contains(text.text.toLowerCase()) ||
                        station['abbreviation'].toLowerCase().contains(text.text.toLowerCase()) ||
                        station['city'].toLowerCase().contains(text.text.toLowerCase()));
                  },
                  displayStringForOption: (station) =>
                  '${station['id']} - ${station['name']} (${station['abbreviation']})',
                  onSelected: (Map<String, dynamic> selectedStation) {
                    setState(() {
                      selectedStationId = selectedStation['id'];
                      stationIdController.text = '${selectedStation['id']} - ${selectedStation['name']} (${selectedStation['abbreviation']})';
                    });
                  },
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    stationIdController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: "Station",
                        hintText: "Search by ID, Name, Abbreviation or City",
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (selectedStationId == null && (value == null || value.isEmpty)) {
                          return 'Please select a Station';
                        }
                        return null;
                      },
                    );
                  },
                ),
                const SizedBox(height: 12),

                /// Arrival Time
                TextFormField(
                  controller: arrivalTimeController,
                  readOnly: true,
                  decoration: boxStyle("Arrival Time"),
                  onTap: () => pickTime(arrivalTimeController),
                  validator: (v) =>
                  v == null || v.isEmpty ? "Select Arrival Time" : null,
                ),
                const SizedBox(height: 12),

                /// Departure Time
                TextFormField(
                  controller: departureTimeController,
                  readOnly: true,
                  decoration: boxStyle("Departure Time"),
                  onTap: () => pickTime(departureTimeController),
                  validator: (v) =>
                  v == null || v.isEmpty ? "Select Departure Time" : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => updateDeparture(departure.departureID),
            child: const Text("Update"),
          )
        ],
      ),
    );
  }

  /// ====== Build Data Table ====== ///
  Widget buildDataTable() {
    final pageRows = getCurrentPageRows();
    return Expanded(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text("Departure ID")),
                    DataColumn(label: Text("Trip ID")),
                    DataColumn(label: Text("Arrival Time")),
                    DataColumn(label: Text("Departure Time")),
                    DataColumn(label: Text("Station ID")),
                    DataColumn(label: Text("Actions")),
                  ],
                  rows: pageRows.map((departure) {
                    return DataRow(
                      cells: [
                        DataCell(Text(departure.departureID.toString())),
                        DataCell(Text(departure.tripID.toString())),
                        DataCell(Text(departure.arrivalTime)),
                        DataCell(Text(departure.departureTime)),
                        DataCell(Text(departure.stationID.toString())),
                        DataCell(Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.orange),
                              onPressed: () => showEditDialog(departure),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => deleteDeparture(departure.departureID),
                            ),
                          ],
                        ))
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: previousPage,
                icon: const Icon(Icons.remove_circle, color: Colors.red, size: 32),
              ),
              const SizedBox(width: 20),
              Text(
                "Page ${currentPage + 1} of ${(filteredDepartures.length / rowsPerPage).ceil()}",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(width: 20),
              IconButton(
                onPressed: nextPage,
                icon: const Icon(Icons.add_circle, color: Colors.green, size: 32),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// ====== Main UI ====== ///
  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: shimmerTable(),
        ),
      );
    }

    final isSearching = filterController.text.isNotEmpty;

    return Scaffold(
      body: Column(
        children: [
          buildHeader(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const SizedBox(height: 5),
                  TextField(
                    controller: filterController,
                    decoration: const InputDecoration(
                      labelText: "Search / Filter",
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) => applyFilters(),
                  ),
                  const SizedBox(height: 20),

                  /// ====== Conditional Rendering ====== ///
                  if (filteredDepartures.isEmpty && isSearching)
                    Expanded(child: buildNoResultsWidget(filterController.text))
                  else if (filteredDepartures.isNotEmpty)
                    buildDataTable()
                  else if (filteredDepartures.isEmpty && !isSearching)
                      Expanded(child: buildEmptyDataWidget()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}