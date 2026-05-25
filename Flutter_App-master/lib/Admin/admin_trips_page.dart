import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shimmer/shimmer.dart';
import '../Model/trip_model.dart';

class TripsPage extends StatefulWidget {
  const TripsPage({super.key});

  @override
  State<TripsPage> createState() => _TripsPageState();
}

class _TripsPageState extends State<TripsPage> {
  final supabase = Supabase.instance.client;

  List<Trip> trips = [];
  List<Trip> filteredTrips = [];
  bool loading = true;

  // For Train Autocomplete
  List<Map<String, dynamic>> trains = [];

  // For From/To Autocomplete – distinct stations from existing trips
  List<String> tripStations = [];

  final formKey = GlobalKey<FormState>();
  final tripIdController = TextEditingController();
  final trainIdController = TextEditingController();
  final fromController = TextEditingController();
  final toController = TextEditingController();
  final dateController = TextEditingController(); // سيتم إخفاؤه ولكن نبقي عليه
  final filterController = TextEditingController();

  // Selected values
  int? selectedTrainId;
  String? selectedFromStation;
  String? selectedToStation;

  int rowsPerPage = 10;
  int currentPage = 0;

  @override
  void initState() {
    super.initState();
    fetchTrips();
    fetchTrains();
    fetchTripStations();
  }

  @override
  void dispose() {
    tripIdController.dispose();
    trainIdController.dispose();
    fromController.dispose();
    toController.dispose();
    dateController.dispose();
    filterController.dispose();
    super.dispose();
  }

  /// ===== Fetch Trains for Autocomplete ===== ///
  Future fetchTrains() async {
    try {
      final data = await supabase
          .from('Train')
          .select()
          .order('Train_ID', ascending: true);
      setState(() {
        trains = (data as List).map((e) => {
          'id': e['Train_ID'],
          'name': e['Train_Name'] ?? 'Train ${e['Train_ID']}',
        }).toList();
      });
    } catch (e) {
      print("FETCH TRAINS ERROR: $e");
    }
  }

  /// ===== Fetch distinct From/To stations from Trip table ===== ///
  Future fetchTripStations() async {
    try {
      final data = await supabase.from('Trip').select('From, To');
      Set<String> unique = {};
      for (var row in data as List) {
        if (row['From'] != null && row['From'].toString().isNotEmpty) {
          unique.add(row['From'].toString());
        }
        if (row['To'] != null && row['To'].toString().isNotEmpty) {
          unique.add(row['To'].toString());
        }
      }
      setState(() {
        tripStations = unique.toList()..sort();
      });
    } catch (e) {
      print("FETCH TRIP STATIONS ERROR: $e");
    }
  }

  /// ===== Fetch Trips ===== ///
  Future fetchTrips() async {
    try {
      final data = await supabase
          .from('Trip')
          .select()
          .order('Trip_ID', ascending: true);
      trips = (data as List).map((e) => Trip.fromJson(e)).toList();
      applyFilters();
    } catch (e) {
      showMessage("Error fetching trips: $e", isError: true);
    }
    setState(() {
      loading = false;
    });
  }

  /// ===== Apply Filters ===== ///
  void applyFilters() {
    final q = filterController.text.toLowerCase();
    setState(() {
      filteredTrips = trips.where((t) {
        return t.tripId.toString().contains(q) ||
            t.trainId.toString().contains(q) ||
            t.from.toLowerCase().contains(q) ||
            t.to.toLowerCase().contains(q);
      }).toList();
      currentPage = 0;
    });
  }

  /// ===== Pagination Helpers ===== ///
  List<Trip> getCurrentPageRows() {
    int start = currentPage * rowsPerPage;
    int end = start + rowsPerPage;
    if (end > filteredTrips.length) end = filteredTrips.length;
    return filteredTrips.sublist(start, end);
  }

  void nextPage() {
    if ((currentPage + 1) * rowsPerPage < filteredTrips.length) {
      setState(() => currentPage++);
    }
  }

