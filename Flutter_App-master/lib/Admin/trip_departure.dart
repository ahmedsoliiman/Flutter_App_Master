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

//new report
class TripDepartureReport extends StatefulWidget {
  const TripDepartureReport({super.key});

  @override
  State<TripDepartureReport> createState() => _TripDepartureReportState();
}

class _TripDepartureReportState extends State<TripDepartureReport> {
  final supabase = Supabase.instance.client;
  final GlobalKey _chartKey = GlobalKey();

  bool loading = true;

  Map<int, int> hourCount = {};
  Map<int, int> stationCount = {};
  Map<int, int> tripCount = {};

  int totalTrips = 0;

  String peakHour = "";
  String topStation = "";
  String topTrip = "";

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future loadData() async {
    setState(() => loading = true);

    final data = await supabase
        .from('Trip Departure')
        .select('DepartureTime, StationID, Trip_ID');

    Map<int, int> hMap = {};
    Map<int, int> sMap = {};
    Map<int, int> tMap = {};

    for (var row in data) {
      String time = row['DepartureTime']; // "21:13:00"

      int hour = int.parse(time.split(":")[0]);

      hMap[hour] = (hMap[hour] ?? 0) + 1;

      int station = row['StationID'];
      sMap[station] = (sMap[station] ?? 0) + 1;

      int trip = row['Trip_ID'];
      tMap[trip] = (tMap[trip] ?? 0) + 1;
    }

    hourCount = hMap;
    stationCount = sMap;
    tripCount = tMap;

    totalTrips = hMap.values.fold(0, (a, b) => a + b);

    peakHour = _getTop(hMap, (k, v) => "$k:00 ($v trips)");
    topStation = _getTop(sMap, (k, v) => "Station $k ($v)");
    topTrip = _getTop(tMap, (k, v) => "Trip $k ($v)");

    setState(() => loading = false);
  }

  String _getTop(Map<int, int> map, String Function(int, int) format) {
    if (map.isEmpty) return "-";

    int maxKey = 0;
    int maxVal = 0;

    map.forEach((k, v) {
      if (v > maxVal) {
        maxVal = v;
        maxKey = k;
      }
    });

    return format(maxKey, maxVal);
  }

