import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shimmer/shimmer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/rendering.dart';

//trip departure report
class TripReport extends StatefulWidget {
  const TripReport({super.key});

  @override
  State<TripReport> createState() => _TripReportState();
}

class _TripReportState extends State<TripReport> {
  final supabase = Supabase.instance.client;
  final GlobalKey _chartKey = GlobalKey();

  Map<int, int> tripsPerMonth = {};
  Map<int, int> tripsPerWeek = {};
  bool loading = true;

  int selectedYear = DateTime.now().year;
  int? selectedMonth;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future loadData() async {
    setState(() => loading = true);

    if (selectedMonth == null) {
      Map<int, int> result = {for (int i = 1; i <= 12; i++) i: 0};

      for (int month = 1; month <= 12; month++) {
        DateTime start = DateTime(selectedYear, month, 1);
        DateTime end = DateTime(selectedYear, month + 1, 0);

        final data = await supabase
            .from('Trip Departure Instance')
            .select('DepartureDate')
            .gte('DepartureDate', start.toIso8601String())
            .lte('DepartureDate', end.toIso8601String());

        result[month] = data.length;
      }

      setState(() {
        tripsPerMonth = result;
        tripsPerWeek = {};
        loading = false;
      });
    } else {
      Map<int, int> result = {1: 0, 2: 0, 3: 0, 4: 0};

      DateTime start = DateTime(selectedYear, selectedMonth!, 1);
      DateTime end = DateTime(selectedYear, selectedMonth! + 1, 0);

      final data = await supabase
          .from('Trip Departure Instance')
          .select('DepartureDate')
          .gte('DepartureDate', start.toIso8601String())
          .lte('DepartureDate', end.toIso8601String());

      for (var row in data) {
        DateTime date = DateTime.parse(row['DepartureDate']);
        int day = date.day;

        int week = (day <= 7)
            ? 1
            : (day <= 14)
            ? 2
            : (day <= 21)
            ? 3
            : 4;

        result[week] = result[week]! + 1;
      }

      setState(() {
        tripsPerWeek = result;
        tripsPerMonth = {};
        loading = false;
      });
    }
  }

