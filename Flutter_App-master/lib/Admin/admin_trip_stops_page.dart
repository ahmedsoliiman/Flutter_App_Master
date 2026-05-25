import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../Model/trip_stops_page.dart';
import '../Model/station_model.dart';
import '../Model/trip_model.dart';

class TripStopsPage extends StatefulWidget {
  const TripStopsPage({super.key});

  @override
  State<TripStopsPage> createState() => _TripStopsPageState();
}

class _TripStopsPageState extends State<TripStopsPage> {
  final supabase = Supabase.instance.client;

  List<TripStopModel> stops = [];
  List<TripStopModel> filteredStops = [];
  List<Station> stations = [];
  List<Trip> trips = [];

  bool loading = true;

  final stopIdController = TextEditingController();
  final stopOrderController = TextEditingController();
  final arrivalController = TextEditingController();
  final departureController = TextEditingController();
  int? selectedStationId;
  int? selectedTripId;
  final filterController = TextEditingController();

  int rowsPerPage = 10;
  int currentPage = 0;

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future fetchData() async {
    await fetchStations();
    await fetchTrips();
    await fetchStops();
  }

  Future fetchStations() async {
    final data = await supabase.from('Station').select();
    setState(() {
      stations = (data as List).map((e) => Station.fromJson(e)).toList();
    });
  }

  Future fetchTrips() async {
    final data = await supabase.from('Trip').select();
    setState(() {
      trips = (data as List).map((e) => Trip.fromJson(e)).toList();
    });
  }

  Future fetchStops() async {
    final data = await supabase.from('Trip_Stops').select().limit(100);
    setState(() {
      stops = (data as List).map((e) => TripStopModel.fromJson(e)).toList();
      filteredStops = stops;
      loading = false;
    });
  }

  void applyFilters() {
    final q = filterController.text.toLowerCase();
    setState(() {
      filteredStops = stops.where((stop) {
        return stop.stopId.toString().contains(q) ||
            stop.tripId.toString().contains(q) ||
            stop.stationId.toString().contains(q);
      }).toList();
      currentPage = 0;
    });
  }

  List<TripStopModel> getCurrentPageRows() {
    int start = currentPage * rowsPerPage;
    int end = start + rowsPerPage;
    if (end > filteredStops.length) end = filteredStops.length;
    return filteredStops.sublist(start, end);
  }

  void nextPage() {
    if ((currentPage + 1) * rowsPerPage < filteredStops.length) setState(() => currentPage++);
  }

  void previousPage() {
    if (currentPage > 0) setState(() => currentPage--);
  }

  Future addStop() async {
    await supabase.from('Trip_Stops').insert({
      "Stop_ID": int.parse(stopIdController.text),
      "Stop_Order": int.parse(stopOrderController.text),
      "Trip_ID": selectedTripId,
      "StationID": selectedStationId,
      "Arrival_Time": arrivalController.text,
      "Departure_Time": departureController.text,
    });
    clearControllers();
    Navigator.pop(context);
    fetchStops();
  }

  Future updateStop(int id) async {
    await supabase.from('Trip_Stops').update({
      "Stop_Order": int.parse(stopOrderController.text),
      "Trip_ID": selectedTripId,
      "StationID": selectedStationId,
      "Arrival_Time": arrivalController.text,
      "Departure_Time": departureController.text,
    }).eq('Stop_ID', id);
    Navigator.pop(context);
    fetchStops();
  }

