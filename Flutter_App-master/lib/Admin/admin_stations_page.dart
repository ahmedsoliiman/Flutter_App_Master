import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shimmer/shimmer.dart';
import '../Model/station_model.dart';

class StationsPage extends StatefulWidget {
  const StationsPage({super.key});

  @override
  State<StationsPage> createState() => _StationsPageState();
}

class _StationsPageState extends State<StationsPage> {
  final supabase = Supabase.instance.client;

  List<Station> stations = [];
  List<Station> filteredStations = [];
  bool loading = true;

  final stationIdController = TextEditingController();
  final stationNameController = TextEditingController();
  final abbreviationController = TextEditingController();
  final cityController = TextEditingController();
  final filterController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  int rowsPerPage = 10;
  int currentPage = 0;

  @override
  void initState() {
    super.initState();
    fetchStations();
  }

  @override
  void dispose() {
    stationIdController.dispose();
    stationNameController.dispose();
    abbreviationController.dispose();
    cityController.dispose();
    filterController.dispose();
    super.dispose();
  }

  /// ====== Fetch Stations ====== ///
  Future fetchStations() async {
    try {
      final data = await supabase.from('Station').select();
      setState(() {
        stations = (data as List).map((e) => Station.fromJson(e)).toList();
        applyFilters();
        loading = false;
      });
    } catch (e) {
      print("FETCH ERROR: $e");
      setState(() {
        loading = false;
      });
    }
  }

  /// ====== Filters ====== ///
  void applyFilters() {
    final q = filterController.text.toLowerCase();
    setState(() {
      filteredStations = stations.where((station) {
        return station.stationName.toLowerCase().contains(q) ||
            station.abbreviation.toLowerCase().contains(q) ||
            station.city.toLowerCase().contains(q) ||
            station.stationId.toString().contains(q);
      }).toList();
      currentPage = 0;
    });
  }

  /// ====== Get Current Page Rows ====== ///
  List<Station> getCurrentPageRows() {
    int start = currentPage * rowsPerPage;
    int end = start + rowsPerPage;
    if (end > filteredStations.length) end = filteredStations.length;
    return filteredStations.sublist(start, end);
  }

  /// ====== Go To Next Page ====== ///
  void nextPage() {
    if ((currentPage + 1) * rowsPerPage < filteredStations.length) {
      setState(() => currentPage++);
    }
  }

  /// ====== Go To Previous Page ====== ///
  void previousPage() {
    if (currentPage > 0) {
      setState(() => currentPage--);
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

  /// ====== Add Button ====== ///
  Future addStation() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await supabase.from('Station').insert({
        "StationID": int.parse(stationIdController.text),
        "StationName": stationNameController.text,
        "Abbreviation": abbreviationController.text,
        "city": cityController.text,
      });

      Navigator.pop(context);
      await fetchStations();
      showMessage("Station added successfully");
    } catch (e) {
      showMessage("Error: $e", isError: true);
    }
  }

  /// ====== Edit Button ====== ///
  Future updateStation(int id) async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await supabase.from('Station').update({
        "StationName": stationNameController.text,
        "Abbreviation": abbreviationController.text,
        "city": cityController.text,
      }).eq('StationID', id);

