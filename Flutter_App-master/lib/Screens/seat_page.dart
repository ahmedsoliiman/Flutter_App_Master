import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'payment_page.dart';

class SeatPage extends StatefulWidget {
  final String trainName;
  final String from;
  final String to;
  final String date;
  final String departureTime;
  final String arrivalTime;
  final String trainId;
  final String tripId;
  final int stationsCount;
  final int passengerId;
  final String passengerName;
  final String passengerEmail;

  const SeatPage({
    super.key,
    required this.trainName,
    required this.from,
    required this.to,
    required this.date,
    required this.departureTime,
    required this.arrivalTime,
    required this.trainId,
    required this.tripId,
    required this.stationsCount,
    required this.passengerId,
    required this.passengerName,
    required this.passengerEmail,
  });

  @override
  State<SeatPage> createState() => _SeatPageState();
}

class _SeatPageState extends State<SeatPage> with SingleTickerProviderStateMixin {
  final supabase = Supabase.instance.client;

  bool isLoading = true;
  Map<String, List<int>> classCarriages = {};
  Map<String, String> classPrices = {};
  Map<String, int> numberOfSeats = {};
  Map<String, TextEditingController> seatControllers = {};

  String? selectedClassFilter;
  String? selectedPriceFilter;
  Set<String> expandedClasses = {};

  late AnimationController _animationController;
  final ScrollController _scrollController = ScrollController();

  final List<String> classFilterOptions = [
    'All', 'AC', 'sleeper', 'economy', 'first class', 'Second class'
  ];

  final List<String> priceFilterOptions = [
    'All', '< 100 EGP', '100 - 250 EGP', '> 250 EGP'
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    fetchCarriagesWithPrice();
  }

  Future<void> fetchCarriagesWithPrice() async {
    setState(() => isLoading = true);

    final carriageData = await supabase
        .from('Carriage')
        .select('CarriageID, Class_Type, TypeID, Available_Seats')
        .eq('Train_ID', int.parse(widget.trainId))
        .order('CarriageID');

    Map<String, List<int>> grouped = {};
    Map<String, int> seatsByClass = {};
    Set<int> typeIds = {};
    Map<int, String> typeIdToClass = {};

    for (var row in carriageData) {
      final className = row['Class_Type'];
      final carriageId = row['CarriageID'] as int;
      final typeId = row['TypeID'] as int;
      final availableSeats = ((row['Available_Seats'] ?? 0) as num).toInt();

      grouped.putIfAbsent(className, () => []);
      grouped[className]!.add(carriageId);
      seatsByClass[className] = (seatsByClass[className] ?? 0) + availableSeats;

      typeIds.add(typeId);
      typeIdToClass[typeId] = className;
    }

    final typeData = await supabase
        .from('Carriage Type')
        .select('TypeID, Seat_Price');

    Map<String, String> pricesByClass = {};

    for (var row in typeData) {
      final typeId = row['TypeID'] as int;
      if (!typeIds.contains(typeId)) continue;

      final price = ((row['Seat_Price'] ?? 0) as num).toInt();
      final className = typeIdToClass[typeId];

      if (className != null && !pricesByClass.containsKey(className)) {
        pricesByClass[className] = price.toString();
      }
    }

    for (var className in grouped.keys) {
      seatControllers[className] = TextEditingController(text: "0");
    }

    setState(() {
      classCarriages = grouped;
      classPrices = pricesByClass;
      numberOfSeats = seatsByClass;
      isLoading = false;
    });

    _animationController.forward();
  }

  List<MapEntry<String, List<int>>> getFilteredClasses() {
    return classCarriages.entries.where((entry) {
      final className = entry.key;
      final price = int.tryParse(classPrices[className] ?? "0") ?? 0;

      if (selectedPriceFilter != null && selectedPriceFilter != 'All') {
        if (selectedPriceFilter == '< 100 EGP' && price >= 100) return false;
        if (selectedPriceFilter == '100 - 250 EGP' && (price < 100 || price > 250)) return false;
        if (selectedPriceFilter == '> 250 EGP' && price <= 250) return false;
      }

      if (selectedClassFilter != null && selectedClassFilter != 'All') {
        if (className.toLowerCase() != selectedClassFilter!.toLowerCase()) return false;
      }

      return true;
    }).toList();
  }

  int getSelectedSeatsForClass(String className) {
    return int.tryParse(seatControllers[className]?.text ?? "0") ?? 0;
  }

  /// ===== Get the discounted price per seat ===== ///
  int getDiscountedPricePerSeat(String className) {
    final originalPrice = int.tryParse(classPrices[className] ?? "0") ?? 0;
    final discountPercentage = getDiscountPercentage();
    return (originalPrice * (1 - discountPercentage)).round();
  }

  /// ===== Calculate the total price for each class after discount ==== ///
  int getTotalPriceForClass(String className) {
    final discountedPricePerSeat = getDiscountedPricePerSeat(className);
    final selectedCount = getSelectedSeatsForClass(className);
    return discountedPricePerSeat * selectedCount;
  }

