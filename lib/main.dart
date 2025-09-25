// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

const kBg = Color(0xFFFBF6ED);
const kPurple = Color(0xFF6B46C1);
const kBrown = Color(0xFF8B5A3C);
const kSuccess = Color(0xFF10B981);
const kDanger = Color(0xFFEF4444);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load();

  final envUrl = dotenv.env['SUPABASE_URL'];
  final envKey = dotenv.env['SUPABASE_ANON_KEY'];

  const fallbackUrl = 'https://wfufxxmvivmqylewpnoz.supabase.co';
  const fallbackKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndmdWZ4eG12aXZtcXlsZXdwbm96Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTg3NTM5MjEsImV4cCI6MjA3NDMyOTkyMX0.fJ9hAT58oPs8ck0MyhKgbD6Vta4pPoKuqf6TZ9DZmgM';

  await Supabase.initialize(
    url: (envUrl == null || envUrl.isEmpty) ? fallbackUrl : envUrl,
    anonKey: (envKey == null || envKey.isEmpty) ? fallbackKey : envKey,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: kPurple,
      brightness: Brightness.light,
      background: kBg,
      surface: Colors.white,
    ).copyWith(primary: kPurple, onPrimary: Colors.white);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Control de Sobres',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: kBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: kBg,
          elevation: 0,
          foregroundColor: kBrown,
          titleTextStyle: TextStyle(
            color: kBrown,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kPurple,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kPurple, width: 2),
          ),
          labelStyle: const TextStyle(color: kBrown),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
      home: const SalarySetupScreen(),
    );
  }
}

/// =================== SALARIO ===================
class SalarySetupScreen extends StatefulWidget {
  const SalarySetupScreen({super.key});
  @override
  State<SalarySetupScreen> createState() => _SalarySetupScreenState();
}