  /// SHIMMER CARD - بطاقة متحركة أثناء التحميل
  Widget shimmerCard() {
    return Container(
      margin: const EdgeInsets.all(6),
      padding: const EdgeInsets.all(14),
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
        child: const Row(
          children: [
            // أيقونة الشيمر (دائرة)
            CircleAvatar(
              radius: 22,
              backgroundColor: Colors.white,
            ),
            SizedBox(width: 12),
            // نصوص الشيمر
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 12,
                    width: 80,
                    child: ColoredBox(color: Colors.white),
                  ),
                  SizedBox(height: 8),
                  SizedBox(
                    height: 20,
                    width: 60,
                    child: ColoredBox(color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// SHIMMER CHART - رسم بياني متحرك أثناء التحميل
  Widget shimmerChart() {
    return Container(
      height: 300,
      margin: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Container(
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
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(7, (index) {
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          width: 30,
                          height: (index + 1) * 25.0,
                          color: Colors.white,
                        ),
                      ],
                    );
                  }),
                ),
              ),
              const SizedBox(height: 20),
              // تذييل الشيمر
              Container(
                height: 12,
                width: 100,
                color: Colors.white,
              ),
            ],
          ),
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
          title: const Text("Select Year & Month"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<int>(
                value: tempYear,
                items: List.generate(10, (index) => 2020 + index)
                    .map((year) => DropdownMenuItem(
                  value: year,
                  child: Text(year.toString()),
                ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) tempYear = value;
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
                  ...List.generate(12, (index) => index + 1).map(
                        (month) => DropdownMenuItem(
                      value: month,
                      child: Text(
                          DateFormat.MMMM().format(DateTime(0, month))),
                    ),
                  )
                ],
                onChanged: (value) {
                  tempMonth = value;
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
            ),
          ],
        );
      },
    );
  }

  Widget buildChart() {
    int maxTrips = selectedMonth == null
        ? (tripsPerMonth.values.isEmpty
        ? 0
        : tripsPerMonth.values.reduce((a, b) => a > b ? a : b))
        : (tripsPerWeek.values.isEmpty
        ? 0
        : tripsPerWeek.values.reduce((a, b) => a > b ? a : b));

    double interval = selectedMonth == null
        ? (maxTrips < 100 ? 10 : 100)
        : (maxTrips < 25 ? 5 : 25);

    double yMax = ((maxTrips / interval).ceil() * interval) + interval;

    if (selectedMonth == null) {
      return SizedBox(
        height: 300,
        child: BarChart(
          BarChartData(
            maxY: yMax,
            alignment: BarChartAlignment.spaceAround,
            gridData: FlGridData(show: true, drawVerticalLine: false),
            borderData: FlBorderData(show: true),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    int month = value.toInt();
                    if (month < 1 || month > 12) return const Text("");
                    return Text(
                        DateFormat.MMM().format(DateTime(0, month)));
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: interval,
                  reservedSize: 37,
                  getTitlesWidget: (value, meta) {
                    if (value % interval != 0) return const SizedBox();
                    return Text(value.toInt().toString());
                  },
                ),
              ),
              rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            barGroups: List.generate(12, (index) {
              int month = index + 1;
              return BarChartGroupData(
                x: month,
                barRods: [
                  BarChartRodData(
                    toY: tripsPerMonth[month]?.toDouble() ?? 0,
                    width: 20,
                    borderRadius: BorderRadius.zero,
                    color: Colors.teal,
                  ),
                ],
              );
            }),
          ),
        ),
      );
    } else {
      return SizedBox(
        height: 300,
        child: BarChart(
          BarChartData(
            maxY: yMax,
            alignment: BarChartAlignment.spaceAround,
            gridData: FlGridData(show: true, drawVerticalLine: false),
            borderData: FlBorderData(show: true),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    return Text("W${value.toInt()}");
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: interval,
                  reservedSize: 37,
                  getTitlesWidget: (value, meta) {
                    if (value % interval != 0) return const SizedBox();
                    return Text(value.toInt().toString());
                  },
                ),
              ),
              rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            barGroups: List.generate(4, (index) {
              int week = index + 1;
              return BarChartGroupData(
                x: week,
                barRods: [
                  BarChartRodData(
                    toY: tripsPerWeek[week]?.toDouble() ?? 0,
                    width: 16,
                    borderRadius: BorderRadius.zero,
                    color: Colors.orange,
                  ),
                ],
              );
            }),
          ),
        ),
      );
    }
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
                        "Number of Trips",
                        style: TextStyle(
                          fontSize: 12,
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
                selectedMonth == null ? "Months" : "Trip Weeks",
                style: TextStyle(
                  fontSize: 12,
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

  Widget buildInfoCard(String title, String value, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.all(6),
      padding: const EdgeInsets.all(14),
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
      child: Row(
        children: [
          /// ICON
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          /// TEXT
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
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

  // PDF Generation Methods
  Future<void> _generatePDF(BuildContext context) async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // Capture the chart as image
      Uint8List? chartImage = await _captureChart();

      int totalTrips = selectedMonth == null
          ? tripsPerMonth.values.fold(0, (a, b) => a + b)
          : tripsPerWeek.values.fold(0, (a, b) => a + b);

      int maxTrips = selectedMonth == null
          ? (tripsPerMonth.values.isEmpty
          ? 0
          : tripsPerMonth.values.reduce((a, b) => a > b ? a : b))
          : (tripsPerWeek.values.isEmpty
          ? 0
          : tripsPerWeek.values.reduce((a, b) => a > b ? a : b));

      double avgTrips = selectedMonth == null ? totalTrips / 12 : totalTrips / 4;

      int mostActive = 0;

      if (selectedMonth == null) {
        if (tripsPerMonth.isNotEmpty) {
          mostActive = tripsPerMonth.entries
              .reduce((a, b) => a.value > b.value ? a : b)
              .key;
        }
      } else {
        if (tripsPerWeek.isNotEmpty) {
          mostActive = tripsPerWeek.entries
              .reduce((a, b) => a.value > b.value ? a : b)
              .key;
        }
      }

      String title = selectedMonth == null
          ? "Most Booked Trip Departures in $selectedYear"
          : "Most Booked Trip Departures in ${DateFormat.MMMM().format(DateTime(0, selectedMonth!))}, $selectedYear";

      // Create PDF document
      final pdf = pw.Document();

      // Build the PDF content
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(20),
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
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          'Most Booked Trip Departures Report',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    pw.Text(
                      'Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
                      style: pw.TextStyle(fontSize: 7),
                    ),
                  ],
                ),
                pw.SizedBox(height: 12),
                pw.Divider(),
                pw.SizedBox(height: 12),

                // Filter info
                pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(),
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Filter Applied:',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        selectedMonth == null
                            ? 'Year: $selectedYear (Whole Year)'
                            : '${DateFormat.MMMM().format(DateTime(0, selectedMonth!))}, $selectedYear',
                        style: pw.TextStyle(fontSize: 8),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 12),

                // Info Cards
                pw.Row(
                  children: [
                    _buildPDFInfoCard('Total Trips', totalTrips.toString()),
                    pw.SizedBox(width: 10),
                    _buildPDFInfoCard('Max Trips', maxTrips.toString()),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  children: [
                    _buildPDFInfoCard('Average Trips', avgTrips.toStringAsFixed(1)),
                    pw.SizedBox(width: 10),
                    _buildPDFInfoCard(
                      selectedMonth == null ? 'Most Active Month' : 'Most Active Week',
                      selectedMonth == null
                          ? DateFormat.MMM().format(DateTime(0, mostActive))
                          : 'Week $mostActive',
                    ),
                  ],
                ),
                pw.SizedBox(height: 16),

                // Title
                pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 8),

                // Chart Image
                if (chartImage != null)
                  pw.Center(
                    child: pw.Image(
                      pw.MemoryImage(chartImage),
                      width: 500,
                      height: 320,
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

                pw.SizedBox(height: 12),

                // Data Table
                pw.Text(
                  'Detailed Data:',
                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 6),
                _buildPDFChartData(),

                pw.SizedBox(height: 12),

                // Notes
                pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.orange100,
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Text(
                    "This report helps analyze trip activity and supports better decision making.",
                    style: pw.TextStyle(fontSize: 8),
                  ),
                ),

                pw.SizedBox(height: 12),
                pw.Divider(),

                // Footer
                pw.Center(
                  child: pw.Text(
                    'Egyptian Railways - Official Trip Report',
                    style: pw.TextStyle(fontSize: 7),
                  ),
                ),
              ],
            );
          },
        ),
      );

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Save PDF
      await Printing.sharePdf(
        bytes: await pdf.save(),
        filename: 'trip_report_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
      );

    } catch (e) {
      // Close loading dialog if error occurs
      if (mounted) Navigator.pop(context);

      // Show error message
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
        padding: const pw.EdgeInsets.all(6),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          children: [
            pw.Text(
              title,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 7),
              textAlign: pw.TextAlign.center,
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildPDFChartData() {
    Map<int, int> data = selectedMonth == null ? tripsPerMonth : tripsPerWeek;

    List<pw.TableRow> rows = [];

    // Header row
    rows.add(
      pw.TableRow(
        decoration: pw.BoxDecoration(
          color: PdfColors.grey300,
        ),
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              selectedMonth == null ? 'Months' : 'Weeks',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
              textAlign: pw.TextAlign.center,
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              'Number of Trips',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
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
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(label,
                style: pw.TextStyle(fontSize: 8),
                textAlign: pw.TextAlign.center,
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(value.toString(),
                style: pw.TextStyle(fontSize: 8),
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
    int totalTrips = selectedMonth == null
        ? tripsPerMonth.values.fold(0, (a, b) => a + b)
        : tripsPerWeek.values.fold(0, (a, b) => a + b);

    int maxTrips = selectedMonth == null
        ? (tripsPerMonth.values.isEmpty
        ? 0
        : tripsPerMonth.values.reduce((a, b) => a > b ? a : b))
        : (tripsPerWeek.values.isEmpty
        ? 0
        : tripsPerWeek.values.reduce((a, b) => a > b ? a : b));

    double avgTrips =
    selectedMonth == null ? totalTrips / 12 : totalTrips / 4;

    int mostActive = 0;

    if (selectedMonth == null) {
      if (tripsPerMonth.isNotEmpty) {
        mostActive = tripsPerMonth.entries
            .reduce((a, b) => a.value > b.value ? a : b)
            .key;
      }
    } else {
      if (tripsPerWeek.isNotEmpty) {
        mostActive = tripsPerWeek.entries
            .reduce((a, b) => a.value > b.value ? a : b)
            .key;
      }
    }

    String title = selectedMonth == null
        ? "Most Booked Trip Departures in $selectedYear"
        : "Most Booked Trip Departures in ${DateFormat.MMMM().format(DateTime(0, selectedMonth!))}, $selectedYear";

    return Scaffold(
      body: loading
          ? SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            // شيمر البطاقات الأربع
            Row(
              children: [
                Expanded(child: shimmerCard()),
                Expanded(child: shimmerCard()),
              ],
            ),
            Row(
              children: [
                Expanded(child: shimmerCard()),
                Expanded(child: shimmerCard()),
              ],
            ),
            const SizedBox(height: 20),
            // شيمر الرسم البياني
            Padding(
              padding: const EdgeInsets.all(10),
              child: shimmerChart(),
            ),
          ],
        ),
      )
          : SingleChildScrollView(
        child: Column(
          children: [
            /// HEADER
            LayoutBuilder(
              builder: (context, constraints) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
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
                                  "Most Booked Trip Departures \n Report",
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
                );
              },
            ),
            const SizedBox(height: 15),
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
            const SizedBox(height: 15),
            /// CARDS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: buildInfoCard(
                          "Total Trips",
                          totalTrips.toString(),
                          Icons.train,
                          Colors.blue,
                        ),
                      ),
                      Expanded(
                        child: buildInfoCard(
                          "Max Trips",
                          maxTrips.toString(),
                          Icons.bar_chart,
                          Colors.green,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: buildInfoCard(
                          "Average Trips",
                          avgTrips.toStringAsFixed(1),
                          Icons.show_chart,
                          Colors.orange,
                        ),
                      ),
                      Expanded(
                        child: buildInfoCard(
                          selectedMonth == null
                              ? "Most Active Month"
                              : "Most Active Week",
                          selectedMonth == null
                              ? DateFormat.MMM().format(DateTime(0, mostActive))
                              : "Week $mostActive",
                          Icons.star,
                          Colors.red,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            /// TITLE
            Text(
              title,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            /// FULL CHART with axis labels
            buildFullChart(),
            /// NOTES
            Padding(
              padding: const EdgeInsets.all(10),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  "This report helps analyze trip activity and supports better decision making.",
                ),
              ),
            ),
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