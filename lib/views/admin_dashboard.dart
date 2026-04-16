import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/admin_viewmodel.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../models/user_model.dart' as models;
import '../models/account_model.dart';
import '../models/transaction_model.dart' as tx_models;
import 'package:fl_chart/fl_chart.dart';

/// Admin dashboard for managing users, accounts, and viewing statistics
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    final adminVM = context.read<AdminViewModel>();
    await Future.wait([
      adminVM.loadDashboardStats(),
      adminVM.loadAllUsers(),
      adminVM.loadAllAccounts(),
      adminVM.loadRecentTransactions(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de Bord Admin'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadAllData),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await context.read<AuthViewModel>().signOut();
              if (mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateAccountDialog(context),
        backgroundColor: Colors.green,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Consumer<AdminViewModel>(
        builder: (context, adminVM, child) {
          if (adminVM.isLoading && adminVM.users.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: _loadAllData,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatCards(adminVM),
                  const SizedBox(height: 24),
                  _buildTransactionChart(adminVM),
                  const SizedBox(height: 24),
                  const Text(
                    'Gestion des Utilisateurs',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildUsersList(adminVM),
                  const SizedBox(height: 24),
                  const Text(
                    'Comptes Bancaires',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildAccountsList(adminVM),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCards(AdminViewModel adminVM) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _statCard(
          icon: Icons.people,
          title: 'Utilisateurs',
          value: '${adminVM.totalUsers}',
          color: Colors.blue,
        ),
        _statCard(
          icon: Icons.account_balance,
          title: 'Comptes',
          value: '${adminVM.totalAccounts}',
          color: Colors.green,
        ),
        _statCard(
          icon: Icons.attach_money,
          title: 'Volume (24h)',
          value: '${adminVM.todayVolume.toStringAsFixed(0)} €',
          color: Colors.orange,
        ),
        _statCard(
          icon: Icons.swap_horiz,
          title: 'Transferts',
          value: '${adminVM.recentTransactions.length}',
          color: Colors.purple,
        ),
      ],
    );
  }

  Widget _statCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const Spacer(),
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              title,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionChart(AdminViewModel adminVM) {
    final data = adminVM.volumeByType;
    if (data.isEmpty) return const SizedBox();

    final colors = [Colors.blue, Colors.green, Colors.orange, Colors.red];

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Volume par type de transaction (30 jours)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  sections: data.entries.map((entry) {
                    final index = tx_models.TransactionType.values
                        .toList()
                        .indexOf(entry.key);
                    final color = colors[index % colors.length];
                    final value = entry.value;
                    final total = data.values.fold(0.0, (sum, v) => sum + v);
                    final percentage = (value / total * 100).toStringAsFixed(1);

                    return PieChartSectionData(
                      color: color,
                      value: value,
                      title: '$percentage%',
                      radius: 50,
                      titleStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: data.entries.map((entry) {
                final index = tx_models.TransactionType.values.toList().indexOf(
                  entry.key,
                );
                final color = colors[index % colors.length];
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 12, height: 12, color: color),
                    const SizedBox(width: 4),
                    Text(
                      '${entry.key.name}: ${entry.value.toStringAsFixed(0)} €',
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersList(AdminViewModel adminVM) {
    if (adminVM.users.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('Aucun utilisateur'),
        ),
      );
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: adminVM.users.length,
        separatorBuilder: (context, index) => const Divider(),
        itemBuilder: (context, index) {
          final user = adminVM.users[index];
          return ListTile(
            leading: CircleAvatar(child: Text(user.fullName[0].toUpperCase())),
            title: Text(user.fullName),
            subtitle: Text('${user.email} - ${user.role.name}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    user.isActive ? Icons.block : Icons.check_circle,
                    color: user.isActive ? Colors.orange : Colors.green,
                  ),
                  onPressed: () {
                    _toggleUserStatus(adminVM, user.id, !user.isActive);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () {
                    _confirmDeleteUser(adminVM, user);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAccountsList(AdminViewModel adminVM) {
    if (adminVM.accounts.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('Aucun compte bancaire'),
        ),
      );
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: adminVM.accounts.length,
        separatorBuilder: (context, index) => const Divider(),
        itemBuilder: (context, index) {
          final account = adminVM.accounts[index];
          return ListTile(
            leading: const Icon(
              Icons.account_balance_wallet,
              color: Colors.blue,
            ),
            title: Text('${account.accountNumber}'),
            subtitle: Text('Type: ${account.accountType.name}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${account.balance.toStringAsFixed(2)} €',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(
                    account.isActive ? Icons.block : Icons.check_circle,
                    color: account.isActive ? Colors.orange : Colors.green,
                  ),
                  onPressed: () {
                    _toggleAccountStatus(
                      adminVM,
                      account.id,
                      !account.isActive,
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _toggleUserStatus(
    AdminViewModel adminVM,
    String userId,
    bool newStatus,
  ) async {
    final success = await adminVM.toggleUserStatus(userId, newStatus);
    if (mounted && !success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(adminVM.errorMessage ?? 'Échec de la mise à jour'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _toggleAccountStatus(
    AdminViewModel adminVM,
    String accountId,
    bool newStatus,
  ) async {
    final success = await adminVM.toggleAccountStatus(accountId, newStatus);
    if (mounted && !success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(adminVM.errorMessage ?? 'Échec de la mise à jour'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _confirmDeleteUser(AdminViewModel adminVM, models.User user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer l\'utilisateur'),
        content: Text('Voulez-vous vraiment supprimer ${user.fullName} ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await adminVM.deleteUser(user.id);
              if (mounted && !success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      adminVM.errorMessage ?? 'Échec de la suppression',
                    ),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateAccountDialog(BuildContext context) async {
    final userIdController = TextEditingController();
    final initialBalanceController = TextEditingController(text: '0');
    AccountType selectedType = AccountType.standard;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Créer un compte'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: userIdController,
                  decoration: const InputDecoration(
                    labelText: 'ID de l\'utilisateur',
                    hintText: 'UID Firebase Auth',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: initialBalanceController,
                  decoration: const InputDecoration(
                    labelText: 'Solde initial (€)',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<AccountType>(
                  value: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Type de compte',
                  ),
                  items: AccountType.values.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(type.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedType = value!;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Créer'),
            ),
          ],
        ),
      ),
    );

    if (result == true && mounted) {
      final adminVM = context.read<AdminViewModel>();
      final userId = userIdController.text.trim();
      final initialBalance =
          double.tryParse(initialBalanceController.text) ?? 0.0;

      if (userId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Veuillez entrer l\'ID utilisateur')),
        );
        return;
      }

      final success = await adminVM.createAccount(
        userId: userId,
        accountType: selectedType,
        initialBalance: initialBalance,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? 'Compte créé avec succès'
                  : adminVM.errorMessage ?? 'Échec de la création',
            ),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
      }
    }
  }
}
