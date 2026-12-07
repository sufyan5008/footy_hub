import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_constants.dart';
import '../../core/services/ad_service.dart';
import '../viewmodels/match_viewmodel.dart';

class UpcomingMatchesScreen extends StatelessWidget {
  final DateTime? selectedDate;

  const UpcomingMatchesScreen({Key? key, this.selectedDate}) : super(key: key);

  void _showMatchDetails(
    BuildContext context,
    Map<String, dynamic> fixture,
  ) async {
    AdService.showInterstitial(
      onNext: () async {
        final home = fixture['teams']['home'];
        final away = fixture['teams']['away'];
        final venue = fixture['fixture']['venue']?['name'] ?? 'Unknown Venue';
        final status = fixture['fixture']['status']?['long'] ?? 'Scheduled';
        final date = DateTime.parse(fixture['fixture']['date']);
        final formattedDate = DateFormat('EEE, MMM d, yyyy').format(date);
        final formattedTime = DateFormat('hh:mm a').format(date);

        final fixtureId = fixture['fixture']['id'];
        List<dynamic> players = [];

        // 🔹 Fetch player list
        try {
          final response = await http.get(
            Uri.parse('${ApiConstants.baseUrl}players?fixture=$fixtureId'),
            headers: ApiConstants.headers,
          );
          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            players = data['response'] ?? [];
          }
        } catch (e) {
          debugPrint('Error fetching players: $e');
        }

        if (!context.mounted) return;

        // 🔹 Show modal
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          backgroundColor: Colors.white,
          builder: (_) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formattedDate,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueAccent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formattedTime,
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Column(
                          children: [
                            Image.network(home['logo'], height: 50, width: 50),
                            const SizedBox(height: 6),
                            Text(
                              home['name'],
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 20),
                        const Text(
                          'VS',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.redAccent,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Column(
                          children: [
                            Image.network(away['logo'], height: 50, width: 50),
                            const SizedBox(height: 6),
                            Text(
                              away['name'],
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Colors.grey,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          venue,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      status,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 🔹 Players List Section
                    if (players.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Divider(),
                          const Text(
                            "Expected Players",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...players.take(22).map((playerData) {
                            final player = playerData['player'];
                            final team =
                                playerData['statistics'][0]['team']['name'];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundImage: NetworkImage(player['photo']),
                              ),
                              title: Text(player['name']),
                              subtitle: Text(
                                '$team • ${player['position'] ?? ''}',
                              ),
                            );
                          }),
                        ],
                      )
                    else
                      const Text('Player details not available.'),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = Provider.of<MatchViewModel>(context);

    // ✅ Filter fixtures based on the selected date from date picker
    final filteredFixtures =
        viewModel.fixtures.where((fixture) {
          final fixtureDate = DateTime.tryParse(
            fixture['fixture']['date'] ?? '',
          );
          if (fixtureDate == null) return false;

          // Compare only year, month, and day (ignore time)
          final selected = selectedDate ?? viewModel.selectedDate;
          return fixtureDate.year == selected.year &&
              fixtureDate.month == selected.month &&
              fixtureDate.day == selected.day;
        }).toList();

    // ✅ Then filter only upcoming fixtures from the selected date
    final upcomingFixtures =
        filteredFixtures.where((fixture) {
          final shortStatus = fixture['fixture']['status']?['short'] ?? '';
          final date = DateTime.tryParse(fixture['fixture']['date'] ?? '');
          if (date == null) return false;
          final now = DateTime.now();
          return (shortStatus == 'NS' || shortStatus == 'TBD') &&
              date.isAfter(now);
        }).toList();

    // ✅ Update app bar title to show selected date
    final selected = selectedDate ?? viewModel.selectedDate;
    final formattedSelectedDate = DateFormat(
      'EEE, MMM d, yyyy',
    ).format(selected);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            const Text('All Upcoming Matches'),
            Text(
              formattedSelectedDate,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body:
          viewModel.isLoading
              ? const Center(child: CircularProgressIndicator())
              : upcomingFixtures.isEmpty
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.sports_soccer,
                      size: 60,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No matches found',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No upcoming matches on $formattedSelectedDate',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              )
              : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: upcomingFixtures.length,
                itemBuilder: (context, index) {
                  final fixture = upcomingFixtures[index];
                  final home = fixture['teams']['home'];
                  final away = fixture['teams']['away'];
                  final date = DateTime.parse(fixture['fixture']['date']);
                  final formattedDate = DateFormat('EEE, MMM d').format(date);
                  final formattedTime = DateFormat('hh:mm a').format(date);

                  return GestureDetector(
                    onTap: () => _showMatchDetails(context, fixture),
                    child: Card(
                      elevation: 5,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Date & Time
                            Column(
                              children: [
                                Text(
                                  formattedDate,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blueAccent,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formattedTime,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Teams Row
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Image.network(
                                        home['logo'],
                                        height: 45,
                                        width: 45,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        home['name'],
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  flex: 0,
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                        horizontal: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.redAccent.withOpacity(
                                          0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'VS',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.redAccent,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Image.network(
                                        away['logo'],
                                        height: 45,
                                        width: 45,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        away['name'],
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
    );
  }
}
