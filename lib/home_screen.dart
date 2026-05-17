import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:confetti/confetti.dart';
import 'medicine_model.dart';
import 'add_medicine_screen.dart';
import 'notification_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Medicine> _medicines = [];
  final NotificationService _notificationService = NotificationService();
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    _loadMedicines();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _loadMedicines() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? savedList = prefs.getStringList('medicines');
    if (savedList != null) {
      setState(() {
        _medicines = savedList
            .map((item) => Medicine.fromMap(jsonDecode(item)))
            .toList();
      });
    }
  }

  Future<void> _saveMedicines() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> encoded =
        _medicines.map((m) => jsonEncode(m.toMap())).toList();
    await prefs.setStringList('medicines', encoded);
  }

  String get _todayDateStr => DateFormat('yyyy-MM-dd').format(DateTime.now());

  int get _medicinesTakenToday {
    return _medicines.where((m) => m.lastTakenDate == _todayDateStr).length;
  }

  void _markAsTaken(int index) async {
    final medicine = _medicines[index];
    if (medicine.lastTakenDate == _todayDateStr) return; // Already taken

    setState(() {
      _medicines[index] = medicine.copyWith(lastTakenDate: _todayDateStr);
    });
    
    await _saveMedicines();

    if (_medicinesTakenToday == _medicines.length && _medicines.isNotEmpty) {
      _confettiController.play();
    }
  }

  Future<void> _goToAddScreen() async {
    final result = await Navigator.push<Medicine>(
      context,
      MaterialPageRoute(builder: (_) => const AddMedicineScreen()),
    );

    if (result != null) {
      setState(() {
        _medicines.add(result);
      });
      await _saveMedicines();

      final timeParts = result.time.split(':');
      final notifId = result.id.hashCode.abs() % 100000;
      await _notificationService.scheduleDailyNotification(
        id: notifId,
        medicineName: result.name,
        dosage: result.dosage,
        hour: int.parse(timeParts[0]),
        minute: int.parse(timeParts[1]),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Reminder set for ${result.name}'),
            backgroundColor: const Color(0xFF00B4DB),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  Future<void> _deleteMedicine(int index) async {
    final medicine = _medicines[index];
    final notifId = medicine.id.hashCode.abs() % 100000;
    await _notificationService.cancelNotification(notifId);

    setState(() {
      _medicines.removeAt(index);
    });
    await _saveMedicines();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🗑 ${medicine.name} reminder removed'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              _buildCustomHeader(),
              Expanded(
                child: _medicines.isEmpty ? _buildEmptyState() : _buildMedicineList(),
              ),
            ],
          ),
          
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirection: pi / 2, // down
              maxBlastForce: 5,
              minBlastForce: 2,
              emissionFrequency: 0.05,
              numberOfParticles: 50,
              gravity: 0.2,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _goToAddScreen,
        elevation: 4,
        backgroundColor: Colors.transparent,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        splashColor: Colors.white24,
        label: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2E3192), Color(0xFF1BFFFF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(30),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              const Icon(Icons.add, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                'Add Medicine',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ).animate().scale(delay: 500.ms, duration: 400.ms, curve: Curves.easeOutBack),
    );
  }

  Widget _buildCustomHeader() {
    final String currentDate = DateFormat('EEEE, MMMM d').format(DateTime.now());
    
    int taken = _medicinesTakenToday;
    int total = _medicines.length;
    double progress = total == 0 ? 0.0 : taken / total;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 60, left: 24, right: 24, bottom: 30),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2E3192), Color(0xFF1BFFFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            currentDate,
            style: GoogleFonts.outfit(
              color: Colors.white70,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ).animate().fadeIn(duration: 600.ms).slideX(begin: -0.2, end: 0),
          const SizedBox(height: 8),
          Text(
            'Good Health!',
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ).animate().fadeIn(delay: 200.ms, duration: 600.ms).slideX(begin: -0.2, end: 0),
          
          if (total > 0) ...[
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Today\'s Progress',
                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 16),
                ),
                Text(
                  '$taken/$total Taken',
                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2, end: 0),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.white.withOpacity(0.2),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                minHeight: 8,
              ),
            ).animate().fadeIn(delay: 500.ms).slideX(begin: -0.2, end: 0),
          ] else ...[
            const SizedBox(height: 4),
            Text(
              'Here are your reminders for today.',
              style: GoogleFonts.outfit(
                color: Colors.white.withOpacity(0.9),
                fontSize: 16,
              ),
            ).animate().fadeIn(delay: 400.ms, duration: 600.ms).slideX(begin: -0.2, end: 0),
          ]
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2E3192).withOpacity(0.1),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: const Icon(
              Icons.health_and_safety_outlined,
              size: 80,
              color: Color(0xFF1BFFFF),
            ),
          ).animate(onPlay: (controller) => controller.repeat(reverse: true))
           .scale(begin: const Offset(1, 1), end: const Offset(1.05, 1.05), duration: 1500.ms),
          const SizedBox(height: 24),
          Text(
            'All caught up!',
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF2E3192),
            ),
          ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.5, end: 0),
          const SizedBox(height: 8),
          Text(
            'You haven\'t added any medicines yet.',
            style: GoogleFonts.outfit(fontSize: 16, color: Colors.grey.shade600),
          ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.5, end: 0),
        ],
      ),
    );
  }

  Widget _buildMedicineList() {
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _medicines.length,
      itemBuilder: (context, index) {
        final medicine = _medicines[index];
        return Dismissible(
          key: Key(medicine.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.redAccent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.delete_sweep, color: Colors.white, size: 32),
          ),
          confirmDismiss: (direction) => _showDeleteConfirmation(medicine.name),
          onDismissed: (direction) => _deleteMedicine(index),
          child: _buildMedicineCard(medicine, index)
              .animate()
              .fadeIn(delay: (100 * index).ms)
              .slideX(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
        );
      },
    );
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'Syrup': return Icons.local_drink;
      case 'Injection': return Icons.vaccines;
      case 'Inhaler': return Icons.air;
      case 'Pill':
      default: return Icons.medication;
    }
  }

  Color _getColorForFoodRule(String rule) {
    switch (rule) {
      case 'Before Food': return Colors.orange;
      case 'After Food': return Colors.green;
      case 'Anytime':
      default: return Colors.blue;
    }
  }

  Widget _buildMedicineCard(Medicine medicine, int index) {
    bool isTaken = medicine.lastTakenDate == _todayDateStr;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isTaken ? Colors.grey.shade100 : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          if (!isTaken)
            BoxShadow(
              color: const Color(0xFF2E3192).withOpacity(0.05),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: isTaken ? Colors.green : const Color(0xFF1BFFFF), 
                width: 6,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // Medicine Icon
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isTaken ? Colors.green.shade50 : const Color(0xFFF0F4F8),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    _getIconForType(medicine.type),
                    color: isTaken ? Colors.green : const Color(0xFF2E3192),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                
                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medicine.name,
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isTaken ? Colors.grey : const Color(0xFF2E3192),
                          decoration: isTaken ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${medicine.type} • ${medicine.dosage}',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          // Time Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isTaken ? Colors.grey.shade200 : const Color(0xFFE0F7FA),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.access_time, size: 12, color: isTaken ? Colors.grey : const Color(0xFF00838F)),
                                const SizedBox(width: 4),
                                Text(
                                  medicine.time,
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isTaken ? Colors.grey : const Color(0xFF00838F),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Food Rule Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _getColorForFoodRule(medicine.foodRule).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: _getColorForFoodRule(medicine.foodRule).withOpacity(0.5)),
                            ),
                            child: Text(
                              medicine.foodRule,
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _getColorForFoodRule(medicine.foodRule),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // Action Button (Take / Taken)
                GestureDetector(
                  onTap: () => _markAsTaken(index),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isTaken ? Colors.green.shade100 : Colors.transparent,
                      border: isTaken ? null : Border.all(color: Colors.grey.shade300, width: 2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isTaken ? Icons.check : Icons.circle_outlined,
                      color: isTaken ? Colors.green : Colors.grey.shade400,
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> _showDeleteConfirmation(String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Reminder', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to remove $name? This action cannot be undone.', 
                      style: GoogleFonts.outfit()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('Cancel', style: GoogleFonts.outfit(color: Colors.grey.shade700)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            child: Text('Delete', style: GoogleFonts.outfit(color: Colors.white)),
          ),
        ],
      ),
    );
    return confirm ?? false;
  }
}