  /// Shimmer effect للبطاقات
  Widget shimmerCard() {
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
      child:  Shimmer.fromColors(
        baseColor: Colors.grey,
        highlightColor: Colors.grey,
        child: Row(
          children: [
            CircleAvatar(radius: 22, backgroundColor: Colors.white),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 12,
                    width: 80,
                    child: ColoredBox(color: Colors.white),
                  ),
                  SizedBox(height: 6),
                  SizedBox(
                    height: 18,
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

  /// Shimmer effect للرسم البياني
  Widget shimmerChart() {
    return Container(
      height: 400,
      margin: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child:  Shimmer.fromColors(
        baseColor: Colors.grey,
        highlightColor: Colors.grey,
        child: Center(
          child: Icon(Icons.bar_chart, size: 50, color: Colors.white),
        ),
      ),
    );
  }

  Widget buildInfoCard(String title, String value, IconData icon, Color color) {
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
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget chart() {
    int max = hourCount.values.isEmpty
        ? 0
        : hourCount.values.reduce((a, b) => a > b ? a : b);

    return SizedBox(
      height: 400, // Increased height for larger chart
      child: BarChart(
        BarChartData(
          maxY: (max + 2).toDouble(),
          gridData: const FlGridData(show: true),
          borderData: FlBorderData(show: true),

          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, meta) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text(
                      value.toInt().toString(),
                      style: const TextStyle(fontSize: 13),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (v, _) {
                  // Show every 2 hours to avoid crowding
                  if (v.toInt() % 2 == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text("${v.toInt()}:00",
                          style: const TextStyle(fontSize: 11)),
                    );
                  }
                  return const Text("");
                },
              ),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),

          barGroups: List.generate(24, (i) {
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: hourCount[i]?.toDouble() ?? 0,
                  width: 14, // Wider bars
                  color: Colors.teal,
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
        padding: const EdgeInsets.all(15),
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
                  height: 400,
                  child: RotatedBox(
                    quarterTurns: 3,
                    child: Center(
                      child: Text(
                        "Number of Trips",
                        style: TextStyle(
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Chart
                Expanded(child: chart()),
              ],
            ),
            const SizedBox(height: 10),
            // X-axis label at the bottom
            Center(
              child: Text(
                "Hours of the Day",
                style: TextStyle(
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade700,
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
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // Capture the chart as image
      Uint8List? chartImage = await _captureChart();

      // Create PDF document
      final pdf = pw.Document();

      // Build the PDF content
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(16),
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
                            fontSize: 13,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Busiest Trips Start Hours Report',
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

                // Info Cards
                pw.Row(
                  children: [
                    _buildPDFInfoCard('Total Trips', totalTrips.toString()),
                    pw.SizedBox(width: 12),
                    _buildPDFInfoCard('Peak Hour', peakHour),
                  ],
                ),
                pw.SizedBox(height: 12),
                pw.Row(
                  children: [
                    _buildPDFInfoCard('Top Station', topStation),
                    pw.SizedBox(width: 12),
                    _buildPDFInfoCard('Top Trip', topTrip),
                  ],
                ),
                pw.SizedBox(height: 20),

                // Chart Title
                pw.Center(
                  child: pw.Text(
                    'Hourly Distribution of Trips',
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 12),

                // Large Chart Image - fills most of the page
                if (chartImage != null)
                  pw.Center(
                    child: pw.Image(
                      pw.MemoryImage(chartImage),
                      width: 520,
                      height: 450,
                      fit: pw.BoxFit.contain,
                    ),
                  )
                else
                  pw.Container(
                    height: 400,
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(),
                    ),
                    child: pw.Center(
                      child: pw.Text('Chart data not available'),
                    ),
                  ),

                pw.SizedBox(height: 20),

                // Notes
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.teal100,
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Text(
                    "This report shows trip patterns throughout the day, helping optimize scheduling and resource allocation.",
                    style: pw.TextStyle(fontSize: 9),
                    textAlign: pw.TextAlign.center,
                  ),
                ),

                pw.SizedBox(height: 16),
                pw.Divider(),

                // Footer
                pw.Center(
                  child: pw.Text(
                    'Egyptian Railways - Official Busiest Trips Report',
                    style: pw.TextStyle(fontSize: 8),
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
        filename: 'trip_departure_report_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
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
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          children: [
            pw.Text(
              title,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
              textAlign: pw.TextAlign.center,
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
              ),
              textAlign: pw.TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff6f8fb),
      body: loading
          ? SingleChildScrollView(  // الشيمر الجديد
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
            shimmerChart(),
            const SizedBox(height: 20),
          ],
        ),
      )
          : SingleChildScrollView(
        child: Column(
          children: [
            /// ===================== HEADER =====================
            LayoutBuilder(
              builder: (context, constraints) {
                bool isSmall = constraints.maxWidth < 600;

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
                    child: isSmall
                    /// 📱 MOBILE
                        ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Image.asset(
                              "assets/Logo1.png.jpeg",
                              width: 70,
                              height: 44,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.train, size: 35),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Egyptian Railways",
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(Icons.analytics,
                                          size: 14, color: Colors.teal),
                                      SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          "Busiest Trips Start Hours \n Report",
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 18,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                    /// 💻 DESKTOP
                        : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Image.asset(
                              "assets/Logo1.png.jpeg",
                              width: 69,
                              height: 44,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.train, size: 44),
                            ),
                            const SizedBox(width: 8),
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Egyptian Railways",
                                  style: TextStyle(
                                    fontSize: 12,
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
                                      "Busiest Trips Start Hours Report",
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
                      ],
                    ),
                  ),
                );
              },
            ),
            /// ===================== نهاية الهيدر =====================

            const SizedBox(height: 10),

            const Text(
              "Busiest Trips Report",
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 6),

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
                "Peak Hour",
                peakHour,
                Icons.access_time,
                Colors.orange,
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: buildInfoCard(
                "Top Station",
                topStation,
                Icons.location_on,
                Colors.green,
              ),
            ),
            Expanded(
              child: buildInfoCard(
                "Top Trip",
                topTrip,
                Icons.route,
                Colors.purple,
              ),
            ),
          ],
        ),

            const SizedBox(height: 10),

            const Text("Hourly Distribution"),

            const SizedBox(height: 10),

            /// Full Chart with axis labels
            buildFullChart(),

            const SizedBox(height: 10),

            /// Notes
            Padding(
              padding: const EdgeInsets.all(10),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  "This report shows trip departure patterns throughout the day, helping optimize scheduling and resource allocation.",
                ),
              ),
            ),

            const SizedBox(height: 20),

            /// DOWNLOAD PDF BUTTON AT THE END OF THE PAGE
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