  Future deleteStop(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Delete"),
        content: const Text("Are you sure you want to delete this stop?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text("Delete")),
        ],
      ),
    );
    if (confirmed ?? false) {
      await supabase.from('Trip_Stops').delete().eq('Stop_ID', id);
      fetchStops();
    }
  }

  void clearControllers() {
    stopIdController.clear();
    stopOrderController.clear();
    arrivalController.clear();
    departureController.clear();
    selectedStationId = null;
    selectedTripId = null;
  }

  Future pickTime(TextEditingController controller) async {
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (time != null) {
      controller.text = time.format(context);
    }
  }

  void showAddDialog() {
    clearControllers();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Trip Stop"),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: stopIdController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Stop ID"),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: stopOrderController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Stop Order"),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: selectedTripId,
                  hint: const Text("Select Trip"),
                  items: trips.map((trip) {
                    return DropdownMenuItem<int>(
                      value: trip.tripId,
                      child: Text("Trip ${trip.tripId}"),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => selectedTripId = value),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: selectedStationId,
                  hint: const Text("Select Station"),
                  items: stations.map((station) {
                    return DropdownMenuItem<int>(
                      value: station.stationId,
                      child: Text(station.stationName),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => selectedStationId = value),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: arrivalController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: "Arrival Time",
                    suffixIcon: Icon(Icons.access_time),
                  ),
                  onTap: () => pickTime(arrivalController),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: departureController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: "Departure Time",
                    suffixIcon: Icon(Icons.access_time),
                  ),
                  onTap: () => pickTime(departureController),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(onPressed: addStop, child: const Text("Add")),
        ],
      ),
    );
  }

  void showEditDialog(TripStopModel stop) {
    stopIdController.text = stop.stopId.toString();
    stopOrderController.text = stop.stopOrder.toString();
    arrivalController.text = stop.arrivalTime;
    departureController.text = stop.departureTime;
    selectedStationId = stop.stationId;
    selectedTripId = stop.tripId;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Trip Stop"),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: stopIdController, enabled: false, decoration: const InputDecoration(labelText: "Stop ID")),
                const SizedBox(height: 10),
                TextField(controller: stopOrderController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Stop Order")),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: selectedTripId,
                  hint: const Text("Select Trip"),
                  items: trips.map((trip) {
                    return DropdownMenuItem<int>(
                      value: trip.tripId,
                      child: Text("Trip ${trip.tripId}"),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => selectedTripId = value),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: selectedStationId,
                  hint: const Text("Select Station"),
                  items: stations.map((station) {
                    return DropdownMenuItem<int>(
                      value: station.stationId,
                      child: Text(station.stationName),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => selectedStationId = value),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: arrivalController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: "Arrival Time",
                    suffixIcon: Icon(Icons.access_time),
                  ),
                  onTap: () => pickTime(arrivalController),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: departureController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: "Departure Time",
                    suffixIcon: Icon(Icons.access_time),
                  ),
                  onTap: () => pickTime(departureController),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(onPressed: () => updateStop(stop.stopId), child: const Text("Update")),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());

    final pageRows = getCurrentPageRows();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: showAddDialog,
        child: const Icon(Icons.add),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text("Trip Stop Management", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(
              controller: filterController,
              decoration: const InputDecoration(labelText: "Search / Filter", prefixIcon: Icon(Icons.search), border: OutlineInputBorder()),
              onChanged: (value) => applyFilters(),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text("Stop ID")),
                      DataColumn(label: Text("Stop Order")),
                      DataColumn(label: Text("Trip ID")),
                      DataColumn(label: Text("Station ID")),
                      DataColumn(label: Text("Arrival Time")),
                      DataColumn(label: Text("Departure Time")),
                      DataColumn(label: Text("Actions")),
                    ],
                    rows: pageRows.map((stop) {
                      return DataRow(cells: [
                        DataCell(Text(stop.stopId.toString())),
                        DataCell(Text(stop.stopOrder.toString())),
                        DataCell(Text(stop.tripId.toString())),
                        DataCell(Text(stop.stationId.toString())),
                        DataCell(Text(stop.arrivalTime)),
                        DataCell(Text(stop.departureTime)),
                        DataCell(Row(
                          children: [
                            IconButton(icon: const Icon(Icons.edit, color: Colors.orange), onPressed: () => showEditDialog(stop)),
                            IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteStop(stop.stopId)),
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
                IconButton(onPressed: previousPage, icon: const Icon(Icons.remove_circle, color: Colors.red, size: 32)),
                const SizedBox(width: 20),
                Text("Page ${currentPage + 1} of ${(filteredStops.length / rowsPerPage).ceil()}", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                const SizedBox(width: 20),
                IconButton(onPressed: nextPage, icon: const Icon(Icons.add_circle, color: Colors.green, size: 32)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}