import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../Model/train_model.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:shimmer/shimmer.dart';

class TrainsPage extends StatefulWidget {
  const TrainsPage({super.key});

  @override
  State<TrainsPage> createState() => _TrainsPageState();
}

class _TrainsPageState extends State<TrainsPage>
    with SingleTickerProviderStateMixin {
  final supabase = Supabase.instance.client;

  List<Train> trains = [];
  List<Train> filteredTrains = [];
  List<int> trainIds = [];
  bool loading = true;

  late AnimationController controller;
  late Animation<double> animation;

  final idController = TextEditingController();
  final nameController = TextEditingController();
  final typeController = TextEditingController();
  final statusController = TextEditingController();
  final filterController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  final _editFormKey = GlobalKey<FormState>();

  int? selectedTrainId;
  String? selectedStatus;

  int rowsPerPage = 10;
  int currentPage = 0;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    animation = CurvedAnimation(
      parent: controller,
      curve: Curves.easeIn,
    );
    fetchTrains();
    fetchTrainIds();
  }

  @override
  void dispose() {
    controller.dispose();
    idController.dispose();
    nameController.dispose();
    typeController.dispose();
    statusController.dispose();
    filterController.dispose();
    super.dispose();
  }

  Future fetchTrains() async {
    try {
      final data = await supabase.from('Train').select();
      setState(() {
        trains = (data as List).map((e) => Train.fromJson(e)).toList();
        applyFilters();
        loading = false;
      });
      controller.forward();
    } catch (e) {
      print("FETCH ERROR: $e");
      setState(() {
        loading = false;
      });
    }
  }

  Future fetchTrainIds() async {
    final data = await supabase.from('Train').select('Train_ID');
    setState(() {
      trainIds = (data as List).map((e) => e['Train_ID'] as int).toList();
    });
  }

  /// Filters ///
  void applyFilters() {
    final q = filterController.text.toLowerCase();
    setState(() {
      filteredTrains = trains.where((train) {
        return train.trainName.toLowerCase().contains(q) ||
            train.trainType.toLowerCase().contains(q) ||
            train.status.toLowerCase().contains(q) ||
            train.trainId.toString().contains(q);
      }).toList();
      currentPage = 0;
    });
  }

  /// ====== Get Current Page Rows ====== ///
  List<Train> getCurrentPageRows() {
    int start = currentPage * rowsPerPage;
    int end = start + rowsPerPage;
    if (end > filteredTrains.length) end = filteredTrains.length;
    return filteredTrains.sublist(start, end);
  }

  /// ====== Go To Next Page ====== ///
  void nextPage() {
    if ((currentPage + 1) * rowsPerPage < filteredTrains.length) {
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
  Future addTrain() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await supabase.from('Train').insert({
        "Train_ID": int.parse(idController.text),
        "Train_Name": nameController.text,
        "Train_Type": typeController.text,
        "Status": statusController.text,
      });

      Navigator.pop(context);
      await fetchTrains();
      showMessage("Train added successfully");
    } catch (e) {
      showMessage("Error: $e", isError: true);
    }
  }

  /// ====== Edit Button ====== ///
  Future updateTrain(int id) async {
    if (!_editFormKey.currentState!.validate()) return;
    try {
      await supabase.from('Train').update({
        "Train_Name": nameController.text,
        "Train_Type": typeController.text,
        "Status": statusController.text,
      }).eq('Train_ID', id);

      Navigator.pop(context);
      await fetchTrains();
      showMessage("Train updated successfully");
    } catch (e) {
      showMessage("Error: $e", isError: true);
    }
  }

  /// ====== Delete Button ====== ///
  Future deleteTrain(int id) async {
    try {
      await supabase.from('Train').delete().eq('Train_ID', id);
      await fetchTrains();
      showMessage("Train deleted successfully");
    } catch (e) {
      showMessage("Error: $e", isError: true);
    }
  }

  /// ====== Confirm Message ====== ///
  void confirmDelete(int trainId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Train"),
        content: const Text("Are you sure you want to delete this train?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              deleteTrain(trainId);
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
            'No trains match "$searchQuery"',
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
            'Click the "Add Train" button to add trains',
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
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Train",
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
                label: const Text("Add Train"),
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
      child: FadeTransition(
        opacity: animation,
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
                      DataColumn(label: Text("Type")),
                      DataColumn(label: Text("Status")),
                      DataColumn(label: Text("Actions")),
                    ],
                    rows: pageRows.map((train) {
                      return DataRow(cells: [
                        DataCell(Text(train.trainId.toString())),
                        DataCell(Text(train.trainName)),
                        DataCell(Text(train.trainType)),
                        DataCell(Text(train.status)),
                        DataCell(Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.orange),
                              onPressed: () => showEditDialog(train),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => confirmDelete(train.trainId),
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
                  "Page ${currentPage + 1} of ${(filteredTrains.length / rowsPerPage).ceil()}",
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
      ),
    );
  }

  /// ====== Add Dialog ====== ///
  void showAddDialog() {
    idController.clear();
    nameController.clear();
    typeController.clear();
    statusController.clear();
    selectedTrainId = null;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Add Train"),
          content: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  /// Train ID (Digits ONLY)
                  TextFormField(
                    controller: idController,
                    decoration: const InputDecoration(
                      labelText: "Train ID",
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly
                    ],
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return "Train ID is required";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Autocomplete<String>(
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      if (textEditingValue.text.isEmpty) {
                        return trains.map((e) => e.trainName);
                      }
                      return trains
                          .map((e) => e.trainName)
                          .where((name) => name
                          .toLowerCase()
                          .contains(textEditingValue.text.toLowerCase()));
                    },
                    onSelected: (value) {
                      nameController.text = value;
                    },
                    fieldViewBuilder: (context, controller, focusNode, onSubmit) {
                      nameController.text = controller.text;
                      return TextFormField(
                        controller: controller,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          labelText: "Train Name",
                          border: OutlineInputBorder(),
                        ),
                        validator: (_) =>
                        nameController.text.isEmpty ? "Train Name required" : null,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Autocomplete<String>(
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      final types = trains.map((e) => e.trainType).toSet().toList();
                      if (textEditingValue.text.isEmpty) {
                        return types;
                      }
                      return types.where((type) =>
                          type.toLowerCase().contains(
                            textEditingValue.text.toLowerCase(),
                          ));
                    },
                    onSelected: (value) {
                      typeController.text = value;
                    },
                    fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                      typeController.text = controller.text;
                      return TextFormField(
                        controller: controller,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          labelText: "Train Type",
                          border: OutlineInputBorder(),
                        ),
                        validator: (_) =>
                        typeController.text.isEmpty ? "Train Type required" : null,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownSearch<String>(
                    items: const [
                      "Active",
                      "Cancelled",
                      "Delayed"
                    ],
                    popupProps: const PopupProps.menu(showSearchBox: true),
                    onChanged: (v) => statusController.text = v ?? "",
                    dropdownBuilder: (context, _) => TextField(
                      controller: statusController,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: "Enter Status",
                      ),
                    ),
                    validator: (_) =>
                    statusController.text.isEmpty ? "Status required" : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () {
                if (_formKey.currentState!.validate()) addTrain();
              },
              child: const Text("Add"),
            ),
          ],
        );
      },
    );
  }

  /// ====== Edit Dialog ====== ///
  void showEditDialog(Train train) {
    nameController.text = train.trainName;
    typeController.text = train.trainType;
    statusController.text = train.status;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Edit Train"),
          content: Form(
            key: _editFormKey,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  TextFormField(
                    initialValue: train.trainId.toString(),
                    enabled: false,
                    decoration: const InputDecoration(
                      labelText: "Train ID",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Autocomplete<String>(
                    initialValue: TextEditingValue(text: nameController.text),
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      final names = trains.map((e) => e.trainName).toSet().toList();
                      if (textEditingValue.text.isEmpty) {
                        return names;
                      }
                      return names.where((name) =>
                          name.toLowerCase().contains(textEditingValue.text.toLowerCase()));
                    },
                    onSelected: (value) {
                      nameController.text = value;
                    },
                    fieldViewBuilder: (context, textController, focusNode, onFieldSubmitted) {
                      textController.text = nameController.text;
                      return TextFormField(
                        controller: textController,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          labelText: "Train Name",
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) =>
                        v == null || v.isEmpty ? "Train Name required" : null,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Autocomplete<String>(
                    initialValue: TextEditingValue(text: typeController.text),
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      final types = trains.map((e) => e.trainType).toSet().toList();
                      if (textEditingValue.text.isEmpty) {
                        return types;
                      }
                      return types.where((type) =>
                          type.toLowerCase().contains(textEditingValue.text.toLowerCase()));
                    },
                    onSelected: (value) {
                      typeController.text = value;
                    },
                    fieldViewBuilder: (context, textController, focusNode, onFieldSubmitted) {
                      textController.text = typeController.text;
                      return TextFormField(
                        controller: textController,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          labelText: "Train Type",
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) =>
                        v == null || v.isEmpty ? "Train Type required" : null,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Autocomplete<String>(
                    initialValue: TextEditingValue(text: statusController.text),
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      const statuses = ["Active", "Cancelled", "Delayed"];
                      if (textEditingValue.text.isEmpty) {
                        return statuses;
                      }
                      return statuses.where((s) =>
                          s.toLowerCase().contains(textEditingValue.text.toLowerCase()));
                    },
                    onSelected: (value) {
                      statusController.text = value;
                    },
                    fieldViewBuilder: (context, textController, focusNode, onFieldSubmitted) {
                      textController.text = statusController.text;
                      return TextFormField(
                        controller: textController,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          labelText: "Status",
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) =>
                        v == null || v.isEmpty ? "Status required" : null,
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
                child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () {
                if (_editFormKey.currentState!.validate()) {
                  updateTrain(train.trainId);
                }
              },
              child: const Text("Update"),
            ),
          ],
        );
      },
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
                  if (filteredTrains.isEmpty && isSearching)
                    Expanded(child: buildNoResultsWidget(filterController.text))
                  else if (filteredTrains.isNotEmpty)
                    buildDataTable()
                  else if (filteredTrains.isEmpty && !isSearching)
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