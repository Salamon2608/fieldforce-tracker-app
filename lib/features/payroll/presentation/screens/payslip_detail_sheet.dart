import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/payslip_model.dart';

class PayslipDetailSheet extends StatelessWidget {
  final PayslipModel payslip;

  const PayslipDetailSheet({super.key, required this.payslip});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: '₹', decimalDigits: 0);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      payslip.periodFormatted,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      payslip.paymentDate != null
                          ? 'Paid on ${payslip.paymentDate}'
                          : 'Status: ${payslip.status.toUpperCase()}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    payslip.status.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.success,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Net Take-Home Highlight Banner
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: 0.25),
                    AppColors.surface,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Net Salary',
                        style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Take-Home Pay',
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                  Text(
                    currency.format(payslip.netSalary),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Earnings Breakdown
            const Text(
              'EARNINGS & ALLOWANCES',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textMuted,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _buildLineItem('Basic Salary', currency.format(payslip.basicSalary > 0 ? payslip.basicSalary : payslip.grossSalary * 0.5)),
                  if (payslip.earnings.isNotEmpty)
                    for (final item in payslip.earnings)
                      _buildLineItem(item.title, currency.format(item.amount))
                  else ...[
                    _buildLineItem('House Rent Allowance (HRA)', currency.format(payslip.totalAllowances > 0 ? payslip.totalAllowances * 0.6 : payslip.grossSalary * 0.3)),
                    _buildLineItem('Special Allowance', currency.format(payslip.totalAllowances > 0 ? payslip.totalAllowances * 0.4 : payslip.grossSalary * 0.2)),
                  ],
                  const Divider(color: AppColors.border, height: 20),
                  _buildLineItem(
                    'Total Gross Pay',
                    currency.format(payslip.grossSalary),
                    isBold: true,
                    highlightColor: Colors.white,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Deductions Breakdown
            const Text(
              'TAX & DEDUCTIONS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textMuted,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  if (payslip.deductions.isNotEmpty)
                    for (final item in payslip.deductions)
                      _buildLineItem(item.title, currency.format(item.amount), isDeduction: true)
                  else ...[
                    _buildLineItem('Provident Fund (PF)', currency.format(payslip.totalDeductions > 0 ? payslip.totalDeductions * 0.6 : 1800), isDeduction: true),
                    _buildLineItem('Professional Tax (PT)', currency.format(payslip.totalDeductions > 0 ? payslip.totalDeductions * 0.1 : 200), isDeduction: true),
                    if (payslip.totalDeductions > 2000)
                      _buildLineItem('TDS / Income Tax', currency.format(payslip.totalDeductions - 2000), isDeduction: true),
                  ],
                  const Divider(color: AppColors.border, height: 20),
                  _buildLineItem(
                    'Total Deductions',
                    currency.format(payslip.totalDeductions),
                    isBold: true,
                    highlightColor: AppColors.error,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Close button
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Close Breakdown', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLineItem(String title, String amount, {bool isBold = false, Color? highlightColor, bool isDeduction = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              color: isBold ? Colors.white : AppColors.textSecondary,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            isDeduction && !isBold ? '-$amount' : amount,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: highlightColor ?? (isDeduction ? AppColors.error : Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
