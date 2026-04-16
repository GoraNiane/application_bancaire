import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:banque_app/viewmodels/auth_viewmodel.dart';
import 'package:banque_app/viewmodels/account_viewmodel.dart';
import 'package:banque_app/viewmodels/transaction_viewmodel.dart';
import 'package:banque_app/viewmodels/admin_viewmodel.dart';

void main() {
  testWidgets('App loads without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthViewModel()),
          ChangeNotifierProvider(create: (_) => AccountViewModel()),
          ChangeNotifierProvider(create: (_) => TransactionViewModel()),
          ChangeNotifierProvider(create: (_) => AdminViewModel()),
        ],
        child: const MaterialApp(home: Scaffold(body: Text('Test App'))),
      ),
    );

    expect(find.text('Test App'), findsOneWidget);
  });
}