  void previousPage() {
    if (currentPage > 0) setState(() => currentPage--);
  }

  /// ===== Snackbar Helper ===== ///
  void showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        backgroundColor: isError ? Colors.red : Colors.green,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            Icon(isError ? Icons.error : Icons.check_circle, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// ===== Add Trip ===== ///
  Future addTrip() async {
    if (!formKey.currentState!.validate()) return;

    if (selectedTrainId == null) {
      showMessage("Please select a valid Train", isError: true);
      return;
    }
    if (fromController.text.isEmpty) {
      showMessage("Please select a 'From' station", isError: true);
      return;
    }
    if (toController.text.isEmpty) {
      showMessage("Please select a 'To' station", isError: true);
      return;
    }

    try {
      // We don't send Date field - it will use default value in database (e.g., CURRENT_DATE or NULL)
      await supabase.from('Trip').insert({
        "Trip_ID": int.parse(tripIdController.text),
        "Train_ID": selectedTrainId,
        "From": fromController.text,
        "To": toController.text,
        // "Date" is omitted - not sent to database
      });
      Navigator.pop(context);
      // Reset selections
      selectedTrainId = null;
      selectedFromStation = null;
      selectedToStation = null;
      await fetchTrips();
      await fetchTripStations();
      showMessage("Trip added successfully");
    } catch (e) {
      showMessage("Error: $e", isError: true);
    }
  }

  /// ===== Update Trip ===== ///
  Future updateTrip(int id) async {
    if (!formKey.currentState!.validate()) return;

    if (selectedTrainId == null) {
      showMessage("Please select a valid Train", isError: true);
      return;
    }
    if (fromController.text.isEmpty) {
      showMessage("Please select a 'From' station", isError: true);
      return;
    }
    if (toController.text.isEmpty) {
      showMessage("Please select a 'To' station", isError: true);
      return;
    }

    try {
      // We don't send Date field - it won't update the date in database
      await supabase.from('Trip').update({
        "Train_ID": selectedTrainId,
        "From": fromController.text,
        "To": toController.text,
        // "Date" is omitted - won't change existing date
      }).eq('Trip_ID', id);
      Navigator.pop(context);
      selectedTrainId = null;
      selectedFromStation = null;
      selectedToStation = null;
      await fetchTrips();
      await fetchTripStations();
      showMessage("Trip updated successfully");
    } catch (e) {
      showMessage("Error: $e", isError: true);
    }
  }

  /// ===== Delete Trip with Confirmation ===== ///
  Future deleteTrip(int id) async {
    bool confirm = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Trip"),
        content: const Text("Are you sure you want to delete this trip?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
    if (confirm) {
      try {
        await supabase.from('Trip').delete().eq('Trip_ID', id);
        await fetchTrips();
        await fetchTripStations();
        showMessage("Trip deleted successfully");
      } catch (e) {
        showMessage("Error: $e", isError: true);
      }
    }
  }

  /// ===== Input Decoration Style ===== ///
  InputDecoration boxStyle(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  /// ===== Add Dialog ===== ///
  void showAddDialog() {
    tripIdController.clear();
    trainIdController.clear();
    fromController.clear();
    toController.clear();
    // dateController not cleared or shown
    selectedTrainId = null;
    selectedFromStation = null;
    selectedToStation = null;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Trip"),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Trip ID
                TextFormField(
                  controller: tripIdController,
                  decoration: boxStyle("Trip ID"),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) => v == null || v.isEmpty ? "Enter Trip ID" : null,
                ),
                const SizedBox(height: 12),

                // Train Autocomplete
                Autocomplete<Map<String, dynamic>>(
                  optionsBuilder: (text) {
                    if (text.text.isEmpty) return trains;
                    return trains.where((train) =>
                    train['id'].toString().contains(text.text.toLowerCase()) ||
                        train['name'].toLowerCase().contains(text.text.toLowerCase()));
                  },
                  displayStringForOption: (train) => '${train['id']} - ${train['name']}',
                  onSelected: (Map<String, dynamic> selectedTrain) {
                    setState(() {
                      selectedTrainId = selectedTrain['id'];
                      trainIdController.text = '${selectedTrain['id']} - ${selectedTrain['name']}';
                    });
                  },
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    trainIdController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: "Train",
                        hintText: "Search by Train ID or Name",
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (selectedTrainId == null && (value == null || value.isEmpty)) {
                          return 'Please select a Train';
                        }
                        return null;
                      },
                    );
                  },
                ),
                const SizedBox(height: 12),

