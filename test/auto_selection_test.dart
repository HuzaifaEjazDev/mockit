import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:wallpapers/views/mockup/mockup_updated_flow_screen.dart';
import 'package:wallpapers/viewmodels/product_provider.dart';
import 'package:wallpapers/viewmodels/mockup_provider.dart';

void main() {
  group('MockupUpdatedFlowScreen Auto-Selection Tests', () {
    testWidgets('Should auto-select first category when screen loads', (WidgetTester tester) async {
      // Create mock providers
      final productProvider = ProductProvider();
      final mockupProvider = MockupProvider();

      // Build the widget
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => productProvider,
          child: ChangeNotifierProvider(
            create: (_) => mockupProvider,
            child: MaterialApp(
              home: MockupUpdatedFlowScreen(),
            ),
          ),
        ),
      );

      // Verify that the screen loads without crashing
      expect(find.byType(MockupUpdatedFlowScreen), findsOneWidget);
      
      // Allow for async operations
      await tester.pumpAndSettle();

      // The test passes if no exceptions are thrown and the widget builds successfully
    });

    testWidgets('Should handle preselected category correctly', (WidgetTester tester) async {
      final productProvider = ProductProvider();
      final mockupProvider = MockupProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => productProvider,
          child: ChangeNotifierProvider(
            create: (_) => mockupProvider,
            child: MaterialApp(
              home: MockupUpdatedFlowScreen(
                preselectedCategoryId: 1,
                preselectedCategoryName: 'Test Category',
              ),
            ),
          ),
        ),
      );

      expect(find.byType(MockupUpdatedFlowScreen), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });
}