class _SalarySetupScreenState extends State<SalarySetupScreen> {
  final _salaryController = TextEditingController();
  final _supabase = Supabase.instance.client;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _checkExistingSalary();
  }

  Future<void> _checkExistingSalary() async {
    try {
      final row = await _supabase.from('user_salary').select().maybeSingle();
      if (row != null && mounted) {
        final amount = (row['amount'] as num).toDouble();
        final cont = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: kBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'Salario encontrado',
              style: TextStyle(color: kBrown),
            ),
            content: Text(
              'Tienes registrado \$${amount.toStringAsFixed(0)}.\n¿Usar este salario?',
              style: const TextStyle(color: kBrown),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text(
                  'Configurar nuevo',
                  style: TextStyle(color: kBrown),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Continuar'),
              ),
            ],
          ),
        );
        if (cont == true) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => EnvelopesScreen(salary: amount)),
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _saveSalary() async {
    final salary = double.tryParse(_salaryController.text);
    if (salary == null || salary <= 0) {
      _err('Ingresa un salario válido');
      return;
    }
    setState(() => _loading = true);
    try {
      await _supabase.from('user_salary').upsert({
        'id': 1,
        'amount': salary,
        'updated_at': DateTime.now().toIso8601String(),
      });
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => EnvelopesScreen(salary: salary)),
      );
    } catch (e) {
      _err('Error al guardar: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _err(String m) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(backgroundColor: kDanger, content: Text(m)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.account_balance_wallet,
                    color: kPurple,
                    size: 80,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Ingresa tu salario mensual',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: kBrown,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _salaryController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Salario',
                      prefixText: '\$ ',
                      hintText: '0.00',
                    ),
                    style: const TextStyle(
                      color: kBrown,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _saveSalary,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('Continuar'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// =================== SOBRES (usa transacciones) ===================
/// LÓGICA CLAVE:
/// - Disponible = salario - sum(transactions.type == 'ingreso')
/// - Saldo sobre = sum(ingresos) - sum(egresos) del sobre
class EnvelopesScreen extends StatefulWidget {
  final double salary;
  const EnvelopesScreen({super.key, required this.salary});
  @override
  State<EnvelopesScreen> createState() => _EnvelopesScreenState();
}

class _EnvelopesScreenState extends State<EnvelopesScreen> {
  final supa = Supabase.instance.client;

  List<Map<String, dynamic>> _envelopes = [];
  List<Map<String, dynamic>> _transactions = []; // todas para agregados
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final envRows = await supa
          .from('envelopes')
          .select()
          .order('created_at', ascending: true);
      final txRows = await supa
          .from('transactions')
          .select('id,envelope_id,amount,type,created_at')
          .order('created_at', ascending: true);
      setState(() {
        _envelopes = List<Map<String, dynamic>>.from(envRows);
        _transactions = List<Map<String, dynamic>>.from(txRows);
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      _err('Error al cargar: $e');
    }
  }

  // total ingresado a sobres
  double get _totalAssigned {
    double s = 0;
    for (final t in _transactions) {
      if (t['type'] == 'ingreso') s += (t['amount'] as num).toDouble();
    }
    return s;
  }

  // disponible NO se incrementa cuando gastas
  double get _remaining =>
      (widget.salary - _totalAssigned).clamp(0, double.infinity);

  // saldo por sobre = ingresos - egresos
  double balanceOf(String envelopeId) {
    double ingreso = 0, egreso = 0;
    for (final t in _transactions) {
      if (t['envelope_id'] == envelopeId) {
        final a = (t['amount'] as num).toDouble();
        if (t['type'] == 'ingreso') ingreso += a;
        if (t['type'] == 'egreso') egreso += a;
      }
    }
    return ingreso - egreso;
  }

  Future<void> _createEnvelope() async {
    final ctl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: kBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Nuevo sobre', style: TextStyle(color: kBrown)),
        content: TextField(
          controller: ctl,
          decoration: const InputDecoration(labelText: 'Nombre del sobre'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar', style: TextStyle(color: kBrown)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Crear'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final name = ctl.text.trim();
      if (name.isEmpty) return;
      try {
        await supa.from('envelopes').insert({'name': name});
        _loadAll();
      } catch (e) {
        _err('Error al crear: $e');
      }
    }
  }

  Future<void> _openEnvelope(Map<String, dynamic> env) async {
    await showDialog(
      context: context,
      builder: (_) => EnvelopeDialog(
        envelope: env,
        remainingSalary: _remaining,
        onAdded: (double amount) async {
          // registrar ingreso (asignación)
          await supa.from('transactions').insert({
            'envelope_id': env['id'],
            'amount': amount,
            'type': 'ingreso',
          });
          await _loadAll();
          _ok('Asignaste \$${amount.toStringAsFixed(2)}');
        },
        onSpent: (double amount) async {
          // registrar egreso (gasto)
          await supa.from('transactions').insert({
            'envelope_id': env['id'],
            'amount': amount,
            'type': 'egreso',
          });
          await _loadAll();
          _ok('Gastaste \$${amount.toStringAsFixed(2)}');
        },
      ),
    );
  }

  void _err(String m) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(backgroundColor: kDanger, content: Text(m)));
  void _ok(String m) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(backgroundColor: kSuccess, content: Text(m)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.account_balance_wallet, color: kPurple, size: 22),
            SizedBox(width: 8),
            Text('Mis Sobres'),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: kPurple.withOpacity(.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '\$${widget.salary.toStringAsFixed(0)}',
              style: const TextStyle(
                color: kPurple,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createEnvelope,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo Sobre'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: kPurple))
          : Column(
              children: [
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Expanded(
                            child: _summary(
                              'Asignado',
                              _totalAssigned,
                              Colors.blue,
                              Icons.savings,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _summary(
                              'Disponible',
                              _remaining,
                              _remaining > 0 ? kSuccess : kDanger,
                              _remaining > 0
                                  ? Icons.account_balance_wallet
                                  : Icons.warning_amber_rounded,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _envelopes.isEmpty
                      ? const _Empty()
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _envelopes.length,
                          itemBuilder: (_, i) {
                            final e = _envelopes[i];
                            final bal = balanceOf(e['id']);
                            return Card(
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                leading: CircleAvatar(
                                  radius: 22,
                                  backgroundColor: kPurple.withOpacity(.12),
                                  child: const Icon(
                                    Icons.wallet,
                                    color: kPurple,
                                  ),
                                ),
                                title: Text(
                                  e['name'],
                                  style: const TextStyle(
                                    color: kBrown,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: const Text('Sobre'),
                                trailing: Text(
                                  '\$${bal.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    color: kPurple,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                  ),
                                ),
                                onTap: () => _openEnvelope(e),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _summary(String title, double value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(.28)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 6),
          Text(title, style: TextStyle(color: color)),
          const SizedBox(height: 4),
          Text(
            '\$${value.toStringAsFixed(0)}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.inbox_outlined, color: kPurple, size: 56),
          SizedBox(height: 10),
          Text(
            'No hay sobres todavía',
            style: TextStyle(
              color: kPurple,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Crea tu primer sobre para comenzar',
            style: TextStyle(color: kBrown),
          ),
        ],
      ),
    );
  }
}

/// =============== DIÁLOGO SOBRE (asignar / gastar + HISTORIAL) ===============
class EnvelopeDialog extends StatefulWidget {
  final Map<String, dynamic> envelope;
  final double remainingSalary;
  final Future<void> Function(double amount) onAdded;
  final Future<void> Function(double amount) onSpent;

  const EnvelopeDialog({
    super.key,
    required this.envelope,
    required this.remainingSalary,
    required this.onAdded,
    required this.onSpent,
  });

  @override
  State<EnvelopeDialog> createState() => _EnvelopeDialogState();
}

class _EnvelopeDialogState extends State<EnvelopeDialog> {
  final _amountCtl = TextEditingController();
  final supa = Supabase.instance.client;
  bool _busy = false;
  List<Map<String, dynamic>> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final rows = await supa
        .from('transactions')
        .select('id,amount,type,created_at')
        .eq('envelope_id', widget.envelope['id'])
        .order('created_at', ascending: false);
    setState(() => _history = List<Map<String, dynamic>>.from(rows));
  }

  Future<void> _add() async {
    final v = double.tryParse(_amountCtl.text);
    if (v == null || v <= 0) {
      _err('Ingresa una cantidad válida');
      return;
    }
    if (v > widget.remainingSalary) {
      _err('No tienes suficiente disponible del salario');
      return;
    }
    setState(() => _busy = true);
    await widget.onAdded(v);
    await _loadHistory();
    setState(() => _busy = false);
    _amountCtl.clear();
  }

  Future<void> _spend() async {
    final v = double.tryParse(_amountCtl.text);
    if (v == null || v <= 0) {
      _err('Ingresa una cantidad válida');
      return;
    }

    // Confirmación
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: kBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirmar gasto', style: TextStyle(color: kBrown)),
        content: Text(
          '¿Registrar gasto de \$${v.toStringAsFixed(2)}?',
          style: const TextStyle(color: kBrown),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar', style: TextStyle(color: kBrown)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _busy = true);
    await widget.onSpent(v);
    await _loadHistory();
    setState(() => _busy = false);
    _amountCtl.clear();
  }

  void _err(String m) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(backgroundColor: kDanger, content: Text(m)));

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440),
        decoration: BoxDecoration(
          color: kBg,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: kBrown.withOpacity(.18),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: kPurple,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.wallet, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.envelope['name'],
                          style: const TextStyle(
                            color: kBrown,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _amountCtl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Cantidad',
                      prefixText: '\$ ',
                      hintText: '0.00',
                    ),
                    style: const TextStyle(
                      color: kBrown,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _busy ? null : _add,
                          icon: const Icon(Icons.add),
                          label: const Text('Asignar'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kSuccess,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _busy ? null : _spend,
                          icon: const Icon(Icons.remove_shopping_cart),
                          label: const Text('Gastar'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kDanger,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Historial',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: kBrown,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _history.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            'Sin movimientos',
                            style: TextStyle(color: kBrown),
                          ),
                        )
                      : Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 8),
                            itemCount: _history.length,
                            itemBuilder: (_, i) {
                              final h = _history[i];
                              final isIn = h['type'] == 'ingreso';
                              final a = (h['amount'] as num).toDouble();
                              final dt =
                                  DateTime.tryParse(h['created_at'] ?? '') ??
                                  DateTime.now();
                              return ListTile(
                                dense: true,
                                leading: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: (isIn ? kSuccess : kDanger)
                                      .withOpacity(.12),
                                  child: Icon(
                                    isIn
                                        ? Icons.call_received
                                        : Icons.call_made,
                                    color: isIn ? kSuccess : kDanger,
                                    size: 16,
                                  ),
                                ),
                                title: Text(
                                  '${isIn ? '+' : '-'} \$${a.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    color: isIn ? kSuccess : kDanger,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} '
                                  '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}',
                                  style: const TextStyle(color: kBrown),
                                ),
                              );
                            },
                          ),
                        ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: TextButton(
                      onPressed: _busy ? null : () => Navigator.pop(context),
                      child: const Text(
                        'Cerrar',
                        style: TextStyle(color: kBrown),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_busy)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(.25),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Center(
                    child: CircularProgressIndicator(color: kPurple),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