                // From Station Autocomplete
                Autocomplete<String>(
                  optionsBuilder: (text) {
                    if (text.text.isEmpty) return tripStations;
                    return tripStations.where((station) =>
                        station.toLowerCase().contains(text.text.toLowerCase()));
                  },
                  onSelected: (String selectedStation) {
                    setState(() {
                      selectedFromStation = selectedStation;
                      fromController.text = selectedStation;
                    });
                  },
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    fromController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: "From Station",
                        hintText: "Type or select station name",
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if ((selectedFromStation == null || selectedFromStation!.isEmpty) &&
                            (value == null || value.isEmpty)) {
                          return 'Please select a station';
                        }
                        return null;
                      },
                    );
                  },
                ),
                const SizedBox(height: 12),

                // To Station Autocomplete
                Autocomplete<String>(
                  optionsBuilder: (text) {
                    if (text.text.isEmpty) return tripStations;
                    return tripStations.where((station) =>
                        station.toLowerCase().contains(text.text.toLowerCase()));
                  },
                  onSelected: (String selectedStation) {
                    setState(() {
                      selectedToStation = selectedStation;
                      toController.text = selectedStation;
                    });
                  },
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    toController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: "To Station",
                        hintText: "Type or select station name",
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if ((selectedToStation == null || selectedToStation!.isEmpty) &&
                            (value == null || value.isEmpty)) {
                          return 'Please select a station';
                        }
                        return null;
                      },
                    );
                  },
                ),
                // Date field is completely removed from UI
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(onPressed: addTrip, child: const Text("Add")),
        ],
      ),
    );
  }

  /// ===== Edit Dialog ===== ///
  void showEditDialog(Trip trip) {
    // Find selected train from the list
    final selectedTrain = trains.firstWhere(
          (t) => t['id'] == trip.trainId,
      orElse: () => {'id': trip.trainId, 'name': trip.trainId.toString()},
    );

    selectedTrainId = selectedTrain['id'];
    selectedFromStation = trip.from;
    selectedToStation = trip.to;
    tripIdController.text = trip.tripId.toString();
    trainIdController.text = '${selectedTrain['id']} - ${selectedTrain['name']}';
    fromController.text = trip.from;
    toController.text = trip.to;
    // dateController not used

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Trip"),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Trip ID (read-only)
                TextFormField(
                  initialValue: trip.tripId.toString(),
                  enabled: false,
                  decoration: boxStyle("Trip ID"),
                ),
                const SizedBox(height: 12),

                // Train Autocomplete
                Autocomplete<Map<String, dynamic>>(
                  initialValue: TextEditingValue(text: trainIdController.text),
                  optionsBuilder: (text) {
                    if (text.text.isEmpty) return trains;
                    return trains.where((train) =>
                    train['id'].toString().contains(text.text.toLowerCase()) ||
                        train['name'].toLowerCase().contains(text.text.toLowerCase()));
                  },
                  displayStringForOption: (train) => '${train['id']} - ${train['name']}',
                  onSelected: (Map<String, dynamic> selectedTrain) {
                    setState(() {
                      selectedTrainId = selectedTrain['id'];
                      trainIdController.text = '${selectedTrain['id']} - ${selectedTrain['name']}';
                    });
                  },
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    trainIdController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: "Train",
                        hintText: "Search by Train ID or Name",
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (selectedTrainId == null && (value == null || value.isEmpty)) {
                          return 'Please select a Train';
                        }
                        return null;
                      },
                    );
                  },
                ),
                const SizedBox(height: 12),

                // From Station Autocomplete
                Autocomplete<String>(
                  initialValue: TextEditingValue(text: fromController.text),
                  optionsBuilder: (text) {
                    if (text.text.isEmpty) return tripStations;
                    return tripStations.where((station) =>
                        station.toLowerCase().contains(text.text.toLowerCase()));
                  },
                  onSelected: (String selectedStation) {
                    setState(() {
                      selectedFromStation = selectedStation;
                      fromController.text = selectedStation;
                    });
                  },
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    fromController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: "From Station",
                        hintText: "Type or select station name",
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if ((selectedFromStation == null || selectedFromStation!.isEmpty) &&
                            (value == null || value.isEmpty)) {
                          return 'Please select a station';
                        }
                        return null;
                      },
                    );
                  },
                ),
                const SizedBox(height: 12),

                // To Station Autocomplete
                Autocomplete<String>(
                  initialValue: TextEditingValue(text: toController.text),
                  optionsBuilder: (text) {
                    if (text.text.isEmpty) return tripStations;
                    return tripStations.where((station) =>
                        station.toLowerCase().contains(text.text.toLowerCase()));
                  },
                  onSelected: (String selectedStation) {
                    setState(() {
                      selectedToStation = selectedStation;
                      toController.text = selectedStation;
                    });
                  },
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    toController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: "To Station",
                        hintText: "Type or select station name",
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if ((selectedToStation == null || selectedToStation!.isEmpty) &&
                            (value == null || value.isEmpty)) {
                          return 'Please select a station';
                        }
                        return null;
                      },
                    );
                  },
                ),
                // Date field is completely removed from UI
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(onPressed: () => updateTrip(trip.tripId), child: const Text("Update")),
        ],
      ),
    );
  }

  /// ===== Shimmer Loading ===== ///
  Widget shimmerCell({double width = 80}) {
    return Container(
      width: width,
      height: 16,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4)),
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
              shimmerCell(width: 80),
              shimmerCell(width: 100),
              shimmerCell(width: 100),
              shimmerCell(width: 80),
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

  /// ===== No Results Widget ===== ///
  Widget buildNoResultsWidget(String searchQuery) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No Results Found',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.grey[700]),
          ),
          const SizedBox(height: 8),
          Text(
            'No trips match "$searchQuery"',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  /// ===== Empty Data Widget ===== ///
  Widget buildEmptyDataWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No Data Available',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Click the "Add Trip" button to add trips',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  /// ===== Gradient Header ===== ///
  Widget buildHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1976D2), Color(0xFF42A5F5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(25), bottomRight: Radius.circular(25)),
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.directions_train, color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 16),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Trip Management",
                        style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: showAddDialog,
                icon: const Icon(Icons.add),
                label: const Text("Add Trip"),
              )
            ],
          ),
        ),
      ),
    );
  }

  /// ===== Data Table ===== ///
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
                    DataColumn(label: Text("Trip ID")),
                    DataColumn(label: Text("Train ID")),
                    DataColumn(label: Text("From")),
                    DataColumn(label: Text("To")),
                    DataColumn(label: Text("Actions")), // No Date column
                  ],
                  rows: pageRows.map((trip) {
                    return DataRow(cells: [
                      DataCell(Text(trip.tripId.toString())),
                      DataCell(Text(trip.trainId.toString())),
                      DataCell(Text(trip.from)),
                      DataCell(Text(trip.to)),
                      DataCell(Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.orange),
                            onPressed: () => showEditDialog(trip),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => deleteTrip(trip.tripId),
                          ),
                        ],
                      )),
                    ]);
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
                "Page ${currentPage + 1} of ${(filteredTrips.length / rowsPerPage).ceil()}",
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

  /// ===== Main UI ===== ///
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
                  if (filteredTrips.isEmpty && isSearching)
                    Expanded(child: buildNoResultsWidget(filterController.text))
                  else if (filteredTrips.isNotEmpty)
                    buildDataTable()
                  else if (filteredTrips.isEmpty && !isSearching)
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