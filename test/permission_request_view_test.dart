import 'package:flutter/material.dart';
import 'package:flutter_camera/widgets/permission_request_view.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the message and runs both actions', (tester) async {
    var actions = 0;
    var secondary = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PermissionRequestView(
            icon: Icons.settings,
            title: 'Permiso de cámara bloqueado',
            message: 'Actívalo en los ajustes.',
            actionLabel: 'Abrir ajustes',
            onAction: () => actions++,
            secondaryLabel: 'Ver galería',
            onSecondary: () => secondary++,
          ),
        ),
      ),
    );

    expect(find.text('Permiso de cámara bloqueado'), findsOneWidget);
    await tester.tap(find.text('Abrir ajustes'));
    await tester.tap(find.text('Ver galería'));

    expect(actions, 1);
    expect(secondary, 1);
  });
}