  /// ===== Calculate the original price for each class (before discount) ===== ///
  int getOriginalTotalPriceForClass(String className) {
    final originalPrice = int.tryParse(classPrices[className] ?? "0") ?? 0;
    final selectedCount = getSelectedSeatsForClass(className);
    return originalPrice * selectedCount;
  }

  int getGlobalTotalPrice() {
    int total = 0;
    for (var className in seatControllers.keys) {
      total += getTotalPriceForClass(className);
    }
    return total;
  }

  int getGlobalOriginalTotalPrice() {
    int total = 0;
    for (var className in seatControllers.keys) {
      total += getOriginalTotalPriceForClass(className);
    }
    return total;
  }

  int getGlobalTotalSeats() {
    int total = 0;
    for (var className in seatControllers.keys) {
      total += getSelectedSeatsForClass(className);
    }
    return total;
  }

  String? getSelectedClass() {
    for (var className in seatControllers.keys) {
      if (getSelectedSeatsForClass(className) > 0) {
        return className;
      }
    }
    return null;
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  /// ===== Calculate the discount based on the number of stations ===== ///
  double getDiscountPercentage() {
    if (widget.stationsCount <= 0) return 0.0;
    if (widget.stationsCount <= 2) return 0.15; // 15% Discount for short distance
    if (widget.stationsCount <= 5) return 0.10; // 10% Discount for medium distance
    if (widget.stationsCount <= 8) return 0.05; // 5% Discount for long distance
    return 0.0;
  }

  /// ===== Text describing the number of stations ===== ///
  String getStationsDescription() {
    if (widget.stationsCount <= 0) return "Direct trip";
    if (widget.stationsCount == 1) return "1 intermediate stop";
    return "${widget.stationsCount} intermediate stops";
  }

  /// ===== Station Icon Colour ===== ///
  Color getStationsColor() {
    if (widget.stationsCount <= 2) return Colors.green;
    if (widget.stationsCount <= 5) return Colors.orange;
    return Colors.red;
  }

  @override
  void dispose() {
    for (var controller in seatControllers.values) {
      controller.dispose();
    }
    _animationController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredClasses = getFilteredClasses();
    final totalSeats = getGlobalTotalSeats();
    final totalPrice = getGlobalTotalPrice(); // Price after discount
    final originalTotalPrice = getGlobalOriginalTotalPrice(); // Price before discount
    final showBottomBar = totalSeats > 0;
    final selectedClass = getSelectedClass();
    final hasDiscount = getDiscountPercentage() > 0;

    return Scaffold(
      backgroundColor: const Color(0xffF4F7FB),
      body: Column(
        children: [
          /// ===== HEADER ===== ///
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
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
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                const SizedBox(height: 18),
                const Text(
                  "Choose Your Seats",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                /// ===== Trip details ===== ///
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${widget.trainName} • ${widget.from} → ${widget.to}",
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${widget.date} • ${widget.departureTime} - ${widget.arrivalTime}",
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    /// ===== Number of Stations ===== ///
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: getStationsColor(),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.route,
                            color: getStationsColor(),
                            size: 20,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${widget.stationsCount}",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            "stops",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                /// ===== Distance & Discount ===== ///
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: getStationsColor(),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          getStationsDescription(),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (hasDiscount)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "${(getDiscountPercentage() * 100).toInt()}% OFF",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          /// ===== CONTENT ===== ///
          Expanded(
            child: isLoading
                ? _buildSkeletonLoader()
                : filteredClasses.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
              onRefresh: fetchCarriagesWithPrice,
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                children: [
                  _buildFilters(),
                  const SizedBox(height: 16),
                  ...filteredClasses.map((entry) => _buildClassCard(entry.key, entry.value)),
                ],
              ),
            ),
          ),

          /// ===== BOTTOM BAR ===== ///
          if (showBottomBar && selectedClass != null)
            AnimatedSlide(
              duration: const Duration(milliseconds: 300),
              offset: showBottomBar ? Offset.zero : const Offset(0, 1),
              child: _buildBottomBar(totalSeats, totalPrice, originalTotalPrice, selectedClass),
            ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: selectedClassFilter,
                decoration: InputDecoration(
                  labelText: "Class",
                  prefixIcon: const Icon(Icons.category, size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: classFilterOptions.map((className) {
                  return DropdownMenuItem<String>(
                    value: className == 'All' ? null : className,
                    child: Text(className),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() {
                    selectedClassFilter = val;
                    _scrollToTop();
                  });
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: selectedPriceFilter,
                decoration: InputDecoration(
                  labelText: "Price",
                  prefixIcon: const Icon(Icons.money, size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: priceFilterOptions.map((priceLabel) {
                  return DropdownMenuItem<String>(
                    value: priceLabel == 'All' ? null : priceLabel,
                    child: Text(priceLabel),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() {
                    selectedPriceFilter = val;
                    _scrollToTop();
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClassCard(String className, List<int> carriages) {
    final originalPrice = int.tryParse(classPrices[className] ?? "0") ?? 0;
    final discountedPrice = getDiscountedPricePerSeat(className);
    final availableSeats = numberOfSeats[className] ?? 0;
    final selectedSeats = getSelectedSeatsForClass(className);
    final isExpanded = expandedClasses.contains(className);
    final hasDiscount = getDiscountPercentage() > 0;
    final totalForThisClass = getTotalPriceForClass(className);
    final originalTotalForThisClass = getOriginalTotalPriceForClass(className);

    return FadeTransition(
      opacity: _animationController,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2C3E50), Color(0xff5234ac)],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 6))
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              setState(() {
                if (isExpanded) {
                  expandedClasses.remove(className);
                } else {
                  expandedClasses.add(className);
                }
              });
            },
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  className,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                if (hasDiscount && originalPrice > 0)
                                  Container(
                                    margin: const EdgeInsets.only(left: 8),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.green,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      "${(getDiscountPercentage() * 100).toInt()}% OFF",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 16,
                              children: [
                                _buildInfoChip(Icons.train, "${carriages.length} Cars"),
                                _buildInfoChip(Icons.event_seat, "$availableSeats Seats"),

                                             /// ===== Price with discount ===== ///
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (hasDiscount)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.white24,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          children: [
                                            Text(
                                              "$originalPrice",
                                              style: const TextStyle(
                                                color: Colors.white60,
                                                fontSize: 12,
                                                decoration: TextDecoration.lineThrough,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              "$discountedPrice EGP",
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    else
                                      _buildInfoChip(Icons.attach_money, "$originalPrice EGP/seat"),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        isExpanded ? Icons.expand_less : Icons.expand_more,
                        color: Colors.white,
                        size: 28,
                      ),
                    ],
                  ),
                  if (isExpanded) ...[
                    const SizedBox(height: 20),
                    const Divider(color: Colors.white24),
                    const SizedBox(height: 16),

                                   /// ===== Discount information ===== ///
                    if (hasDiscount)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.green, width: 1),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.local_offer, color: Colors.green, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Special Discount Applied!",
                                    style: const TextStyle(
                                      color: Colors.green,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    "${(getDiscountPercentage() * 100).toInt()}% discount for ${widget.stationsCount} stop${widget.stationsCount > 1 ? 's' : ''} journey",
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              "-${originalPrice - discountedPrice} EGP/seat",
                              style: const TextStyle(
                                color: Colors.green,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: seatControllers[className],
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: "Number of Seats",
                              labelStyle: const TextStyle(color: Colors.white70),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Colors.white24),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Colors.white24),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Colors.white, width: 2),
                              ),
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: 0.1),
                              suffixText: "/$availableSeats",
                              suffixStyle: const TextStyle(color: Colors.white70),
                            ),
                            style: const TextStyle(color: Colors.white, fontSize: 16),
                            onChanged: (value) {
                              int? val = int.tryParse(value);
                              if (val == null || val < 0) {
                                seatControllers[className]!.text = "0";
                              } else if (val > availableSeats) {
                                seatControllers[className]!.text = availableSeats.toString();
                              }
                              setState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Total Price:",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (hasDiscount && selectedSeats > 0)
                                Text(
                                  "$originalTotalForThisClass EGP",
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 12,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                              Text(
                                "$totalForThisClass EGP",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(int totalSeats, int totalPrice, int originalTotalPrice, String selectedClass) {
    final originalPrice = int.tryParse(classPrices[selectedClass] ?? "0") ?? 0;
    final discountedPrice = getDiscountedPricePerSeat(selectedClass);
    final hasDiscount = getDiscountPercentage() > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 12,
            offset: Offset(0, -4),
          ),
        ],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "$totalSeats Seat${totalSeats > 1 ? 's' : ''} Selected",
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                  if (hasDiscount && originalTotalPrice > totalPrice)
                    Text(
                      "Original: $originalTotalPrice EGP",
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  Row(
                    children: [
                      Text(
                        "$totalPrice EGP",
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xff5234ac),
                        ),
                      ),
                      if (hasDiscount && originalTotalPrice > totalPrice)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            "Save ${originalTotalPrice - totalPrice} EGP",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  Text(
                    "$selectedClass • ${hasDiscount ? discountedPrice : originalPrice} EGP/seat",
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: getStationsColor().withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.route,
                          size: 12,
                          color: getStationsColor(),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          getStationsDescription(),
                          style: TextStyle(
                            fontSize: 10,
                            color: getStationsColor(),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 160,
              height: 56,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PaymentPage(
                        trainName: widget.trainName,
                        from: widget.from,
                        to: widget.to,
                        date: widget.date,
                        classType: selectedClass,
                        seats: totalSeats,
                        totalPrice: totalPrice,
                        passengerId: widget.passengerId,
                        passengerName: widget.passengerName,
                        passengerEmail: widget.passengerEmail,
                        tripId: widget.tripId,
                        trainId: widget.trainId,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff5234ac),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  "Continue",
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeletonLoader() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      itemBuilder: (context, index) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        height: 120,
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.train_outlined,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            "No classes available",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Try changing your filters",
            style: TextStyle(
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {
                selectedClassFilter = null;
                selectedPriceFilter = null;
              });
            },
            icon: const Icon(Icons.refresh),
            label: const Text("Clear Filters"),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff5234ac),
            ),
          ),
        ],
      ),
    );
  }
}