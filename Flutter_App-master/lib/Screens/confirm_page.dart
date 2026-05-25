import 'dart:typed_data';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';


class ConfirmationPage extends StatelessWidget {
  final String trainName;
  final String from;
  final String to;
  final String date;
  final String classType;
  final int seats;
  final int totalPrice;

  final GlobalKey qrKey = GlobalKey();

  ConfirmationPage({
    super.key,
    required this.trainName,
    required this.from,
    required this.to,
    required this.date,
    required this.classType,
    required this.seats,
    required this.totalPrice,
  });

  @override
  Widget build(BuildContext context) {
    final qrData = _buildQrData();

    return Scaffold(
      backgroundColor: const Color(0xffF4F7FB),
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(child: _buildBody(context, qrData)),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFF2C3E50), Color(0xff5234ac)],
      ),
      borderRadius: BorderRadius.only(
        bottomLeft: Radius.circular(30),
        bottomRight: Radius.circular(30),
      ),
    ),
    child: Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.popUntil(context, (route) => route.isFirst),
          child: const Icon(Icons.arrow_back, color: Colors.black),
        ),
        const SizedBox(width: 16),
        const Text(
          "Ticket Confirmed",
          style: TextStyle(
              color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );

  Widget _buildBody(BuildContext context, String qrData) =>
      SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 30),
            _buildSuccessIcon(),
            const SizedBox(height: 20),
            const Text(
              "Payment Successful!",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              "Your ticket is confirmed. Present this ticket at boarding.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 30),
            _buildTicketSummary(),
            const SizedBox(height: 30),
            _buildQrCode(qrData),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _saveQrToDownloads(context),
              child: const Text("Save QR to Downloads"),
            ),
            const SizedBox(height: 30),
            _buildDoneButton(context),
          ],
        ),
      );

  Widget _buildSuccessIcon() => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const LinearGradient(
        colors: [Color(0xff2ecc71), Color(0xff27ae60)],
      ),
      boxShadow: const [
        BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 6))
      ],
    ),
    child: const Icon(
      Icons.check,
      color: Colors.white,
      size: 60,
    ),
  );

  Widget _buildTicketSummary() => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 12, offset: Offset(0, 6))
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(trainName,
            style:
            const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text("$from → $to", style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 6),
        Text(date, style: const TextStyle(color: Colors.grey)),
        const Divider(height: 25),
        Row(
          children: [
            const Icon(Icons.event_seat, size: 18),
            const SizedBox(width: 8),
            Text("$classType • $seats Seats"),
          ],
        ),
        const Divider(height: 25),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("Total Price"),
            Text("$totalPrice EGP",
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ],
    ),
  );

  Widget _buildQrCode(String qrData) => RepaintBoundary(
    key: qrKey,
    child: Container(
      width: 200,
      height: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 6))
        ],
      ),
      child: QrImageView(data: qrData, version: QrVersions.auto, size: 170),
    ),
  );

  Widget _buildDoneButton(BuildContext context) => GestureDetector(
    onTap: () => Navigator.pop(context),
    child: Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2C3E50), Color(0xff8E2DE2)],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 6))
        ],
      ),
      child: const Center(
        child: Text(
          "Done",
          style: TextStyle(
              color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
    ),
  );

  String _buildQrData() => """
Train: $trainName
From: $from
To: $to
Date: $date
Class: $classType
Seats: $seats
Total: $totalPrice EGP
""";

  Future<void> _saveQrToDownloads(BuildContext context) async {
    try {
      RenderRepaintBoundary boundary =
      qrKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      final downloadsDir = Directory('/storage/emulated/0/Download');
      if (!await downloadsDir.exists()) await downloadsDir.create(recursive: true);

      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final filePath = '${downloadsDir.path}/qr_ticket_$timestamp.png';
      final file = File(filePath);
      await file.writeAsBytes(pngBytes);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('QR Code saved!\n$filePath')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving QR: $e')),
      );
    }
  }
}