      Navigator.pop(context);
      await fetchStations();
      showMessage("Station updated successfully");
    } catch (e) {
      showMessage("Error: $e", isError: true);
    }
  }

  /// ====== Delete Button ====== ///
  Future deleteStation(int id) async {
    try {
      await supabase.from('Station').delete().eq('StationID', id);
      await fetchStations();
      showMessage("Station deleted successfully");
    } catch (e) {
      showMessage("Error: $e", isError: true);
    }
  }

  /// ====== Confirm Message ====== ///
  void confirmDelete(int stationId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Station"),
        content: const Text("Are you sure you want to delete this station?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              deleteStation(stationId);
            },
            child: const Text("Delete"),
          ),
        ],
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
              shimmerCell(width: 100),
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
            'No stations match "$searchQuery"',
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
            'Click the "Add Station" button to add stations',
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
                      Icons.location_city,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        "Station",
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
                label: const Text("Add Station"),
              )
            ],
          ),
        ),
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
                    DataColumn(label: Text("ID")),
                    DataColumn(label: Text("Name")),
                    DataColumn(label: Text("Abbreviation")),
                    DataColumn(label: Text("City")),
                    DataColumn(label: Text("Actions")),
                  ],
                  rows: pageRows.map((s) {
                    return DataRow(cells: [
                      DataCell(Text(s.stationId.toString())),
                      DataCell(Text(s.stationName)),
                      DataCell(Text(s.abbreviation)),
                      DataCell(Text(s.city)),
                      DataCell(Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.orange),
                            onPressed: () => showEditDialog(s),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => confirmDelete(s.stationId),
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
                "Page ${currentPage + 1} of ${(filteredStations.length / rowsPerPage).ceil()}",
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

  /// ====== Add Dialog ====== ///
  void showAddDialog() {
    stationIdController.clear();
    stationNameController.clear();
    abbreviationController.clear();
    cityController.clear();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Station"),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                /// Station ID (Digits ONLY)
                TextFormField(
                  controller: stationIdController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: "Station ID",
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                  v == null || v.isEmpty ? "Station ID required" : null,
                ),
                const SizedBox(height: 12),
                /// Station Name (Autocomplete)
                Autocomplete<String>(
                  optionsBuilder: (text) {
                    if (text.text.isEmpty) {
                      return stations.map((e) => e.stationName);
                    }
                    return stations
                        .map((e) => e.stationName)
                        .where((e) =>
                        e.toLowerCase().contains(text.text.toLowerCase()));
                  },
                  onSelected: (value) {
                    stationNameController.text = value;
                  },
                  fieldViewBuilder: (context, controller, focusNode, _) {
                    stationNameController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: "Station Name",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                      v == null || v.isEmpty ? "Station Name required" : null,
                    );
                  },
                ),
                const SizedBox(height: 12),
                /// Abbreviation (Autocomplete)
                Autocomplete<String>(
                  optionsBuilder: (text) {
                    final list = stations.map((e) => e.abbreviation).toSet().toList();
                    if (text.text.isEmpty) return list;
                    return list.where((e) =>
                        e.toLowerCase().contains(text.text.toLowerCase()));
                  },
                  onSelected: (value) {
                    abbreviationController.text = value;
                  },
                  fieldViewBuilder: (context, controller, focusNode, _) {
                    abbreviationController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z]'))],
                      decoration: const InputDecoration(
                        labelText: "Abbreviation",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                      v == null || v.isEmpty ? "Abbreviation required" : null,
                    );
                  },
                ),
                const SizedBox(height: 12),
                /// City (Autocomplete)
                Autocomplete<String>(
                  optionsBuilder: (text) {
                    final list = stations.map((e) => e.city).toSet().toList();
                    if (text.text.isEmpty) return list;
                    return list.where((e) =>
                        e.toLowerCase().contains(text.text.toLowerCase()));
                  },
                  onSelected: (value) {
                    cityController.text = value;
                  },
                  fieldViewBuilder: (context, controller, focusNode, _) {
                    cityController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z]'))],
                      decoration: const InputDecoration(
                        labelText: "City",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                      v == null || v.isEmpty ? "City required" : null,
                    );
                  },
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
            onPressed: () {
              if (_formKey.currentState!.validate()) {
                addStation();
              }
            },
            child: const Text("Add"),
          ),
        ],
      ),
    );
  }

  /// ====== Edit Dialog ====== ///
  void showEditDialog(Station station) {
    stationIdController.text = station.stationId.toString();
    stationNameController.text = station.stationName;
    abbreviationController.text = station.abbreviation;
    cityController.text = station.city;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Station"),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                /// Station ID (disabled)
                TextFormField(
                  controller: stationIdController,
                  enabled: false,
                  decoration: const InputDecoration(
                    labelText: "Station ID",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                /// Station Name (Autocomplete)
                Autocomplete<String>(
                  initialValue: TextEditingValue(text: station.stationName),
                  optionsBuilder: (text) {
                    if (text.text.isEmpty) {
                      return stations.map((e) => e.stationName);
                    }
                    return stations
                        .map((e) => e.stationName)
                        .where((e) =>
                        e.toLowerCase().contains(text.text.toLowerCase()));
                  },
                  onSelected: (value) {
                    stationNameController.text = value;
                  },
                  fieldViewBuilder: (context, controller, focusNode, _) {
                    stationNameController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: "Station Name",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                      v == null || v.isEmpty ? "Station Name required" : null,
                    );
                  },
                ),
                const SizedBox(height: 12),
                /// Abbreviation (Autocomplete)
                Autocomplete<String>(
                  initialValue: TextEditingValue(text: station.abbreviation),
                  optionsBuilder: (text) {
                    final list = stations.map((e) => e.abbreviation).toSet().toList();
                    if (text.text.isEmpty) return list;
                    return list.where((e) =>
                        e.toLowerCase().contains(text.text.toLowerCase()));
                  },
                  onSelected: (value) {
                    abbreviationController.text = value;
                  },
                  fieldViewBuilder: (context, controller, focusNode, _) {
                    abbreviationController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z]'))],
                      decoration: const InputDecoration(
                        labelText: "Abbreviation",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                      v == null || v.isEmpty ? "Abbreviation required" : null,
                    );
                  },
                ),
                const SizedBox(height: 12),
                /// City (Autocomplete)
                Autocomplete<String>(
                  initialValue: TextEditingValue(text: station.city),
                  optionsBuilder: (text) {
                    final list = stations.map((e) => e.city).toSet().toList();
                    if (text.text.isEmpty) return list;
                    return list.where((e) =>
                        e.toLowerCase().contains(text.text.toLowerCase()));
                  },
                  onSelected: (value) {
                    cityController.text = value;
                  },
                  fieldViewBuilder: (context, controller, focusNode, _) {
                    cityController.text = controller.text;
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z]'))],
                      decoration: const InputDecoration(
                        labelText: "City",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                      v == null || v.isEmpty ? "City required" : null,
                    );
                  },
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
            onPressed: () {
              if (_formKey.currentState!.validate()) {
                updateStation(station.stationId);
              }
            },
            child: const Text("Update"),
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
                  const SizedBox(height: 10),
                  TextField(
                    controller: filterController,
                    decoration: const InputDecoration(
                      labelText: "Search / Filter",
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) => applyFilters(),
                  ),
                  const SizedBox(height: 20),

                  /// ====== Conditional Rendering ====== ///
                  if (filteredStations.isEmpty && isSearching)
                    Expanded(child: buildNoResultsWidget(filterController.text))
                  else if (filteredStations.isNotEmpty)
                    buildDataTable()
                  else if (filteredStations.isEmpty && !isSearching)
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