import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_localizations.dart';
import '../../provider/auth_provider.dart';
import '../../provider/taxes_provider.dart';
import '../../theme/redesign_colors.dart';
import '../../theme/redesign_text.dart';
import '../../utilityFunctions/student_utils_function.dart';
import '../../widget/custom_loading_indicator.dart';
import '../../widget/redesign/hero_header.dart';

class FeesUniStudentPage extends StatefulWidget {
  const FeesUniStudentPage({super.key});

  @override
  State<FeesUniStudentPage> createState() => _FeesUniStudentState();
}

class _FeesUniStudentState extends State<FeesUniStudentPage> {
  int _tab = 1; // 0 = Da pagare, 1 = Pagate
  bool _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requested) return;
    final allTaxesInfo = Provider.of<TaxesDataProvider>(context).allTaxesInfo;
    if (allTaxesInfo != null) return;

    final authenticatedUser =
        Provider.of<AuthProvider>(context, listen: false).authenticatedUser;
    if (authenticatedUser == null) return;

    _requested = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        StudentUtils.taxesStudent(context, authenticatedUser.user);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final allTaxesInfo = Provider.of<TaxesDataProvider>(context).allTaxesInfo;

    return Scaffold(
      backgroundColor: RColors.parchment,
      body: allTaxesInfo == null
          ? Center(
              child: CustomLoadingIndicator(
                text:
                    AppLocalizations.of(context).translate('loading_fees'),
                slowText: AppLocalizations.of(context)
                    .translate('loading_fees_slow'),
                myColor: RColors.azzurroDeep,
              ),
            )
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RHeroHeader(
                    eyebrow: 'Pagamenti',
                    title: 'Tasse',
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -20),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: RColors.card,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: RColors.shadow,
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Riepilogo tasse',
                                  style: RText.fraunces(
                                      size: 15, weight: FontWeight.w600)),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 11, vertical: 5),
                                decoration: BoxDecoration(
                                  color: allTaxesInfo.semaforo == 'verde'
                                      ? RColors.sageSoft
                                      : RColors.coralSoft,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      allTaxesInfo.semaforo == 'verde'
                                          ? Icons.check_circle
                                          : Icons.warning_rounded,
                                      size: 13,
                                      color: allTaxesInfo.semaforo == 'verde'
                                          ? RColors.sage
                                          : RColors.coral,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      allTaxesInfo.semaforo == 'verde'
                                          ? 'Regolare'
                                          : 'Da verificare',
                                      style: RText.sans(
                                        size: 10.5,
                                        weight: FontWeight.w700,
                                        color: allTaxesInfo.semaforo == 'verde'
                                            ? RColors.sage
                                            : RColors.coral,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _StatBox(
                                    n: '${allTaxesInfo.toPay.length}',
                                    l: 'Da pagare'),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _StatBox(
                                    n: '${allTaxesInfo.payed.length}',
                                    l: 'Pagate'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 60),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: RColors.card,
                            borderRadius: BorderRadius.circular(13),
                            boxShadow: RColors.shadow,
                          ),
                          child: Row(
                            children: [
                              _SegTab(
                                label: 'Da pagare',
                                active: _tab == 0,
                                onTap: () => setState(() => _tab = 0),
                              ),
                              _SegTab(
                                label: 'Pagate',
                                active: _tab == 1,
                                onTap: () => setState(() => _tab = 1),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_tab == 0)
                          if (allTaxesInfo.toPay.isEmpty)
                            const _EmptyFees(
                                text: 'Nessuna tassa da pagare al momento.')
                          else
                            for (final t in allTaxesInfo.toPay)
                              _FeeCard(
                                title: t.desc,
                                dateLabel: 'Scadenza: ${t.scadFattura}',
                                codeLabel: 'Codice avviso: ${t.iuv}',
                                amount: t.importo,
                                paid: false,
                              )
                        else if (allTaxesInfo.payed.isEmpty)
                          const _EmptyFees(text: 'Nessuna tassa pagata.')
                        else
                          for (final p in allTaxesInfo.payed)
                            _FeeCard(
                              title: p.desc,
                              dateLabel: 'Pagamento: ${p.dataPagamento}',
                              codeLabel: p.iur != null
                                  ? 'Codice IUR: ${p.iur}'
                                  : null,
                              amount: p.importo,
                              paid: true,
                            ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String n;
  final String l;
  const _StatBox({required this.n, required this.l});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: RColors.parchment,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(n,
              style: RText.fraunces(size: 20, weight: FontWeight.w700)),
          Text(l,
              style: RText.sans(
                  size: 9.5, weight: FontWeight.w600, color: RColors.inkSoft)),
        ],
      ),
    );
  }
}

class _SegTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SegTab(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? RColors.azzurroDeep : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(label,
              textAlign: TextAlign.center,
              style: RText.sans(
                  size: 12,
                  weight: FontWeight.w700,
                  color: active ? Colors.white : RColors.inkSoft)),
        ),
      ),
    );
  }
}

class _EmptyFees extends StatelessWidget {
  final String text;
  const _EmptyFees({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: RColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RColors.line),
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle_outline_rounded,
              size: 34, color: RColors.sage),
          const SizedBox(height: 12),
          Text(text,
              textAlign: TextAlign.center,
              style: RText.sans(size: 12.5, color: RColors.inkSoft)),
        ],
      ),
    );
  }
}

class _FeeCard extends StatelessWidget {
  final String title;
  final String dateLabel;
  final String? codeLabel;
  final String amount;
  final bool paid;

  const _FeeCard({
    required this.title,
    required this.dateLabel,
    required this.codeLabel,
    required this.amount,
    required this.paid,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: RColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RColors.line),
        boxShadow: RColors.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: paid ? RColors.sageSoft : RColors.goldPale,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  paid ? Icons.check_rounded : Icons.hourglass_bottom_rounded,
                  size: 14,
                  color: paid ? RColors.sage : RColors.gold,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title,
                    style:
                        RText.fraunces(size: 14, weight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(dateLabel,
              style: RText.sans(size: 10.5, color: RColors.inkSoft)),
          if (codeLabel != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: paid ? RColors.sageSoft : RColors.goldPale,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(codeLabel!,
                  style: RText.sans(
                      size: 10,
                      weight: FontWeight.w600,
                      color: paid ? RColors.sage : RColors.gold)),
            ),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Text('$amount €',
                style: RText.fraunces(
                    size: 19,
                    weight: FontWeight.w700,
                    color: paid ? RColors.sage : RColors.gold)),
          ),
        ],
      ),
    );
  }
}
