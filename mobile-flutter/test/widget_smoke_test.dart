import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:younme_mobile/screens/home/discovery_tab_screen.dart';
import 'package:younme_mobile/screens/connect/connect_tab_screen.dart';
import 'package:younme_mobile/screens/chat/chat_tab_screen.dart';
import 'package:younme_mobile/screens/profile/profile_tab_screen.dart';
import 'package:younme_mobile/widgets/separated_profile_card.dart';

void main() {
  testWidgets('SeparatedProfileCard handles minimal nullable profile maps cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 600,
            child: SeparatedProfileCard(
              profile: const <String, dynamic>{
                'name': null,
                'age': null,
                'distance': null,
                'goal': null,
                'role': null,
                'bio': null,
                'imageUrl': null,
                'imageUrls': null,
                'interests': null,
              },
              swipeProgressDx: 0,
            ),
          ),
        ),
      ),
    );
    expect(find.textContaining('Member'), findsOneWidget);
  });

  testWidgets('DiscoveryTabScreen renders cleanly when backend data is empty',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: DiscoveryTabScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ConnectTabScreen renders cleanly when backend data is empty',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: ConnectTabScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ChatTabScreen renders cleanly when backend data is empty',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: ChatTabScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProfileTabScreen renders cleanly when backend data is empty',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: ProfileTabScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });
}
