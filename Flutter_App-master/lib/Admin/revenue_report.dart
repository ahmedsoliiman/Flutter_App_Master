import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/rendering.dart';
import 'package:shimmer/shimmer.dart';

class BookingReport extends StatefulWidget {
  const BookingReport({super.key});

  @override
  State<BookingReport> createState() => _BookingReportState();
}

class _BookingReportState extends State<BookingReport> {
  final supabase = Supabase.instance.client;
  final GlobalKey _chartKey = GlobalKey();

  Map<int, int> bookingsPerMonth = {};
  Map<int, int> bookingsPerWeek = {};

  bool loading = true;

  int selectedYear = DateTime.now().year;
  int? selectedMonth;

  int totalBookings = 0;
  String mostBookedTrip = "";

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future loadData() async {
    setState(() => loading = true);

    final bookings = await supabase.from('Booking').select('InstanceID');

    totalBookings = bookings.length;

    Map<int, int> count = {};

    for (var row in bookings) {
      int instanceId = row['InstanceID'];
      count[instanceId] = (count[instanceId] ?? 0) + 1;
    }

    int max = 0;
    int bestInstanceId = 0;

    count.forEach((k, v) {
      if (v > max) {
        max = v;
        bestInstanceId = k;
      }
    });

    final instanceData = await supabase
        .from('Trip Departure Instance')
        .select('TripID')
        .eq('InstanceID', bestInstanceId)
        .single();

    int tripId = instanceData['TripID'];

    final tripData = await supabase
        .from('Trip')
        .select('From, To')
        .eq('Trip_ID', tripId)
        .single();

    String from = tripData['From'];
    String to = tripData['To'];

    mostBookedTrip = "$from → $to ($max Booking)";

    if (selectedMonth == null) {
      Map<int, int> result = {for (int i = 1; i <= 12; i++) i: 0};

      for (int month = 1; month <= 12; month++) {
        DateTime start = DateTime(selectedYear, month, 1);
        DateTime end = DateTime(selectedYear, month + 1, 0);

        final data = await supabase
            .from('Booking')
            .select('BookingDate')
            .gte('BookingDate', start.toIso8601String())
            .lte('BookingDate', end.toIso8601String());

        result[month] = data.length;
      }

      bookingsPerMonth = result;
      bookingsPerWeek = {};
    } else {
      Map<int, int> result = {1: 0, 2: 0, 3: 0, 4: 0};

      DateTime start = DateTime(selectedYear, selectedMonth!, 1);
      DateTime end = DateTime(selectedYear, selectedMonth! + 1, 0);

      final data = await supabase
          .from('Booking')
          .select('BookingDate')
          .gte('BookingDate', start.toIso8601String())
          .lte('BookingDate', end.toIso8601String());

      for (var row in data) {
        DateTime date = DateTime.parse(row['BookingDate']);

        int day = date.day;

        int week = day <= 7 ? 1 : day <= 14 ? 2 : day <= 21 ? 3 : 4;

        result[week] = result[week]! + 1;
      }

      bookingsPerWeek = result;
      bookingsPerMonth = {};
    }

    setState(() => loading = false);
  }

  /// Shimmer Card - بطاقة متحركة أثناء التحميل
  Widget _shimmerCard() {
    return Container(
      margin: const EdgeInsets.all(6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Column(
          children: [
            // عنوان الشيمر
            Container(
              height: 14,
              width: 100,
              color: Colors.white,
            ),
            const SizedBox(height: 12),
            // قيمة الشيمر
            Container(
              height: 22,
              width: 80,
              color: Colors.white,
            ),
          ],
        ),
      ),
    );
  }

