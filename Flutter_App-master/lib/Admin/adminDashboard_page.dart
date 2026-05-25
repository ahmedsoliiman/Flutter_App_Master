import 'package:first_app/Admin/reports_page.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'admin_trains_page.dart';
import 'admin_trips_page.dart';
import 'admin_stations_page.dart';
import 'admin_carriages_page.dart';
import 'admin_trip_departure_page.dart';

class AdminDashboard extends StatefulWidget {
  final String adminName;

  const AdminDashboard({super.key, required this.adminName});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),

      /// HEADER
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(170),
        child: AppBar(
          automaticallyImplyLeading: false,
          elevation: 4,
          backgroundColor: Colors.transparent,
          flexibleSpace: Container(
            padding: EdgeInsets.fromLTRB(
                20, MediaQuery.of(context).padding.top + 10, 20, 15),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2C3E50), Color(0xFF34495E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                )
              ],
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                /// Top Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.dashboard,
                            color: Colors.white, size: 28),
                        const SizedBox(width: 10),
                        const Text(
                          "Data Maintenance Panel",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.person, color: Color(0xFF2C3E50)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                /// Welcome Message
                Text(
                  "Welcome back, ${widget.adminName}!",
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  "Today: ${DateTime.now().day}-${DateTime.now().month}-${DateTime.now().year}",
                  style: GoogleFonts.poppins(
                    color: Colors.white70,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      /// BODY
      body: const DashboardScrollGrid(),
    );
  }
}

/// Scrollable Dashboard with buttons (2 columns, smaller buttons)
class DashboardScrollGrid extends StatelessWidget {
  const DashboardScrollGrid({super.key});

  Widget dashboardButton(String title, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12), // أقل من قبل
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24, color: const Color(0xFF2C3E50)), // أصغر
            const SizedBox(height: 8),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.bold)), // أصغر
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final buttons = [
      {
        "title": "Carriage Type",
        "icon": Icons.train,
        "action": () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const CarriagesPage()));
        }
      },
      {
        "title": "Train ",
        "icon": Icons.directions_railway,
        "action": () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const TrainsPage()));
        }
      },
      {
        "title": "Trip ",
        "icon": Icons.route,
        "action": () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const TripsPage()));
        }
      },
      {
        "title": "Trip Departure",
        "icon": Icons.schedule,
        "action": () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const TripDeparturePage()));
        }
      },
      {
        "title": "Station ",
        "icon": Icons.location_on,
        "action": () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const StationsPage()));
        }
      },
      {
        "title": "Report ",
        "icon": Icons.bar_chart,
        "action": () {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const ReportsPage()));
        }
      },
      {
        "title": "Logout",
        "icon": Icons.logout,
        "action": () {
          Navigator.pushReplacementNamed(context, '/login');
        }
      },
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Dashboard",
            style: GoogleFonts.poppins(
                fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 15),
          GridView.builder(
            itemCount: buttons.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // نفس ما طلبت
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.3, // أصغر ارتفاع لكل زر
            ),
            itemBuilder: (context, index) {
              final btn = buttons[index];
              return dashboardButton(
                  btn["title"] as String,
                  btn["icon"] as IconData,
                  btn["action"] as VoidCallback);
            },
          ),
        ],
      ),
    );
  }
}