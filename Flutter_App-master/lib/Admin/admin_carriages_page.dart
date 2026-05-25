import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shimmer/shimmer.dart';

class CarriageType {
  final int typeID;
  final int seatPrice;
  final int numberOfSeats;

  CarriageType({
    required this.typeID,
    required this.seatPrice,
    required this.numberOfSeats,
  });

  factory CarriageType.fromJson(Map<String, dynamic> json) {
    return CarriageType(
      typeID: json['TypeID'],
      seatPrice: json['Seat_Price'],
      numberOfSeats: json['NumberOfSeats'],
    );
  }
}

class CarriagesPage extends StatefulWidget {
  const CarriagesPage({super.key});

  @override
  State<CarriagesPage> createState() => _CarriagesPageState();
}

class _CarriagesPageState extends State<CarriagesPage> {
  final supabase = Supabase.instance.client;
  List<CarriageType> types = [];
  List<CarriageType> filteredTypes = [];
  bool loading = true;

  final formKey = GlobalKey<FormState>();
  final seatPriceController = TextEditingController();
  final seatsController = TextEditingController();
  final filterController = TextEditingController();
  final typeIdController = TextEditingController();

  int rowsPerPage = 10;
  int currentPage = 0;

  @override
  void initState() {
    super.initState();
    fetchTypes();
  }

  @override
  void dispose() {
    seatPriceController.dispose();
    seatsController.dispose();
    filterController.dispose();
    typeIdController.dispose();
    super.dispose();
  }

  /// ====== Fetch Types ====== ///
  Future fetchTypes() async {
    try {
      final data = await supabase
          .from('Carriage Type')
          .select()
          .order('TypeID', ascending: true);
      types = (data as List)
          .map((e) => CarriageType.fromJson(e))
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
      filteredTypes = types.where((t) {
        return t.typeID.toString().contains(q) ||
            t.seatPrice.toString().contains(q) ||
            t.numberOfSeats.toString().contains(q);
      }).toList();
      currentPage = 0;
    });
  }

  /// ====== Get Current Page Rows ====== ///
  List<CarriageType> getCurrentPageRows() {
    int start = currentPage * rowsPerPage;
    int end = start + rowsPerPage;
    if (end > filteredTypes.length) {
      end = filteredTypes.length;
    }
    return filteredTypes.sublist(start, end);
  }

  /// ====== Go To Next Page ====== ///
  void nextPage() {
    if ((currentPage + 1) * rowsPerPage < filteredTypes.length) {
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

  /// ====== Add Button ====== ///
  Future addType() async {
    if (!formKey.currentState!.validate()) return;
    try {
      await supabase.from('Carriage Type').insert({
        "TypeID": int.parse(typeIdController.text),
        "Seat_Price": int.parse(seatPriceController.text),
        "NumberOfSeats": int.parse(seatsController.text),
      });

      Navigator.pop(context);
      await fetchTypes();
      showMessage("Carriage type added successfully");
    } catch (e) {
      showMessage("Error: $e", isError: true);
    }
  }

  /// ====== Edit Button ====== ///
  Future updateType(int id) async {
    if (!formKey.currentState!.validate()) return;
    try {
      await supabase.from('Carriage Type').update({
        "Seat_Price": int.parse(seatPriceController.text),
        "NumberOfSeats": int.parse(seatsController.text),
      }).eq('TypeID', id);

      Navigator.pop(context);
      await fetchTypes();
      showMessage("Carriage type updated successfully");
    } catch (e) {
      showMessage("Error: $e", isError: true);
    }
  }

  /// ====== Delete Button ====== ///
  Future deleteType(int id) async {
    bool confirm = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Carriage Type"),
        content: const Text("Are you sure you want to delete this carriage type?"),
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
        await supabase.from('Carriage Type').delete().eq('TypeID', id);
        await fetchTypes();
        showMessage("Carriage type deleted successfully");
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
            'No carriage types match "$searchQuery"',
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
            'Click the "Add Type" button to add carriage types',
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
                      Icons.train,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        "Carriage Type",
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
                label: const Text("Add Type"),
              )
            ],
          ),
        ),
      ),
    );
  }

  /// ====== Add Dialog ====== ///
  void showAddDialog() {
    typeIdController.clear();
    seatPriceController.clear();
    seatsController.clear();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Carriage Type"),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: typeIdController,
                decoration: boxStyle("Type ID"),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly
                ],
                validator: (v) =>
                v == null || v.isEmpty ? "Enter Type ID" : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: seatPriceController,
                decoration: boxStyle("Seat Price"),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly
                ],
                validator: (v) =>
                v == null || v.isEmpty ? "Enter Seat Price" : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: seatsController,
                decoration: boxStyle("Number Of Seats"),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly
                ],
                validator: (v) =>
                v == null || v.isEmpty ? "Enter Seats Number" : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: addType,
            child: const Text("Add"),
          )
        ],
      ),
    );
  }

  /// ====== Edit Dialog ====== ///
  void showEditDialog(CarriageType type) {
    seatPriceController.text = type.seatPrice.toString();
    seatsController.text = type.numberOfSeats.toString();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Carriage Type"),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: type.typeID.toString(),
                enabled: false,
                decoration: boxStyle("Type ID"),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: seatPriceController,
                decoration: boxStyle("Seat Price"),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly
                ],
                validator: (v) =>
                v == null || v.isEmpty ? "Enter Seat Price" : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: seatsController,
                decoration: boxStyle("Number Of Seats"),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly
                ],
                validator: (v) =>
                v == null || v.isEmpty ? "Enter Seats Number" : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => updateType(type.typeID),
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
                    DataColumn(label: Text("Type ID")),
                    DataColumn(label: Text("Seat Price")),
                    DataColumn(label: Text("Number Of Seats")),
                    DataColumn(label: Text("Actions")),
                  ],
                  rows: pageRows.map((type) {
                    return DataRow(
                      cells: [
                        DataCell(Text(type.typeID.toString())),
                        DataCell(Text(type.seatPrice.toString())),
                        DataCell(Text(type.numberOfSeats.toString())),
                        DataCell(Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.orange),
                              onPressed: () => showEditDialog(type),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => deleteType(type.typeID),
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
                "Page ${currentPage + 1} of ${(filteredTypes.length / rowsPerPage).ceil()}",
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
                  if (filteredTypes.isEmpty && isSearching)
                    Expanded(child: buildNoResultsWidget(filterController.text))
                  else if (filteredTypes.isNotEmpty)
                    buildDataTable()
                  else if (filteredTypes.isEmpty && !isSearching)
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