  /// Shimmer Chart - رسم بياني متحرك أثناء التحميل
  Widget _shimmerChart() {
    return Container(
      height: 350,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // عنوان الشيمر
              Container(
                height: 16,
                width: 150,
                color: Colors.white,
              ),
              const SizedBox(height: 20),
              // أعمدة الشيمر (محاكاة للرسم البياني)
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(6, (index) {
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          width: 35,
                          height: (index + 1) * 30.0,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 12,
                          width: 30,
                          color: Colors.white,
                        ),
                      ],
                    );
                  }),
                ),
              ),
              const SizedBox(height: 20),
              // تذييل الشيمر (محور X)
              Container(
                height: 12,
                width: 120,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shimmer Button - زر متحرك أثناء التحميل
  Widget _shimmerButton() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Future pickYearMonth() async {
    int tempYear = selectedYear;
    int? tempMonth = selectedMonth;

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Select Year / Month"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<int>(
                value: tempYear,
                items: List.generate(10, (i) => 2020 + i)
                    .map((y) => DropdownMenuItem(
                  value: y,
                  child: Text(y.toString()),
                ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) tempYear = v;
                },
              ),
              const SizedBox(height: 10),
              DropdownButton<int?>(
                value: tempMonth,
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text("Whole Year"),
                  ),
                  ...List.generate(12, (i) => i + 1).map((m) => DropdownMenuItem(
                    value: m,
                    child: Text(DateFormat.MMMM().format(DateTime(0, m))),
                  ))
                ],
                onChanged: (v) {
                  tempMonth = v;
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  selectedYear = tempYear;
                  selectedMonth = tempMonth;
                });
                loadData();
              },
              child: const Text("OK"),
            )
          ],
        );
      },
    );
  }

  Widget infoCard(String title, String value) {
    return Container(
      margin: const EdgeInsets.all(6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(title),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          )
        ],
      ),
    );
  }

  Widget buildChart() {
    Map<int, int> data = selectedMonth == null ? bookingsPerMonth : bookingsPerWeek;

    int max = data.values.isEmpty ? 0 : data.values.reduce((a, b) => a > b ? a : b);

    return SizedBox(
      height: 300,
      child: BarChart(
        BarChartData(
          maxY: (max + 5).toDouble(),
          alignment: BarChartAlignment.spaceAround,
          gridData: FlGridData(show: true),
          borderData: FlBorderData(show: true),

          titlesData: FlTitlesData(
            // Left Y-axis
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, meta) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text(
                      value.toInt().toString(),
                      style: const TextStyle(fontSize: 11),
                    ),
                  );
                },
              ),
            ),

            // Bottom X-axis - months/weeks at the BOTTOM of the graph
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 20,
                getTitlesWidget: (value, meta) {
                  String label;
                  if (selectedMonth == null) {
                    int m = value.toInt();
                    if (m < 1 || m > 12) return const Text("");
                    label = DateFormat.MMM().format(DateTime(0, m));
                  } else {
                    label = "W${value.toInt()}";
                  }

                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      label,
                      style: const TextStyle(fontSize: 11),
                    ),
                  );
                },
              ),
            ),

            // Right Y-axis (hidden)
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),

            // Top X-axis (hidden)
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),

          barGroups: selectedMonth == null
              ? List.generate(12, (i) {
            int m = i + 1;
            return BarChartGroupData(
              x: m,
              barRods: [
                BarChartRodData(
                  toY: bookingsPerMonth[m]?.toDouble() ?? 0,
                  width: 16,
                  color: Colors.teal,
                  borderRadius: BorderRadius.zero,
                )
              ],
            );
          })
              : List.generate(4, (i) {
            int w = i + 1;
            return BarChartGroupData(
              x: w,
              barRods: [
                BarChartRodData(
                  toY: bookingsPerWeek[w]?.toDouble() ?? 0,
                  width: 16,
                  color: Colors.orange,
                  borderRadius: BorderRadius.zero,
                )
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget buildFullChart() {
    return RepaintBoundary(
      key: _chartKey,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row for Y-axis label and chart
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Y-axis label (rotated)
                SizedBox(
                  width: 24,
                  height: 300,
                  child: RotatedBox(
                    quarterTurns: 3,
                    child: Center(
                      child: Text(
                        "Number of Bookings",
                        style: TextStyle(
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Chart
                Expanded(child: buildChart()),
              ],
            ),
            const SizedBox(height: 8),
            // X-axis label at the bottom
            Center(
              child: Text(
                selectedMonth == null ? "Trip Months" : "Trip Weeks",
                style: TextStyle(
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Capture chart as image
  Future<Uint8List?> _captureChart() async {
    try {
      // Wait for the next frame to ensure the chart is rendered
      await Future.delayed(const Duration(milliseconds: 500));

      RenderRepaintBoundary boundary = _chartKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      print('Error capturing chart: $e');
      return null;
    }
  }

  // PDF Generation Method
  Future<void> _generatePDF(BuildContext context) async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // Capture the chart as image
      Uint8List? chartImage = await _captureChart();

      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Egyptian Railways',
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Most Reserved Trips Report',
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    pw.Text(
                      'Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
                      style: pw.TextStyle(fontSize: 8),
                    ),
                  ],
                ),
                pw.SizedBox(height: 16),
                pw.Divider(),
                pw.SizedBox(height: 16),

                // Filter info
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(),
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Filter Applied:',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        selectedMonth == null
                            ? 'Year: $selectedYear (Whole Year)'
                            : '${DateFormat.MMMM().format(DateTime(0, selectedMonth!))}, $selectedYear',
                        style: pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 16),

                // Info Cards
                pw.Row(
                  children: [
                    _buildPDFInfoCard('Total Bookings', totalBookings.toString()),
                    pw.SizedBox(width: 12),
                    _buildPDFInfoCard('Most Booked Trip', mostBookedTrip),
                  ],
                ),
                pw.SizedBox(height: 20),

                // Chart Title
                pw.Text(
                  'Booking Statistics Chart',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),

                // Chart Image (captured exactly as shown in app)
                if (chartImage != null)
                  pw.Center(
                    child: pw.Image(
                      pw.MemoryImage(chartImage),
                      width: 500,
                      height: 350,
                      fit: pw.BoxFit.contain,
                    ),
                  )
                else
                  pw.Container(
                    height: 200,
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(),
                    ),
                    child: pw.Center(
                      child: pw.Text('Chart data not available'),
                    ),
                  ),

                pw.SizedBox(height: 20),
                pw.Divider(),

                // Data Table
                pw.SizedBox(height: 10),
                pw.Text(
                  'Detailed Data:',
                  style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 8),
                _buildPDFChartData(),

                pw.SizedBox(height: 16),

                // Footer
                pw.Center(
                  child: pw.Text(
                    'Egyptian Railways - Official Booking Report',
                    style: pw.TextStyle(fontSize: 8),
                  ),
                ),
              ],
            );
          },
        ),
      );

      if (mounted) Navigator.pop(context);

      await Printing.sharePdf(
        bytes: await pdf.save(),
        filename: 'booking_report_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
      );
    } catch (e) {
      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating PDF: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  pw.Widget _buildPDFInfoCard(String title, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          children: [
            pw.Text(
              title,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildPDFChartData() {
    Map<int, int> data = selectedMonth == null ? bookingsPerMonth : bookingsPerWeek;

    List<pw.TableRow> rows = [];

    // Header row
    rows.add(
      pw.TableRow(
        decoration: pw.BoxDecoration(
          color: PdfColors.grey300,
        ),
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.all(8),
            child: pw.Text(
              selectedMonth == null ? 'Month' : 'Week',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              textAlign: pw.TextAlign.center,
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(8),
            child: pw.Text(
              'Number of Bookings',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              textAlign: pw.TextAlign.center,
            ),
          ),
        ],
      ),
    );

    // Data rows
    data.forEach((key, value) {
      String label;
      if (selectedMonth == null) {
        label = DateFormat.MMM().format(DateTime(0, key));
      } else {
        label = 'Week $key';
      }

      rows.add(
        pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text(label,
                style: pw.TextStyle(fontSize: 9),
                textAlign: pw.TextAlign.center,
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text(value.toString(),
                style: pw.TextStyle(fontSize: 9),
                textAlign: pw.TextAlign.center,
              ),
            ),
          ],
        ),
      );
    });

    return pw.Table(
      border: pw.TableBorder.all(),
      children: rows,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff6f8fb),
      body: loading
          ? SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _shimmerCard()),
                Expanded(child: _shimmerCard()),
              ],
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.all(10),
              child: _shimmerChart(),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: _shimmerButton(),
            ),
          ],
        ),
      )
          : SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 2),
            /// HEADER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 25),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xfff8fafc),
                    Colors.white,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade200),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset(
                      "assets/Logo1.png.jpeg",
                      width: 69,
                      height: 44,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 8),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Egyptian Railways",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(Icons.analytics,
                                size: 14, color: Colors.teal),
                            SizedBox(width: 4),
                            Text(
                              "Most Reserved Trips Report",
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            /// FILTER
            GestureDetector(
              onTap: pickYearMonth,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: pickYearMonth,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade300),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.teal.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.calendar_today,
                          color: Colors.teal,
                          size: 20,
                        ),
                      ),
                      title: const Text(
                        "Select Year / Month",
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        selectedMonth == null
                            ? "$selectedYear (Whole Year)"
                            : "${DateFormat.MMMM().format(DateTime(0, selectedMonth!))}, $selectedYear",
                      ),
                      trailing: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            /// CARDS
            Row(
              children: [
                Expanded(
                  child: infoCard("Total Bookings", totalBookings.toString()),
                ),
                Expanded(
                  child: infoCard("Most Booked Trip", mostBookedTrip),
                ),
              ],
            ),
            const SizedBox(height: 10),
            /// CHART SECTION - Using the same widget that will be captured for PDF
            buildFullChart(),
            const SizedBox(height: 20),
            /// DOWNLOAD PDF BUTTON
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _generatePDF(context),
                  icon: const Icon(Icons.download, size: 24),
                  label: const Text(
                    'Download Report',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}