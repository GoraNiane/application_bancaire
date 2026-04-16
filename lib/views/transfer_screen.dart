import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/account_viewmodel.dart';
import '../viewmodels/transaction_viewmodel.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../services/firestore_service.dart';

/// Money transfer screen
class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key});

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _recipientAccountController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;
  double? _calculatedFee;
  String? _recipientName;

  @override
  void dispose() {
    _amountController.dispose();
    _recipientAccountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _calculateFee(
    TransactionViewModel txVM,
    AccountViewModel accVM,
  ) async {
    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      setState(() {
        _calculatedFee = null;
      });
      return;
    }

    final currentAccount = accVM.currentAccount;
    if (currentAccount != null) {
      final fee = txVM.calculateTransferFee(amount, currentAccount.accountType);
      setState(() {
        _calculatedFee = fee;
      });
    }
  }

  Future<void> _lookupRecipient() async {
    final accountNumber = _recipientAccountController.text.trim();
    if (accountNumber.isEmpty) return;

    final firestoreService = FirestoreService();
    final account = await firestoreService.getAccountByNumber(accountNumber);

    if (account != null) {
      final user = await firestoreService.getUserById(account.userId);
      setState(() {
        _recipientName = user?.fullName ?? 'Compte trouvé';
        _errorMessage = null;
      });
    } else {
      setState(() {
        _recipientName = null;
        _errorMessage = 'Compte non trouvé';
      });
    }
  }

  Future<void> _handleTransfer(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;

    if (_recipientName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez vérifier le compte destinataire'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final txVM = context.read<TransactionViewModel>();
    final accVM = context.read<AccountViewModel>();

    final sourceAccount = accVM.currentAccount;
    if (sourceAccount == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Aucun compte source trouvé';
      });
      return;
    }

    final destAccountNumber = _recipientAccountController.text.trim();
    final destAccount = await FirestoreService().getAccountByNumber(
      destAccountNumber,
    );

    if (destAccount == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Compte destinataire introuvable';
      });
      return;
    }

    final amount = double.parse(_amountController.text);
    final description = _descriptionController.text.isNotEmpty
        ? _descriptionController.text
        : 'Transfert vers ${_recipientName ?? destAccountNumber}';

    final transaction = await txVM.transfer(
      sourceAccountId: sourceAccount.id,
      destinationAccountId: destAccount.id,
      amount: amount,
      description: description,
    );

    setState(() {
      _isLoading = false;
    });

    if (transaction != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transfert effectué avec succès'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(txVM.errorMessage ?? 'Échec du transfert'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transfert d\'argent'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Consumer2<AccountViewModel, TransactionViewModel>(
        builder: (context, accVM, txVM, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Source account card
                  Card(
                    color: Colors.blue[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Compte source',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Numéro: ${accVM.currentAccount?.accountNumber ?? "Chargement..."}',
                            style: const TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Solde: ${accVM.currentAccount != null ? "${accVM.currentAccount!.balance.toStringAsFixed(2)} €" : "..."}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Recipient account field
                  TextFormField(
                    controller: _recipientAccountController,
                    decoration: InputDecoration(
                      labelText: 'Numéro de compte destinataire',
                      prefixIcon: const Icon(Icons.account_balance),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.search),
                        onPressed: () => _lookupRecipient(),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez entrer le numéro de compte';
                      }
                      return null;
                    },
                    onChanged: (value) {
                      // Reset recipient name when account number changes
                      setState(() {
                        _recipientName = null;
                        _calculatedFee = null;
                      });
                    },
                  ),
                  if (_recipientName != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.green),
                          const SizedBox(width: 8),
                          Text(
                            'Destinataire: $_recipientName',
                            style: const TextStyle(color: Colors.green),
                          ),
                        ],
                      ),
                    ),
                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  const SizedBox(height: 16),

                  // Amount field
                  TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Montant (€)',
                      prefixIcon: const Icon(Icons.euro),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez entrer un montant';
                      }
                      final amount = double.tryParse(value);
                      if (amount == null || amount <= 0) {
                        return 'Montant invalide';
                      }
                      return null;
                    },
                    onChanged: (value) {
                      _calculateFee(txVM, accVM);
                    },
                  ),
                  const SizedBox(height: 16),

                  // Description (optional)
                  TextFormField(
                    controller: _descriptionController,
                    decoration: InputDecoration(
                      labelText: 'Description (optionnel)',
                      prefixIcon: const Icon(Icons.description),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 24),

                  // Fee display
                  if (_calculatedFee != null)
                    Card(
                      color: Colors.orange[50],
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Frais de transfert',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: Colors.orange,
                              ),
                            ),
                            Text(
                              '${_calculatedFee!.toStringAsFixed(2)} €',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),

                  // Total display
                  if (_calculatedFee != null)
                    Card(
                      color: Colors.grey[200],
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total à débiter',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${(double.parse(_amountController.text) + _calculatedFee!).toStringAsFixed(2)} €',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 32),

                  // Transfer button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading
                          ? null
                          : () => _handleTransfer(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              'Effectuer le transfert',
                              style: TextStyle(fontSize: 16),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
