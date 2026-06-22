import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:watering_log/providers/plant_provider.dart';
import 'package:watering_log/screens/add_plant_screen.dart';
import 'package:watering_log/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Quick Multi-Add Form works and saves multiple plants', (WidgetTester tester) async {
    final plantProvider = PlantProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<PlantProvider>.value(
        value: plantProvider,
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const AddPlantScreen(),
        ),
      ),
    );

    // 1. Verify "Single Plant" tab is active initially
    expect(find.text('Single Plant'), findsOneWidget);
    expect(find.text('Quick Multi-Add'), findsOneWidget);
    expect(find.text('Plant Details'), findsOneWidget); // Part of single form

    // 2. Switch to Quick Multi-Add tab
    await tester.tap(find.text('Quick Multi-Add'));
    await tester.pumpAndSettle();

    // 3. Verify Plant #1 card is shown
    expect(find.text('Plant #1'), findsOneWidget);
    
    // In multi-add card, there are 2 TextFormFields initially (Name, Location)
    expect(find.byType(TextFormField), findsNWidgets(2)); 

    // 4. Fill in Plant #1 details
    final nameFields = find.byType(TextFormField);
    
    // Enter Name for Plant #1
    await tester.enterText(nameFields.at(0), 'Ferny');
    await tester.pump();

    // Enter Location for Plant #1
    await tester.enterText(nameFields.at(1), 'Kitchen');
    await tester.pump();

    // 5. Scroll and click "+ Add Another Plant/Flower"
    final addButton = find.text('Add Another Plant/Flower');
    expect(addButton, findsOneWidget);
    await tester.ensureVisible(addButton);
    await tester.pumpAndSettle();
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    // 6. Verify Plant #2 card is added
    expect(find.text('Plant #2'), findsOneWidget);

    // Verify location is inherited as 'Kitchen' on Plant #2 location field
    // Inside Plant #2 ancestor, index 0 is Name, index 1 is Location
    final locationControllerField2 = find.descendant(
      of: find.ancestor(of: find.text('Plant #2'), matching: find.byType(Container)).first,
      matching: find.byType(TextFormField),
    ).at(1);
    
    await tester.ensureVisible(locationControllerField2);
    await tester.pumpAndSettle();

    final TextField textField = tester.widget<TextField>(
      find.descendant(of: locationControllerField2, matching: find.byType(TextField)),
    );
    expect(textField.controller?.text, 'Kitchen');

    // 7. Click remove button on Plant #2 card
    final deleteButtons = find.byIcon(Icons.delete_outline_rounded);
    expect(deleteButtons, findsNWidgets(2)); // Both Plant #1 and Plant #2 have delete buttons since list size > 1
    
    await tester.ensureVisible(deleteButtons.at(1));
    await tester.pumpAndSettle();
    await tester.tap(deleteButtons.at(1)); // Tap Plant #2's delete button
    await tester.pumpAndSettle();

    // Verify Plant #2 is removed
    expect(find.text('Plant #2'), findsNothing);

    // 8. Add a second plant again
    await tester.ensureVisible(addButton);
    await tester.pumpAndSettle();
    await tester.tap(addButton);
    await tester.pumpAndSettle();
    expect(find.text('Plant #2'), findsOneWidget);

    // Find the second card text fields
    final card2Fields = find.descendant(
      of: find.ancestor(of: find.text('Plant #2'), matching: find.byType(Container)).first,
      matching: find.byType(TextFormField),
    );
    
    // Enter Name for Plant #2
    await tester.ensureVisible(card2Fields.at(0));
    await tester.pumpAndSettle();
    await tester.enterText(card2Fields.at(0), 'Spike');
    await tester.pump();

    // 9. Save both plants
    final saveButton = find.text('Add 2 Plants');
    expect(saveButton, findsOneWidget);
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    // 10. Verify both plants were added to provider
    expect(plantProvider.plants.length, 2);
    expect(plantProvider.plants[0].name, 'Ferny');
    expect(plantProvider.plants[0].location, 'Kitchen');
    expect(plantProvider.plants[1].name, 'Spike');
    expect(plantProvider.plants[1].location, 'Kitchen');
  });
}
